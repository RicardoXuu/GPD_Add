
# %%
# 工作环境 ： ST_GGM
# 尝试对Colon Cancer进行精准的注释
# 数据来源 ： https://www.10xgenomics.com/datasets/visium-hd-cytassist-gene-expression-libraries-of-human-crc
# 
import scanpy as sc
import os
import squidpy as sq
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns

# %% 切换工作目录
os.getcwd()
workdir = '/dta/ypxu/ScAutoAnno/Python_Project/Fig_Plot/'
os.chdir(workdir)
os.getcwd()


# %%
# 读取空转数据
adata = sc.read_visium("data/Colorectal_Cancer/binned_outputs/square_008um",count_file="filtered_feature_bc_matrix.h5")
adata.var_names_make_unique()

# %%
# 去除空细胞，这些细胞在原始数据集的分析中未参与
adata.obs["expressed_gene_count"] = adata.X.astype(bool).sum(axis=1)
adata.obs["expressed_gene_count"].describe()
adata = adata[adata.obs["expressed_gene_count"] > 0].copy()

# %%
# ID 转换
adata.var['Symbol'] = adata.var_names
adata.var_names = adata.var['gene_ids']

# %% 
# 读取注释信息
raw_cluster = pd.read_csv("data/Colorectal_Cancer/binned_outputs/square_008um/analysis/clustering/gene_expression_graphclust/clusters.csv", 
                          sep=",", index_col=0, header=0)
adata.obs["Raw_Cluster"] = raw_cluster.loc[adata.obs_names, "Cluster"]
adata.obs["Raw_Cluster"] = adata.obs["Raw_Cluster"].astype("category")

# %%
# 数据标准化
sc.pp.normalize_total(adata, target_sum=1e4)
sc.pp.log1p(adata)

# %%
# 计算空间坐标的范围，用于裁剪图像
spatial_coords = adata.obsm["spatial"]
x_min, x_max = np.min(spatial_coords[:, 0]), np.max(spatial_coords[:, 0])
y_min, y_max = np.min(spatial_coords[:, 1]), np.max(spatial_coords[:, 1])

# 调整裁剪的范围
#crop_coord = [(x_min, 0, x_max, y_max)]
# 根据可视化图形微调
crop_coord = [(40809, 0, 65152, 22295)]


# %%
# 读取 Programs 信息
gene_programs = pd.read_csv("data/Pannetwork.novel.programs.txt", sep='\t')

# %%
# 计算 Programs 的 Top30基因 的 加权频次表达
gene_programs_top30 = gene_programs.groupby('Group').head(30)
gene_programs_top30['Group'].value_counts()

# %%
Programs_ST_All = gene_programs_top30['Group'].unique()
print(Programs_ST_All)

for program in Programs_ST_All:
    # 1）筛选出当前 program 的所有基因
    genes_used_info = gene_programs_top30[gene_programs_top30['Group'] == program]
    
    # 2）只保留在 adata 中也存在的基因
    genes_used_info = genes_used_info[genes_used_info['Gene'].isin(adata.var_names)]
    
    if len(genes_used_info) > 0:
        # 3）子集化到只包含这些基因的 adata
        sub_adata = adata[:, genes_used_info['Gene']]

        # 4）获取基因在这个 Program 中对应的权重（假设列名是 "SampleNum"）
        weights = genes_used_info['SampleNum'].values
        
        # 5）归一化权重
        weights_normalized = weights / np.sum(weights)
        
        # 6）计算加权表达, 进行点乘后，就能得到每个 cell/spot 的加权和（或均值）
        weighted_mean = sub_adata.X.dot(weights_normalized)
    else:
        # 如果没有可用基因，返回 NaN
        weighted_mean = np.full(adata.n_obs, np.nan)
        print(f"No valid genes found for program: {program}")

    # 7）将结果存到 adata.obs 中
    adata.obs[f"{program}_weighted_mean"] = weighted_mean

print(adata.obs.head())



###############
# %%
# 下面我们尝试根据模块平均表达值对细胞类型进行注释
# 参与细胞类型注释的 Programs
# anno_programs = ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045', 'M0266', 'S0007',
#                  'M0019', 'M0027', 'M0621', 'S0006', 'M0062', 'S0004', 'S0013',
#                  'M0023', 'M0058', 'M0573', 'M1065']

anno_programs = gene_programs_top30['Group'].unique()

# %%
# 1. 粗注释, 通过高斯混合模型来判断是否注释, 并添加了稀有细胞类型检验

# 定义注释函数
from sklearn.mixture import GaussianMixture
from scipy.stats import skew
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

def gmm_annotate_nonzero(
    adata,
    programs,
    n_components=2,
    p_threshold=0.8,
    log_transform=False,
    random_state=42,
    plot_dist_hist=True,         
    plot_prob_hist=True,         
    max_iter=100,
    detect_longtail=True,
    top_fraction=1,
    skew_cutoff=3,
    ratio_cutoff=5,
    n_components_longtail=3,
    p_threshold_longtail=0.9,  
    log_transform_for_longtail=True,
    return_annotation_df=False
):
    """
    使用高斯混合模型 (GMM) 对每个基因程序 (Program) 的非零表达值进行分析，来识别高表达该基因程序的细胞。
    可选长尾分布检测以优化处理稀有细胞类型。

    参数：
    - adata: AnnData
        输入数据对象，要求包含待注释的列 f"{program}_weighted_mean"。
    - programs: list[str]
        待注释的基因程序列表。
    - n_components: int, 默认 2
        普通分布情况下 GMM 的高斯成分数。
    - p_threshold: float, 默认 0.8
        判定高表达的后验概率阈值。
    - log_transform: bool, 默认 False
        是否对非零表达值进行对数变换 (log1p)，用于普通分布。
    - random_state: int, 默认 42
        随机种子，用于确保 GMM 结果可复现。
    - plot_dist_hist: bool, 默认 True
        是否绘制非零表达值的分布直方图。
    - plot_prob_hist: bool, 默认 True
        是否绘制高表达簇的概率分布直方图。
    - max_iter: int, 默认 100
        GMM 的最大迭代次数，控制拟合速度与精度。
    - detect_longtail: bool, 默认 True
        是否启用长尾分布检测，用于识别稀有细胞类型。
    - top_fraction: float, 默认 1
        高表达部分的定义范围 (百分比，默认前 1%)，取值范围为 0.001 到 5。
    - skew_cutoff: float, 默认 3
        偏度阈值，大于该值时认为数据为长尾分布。
    - ratio_cutoff: float, 默认 5
        高表达部分均值与前 10% 细胞均值的倍数阈值，大于该值时认为数据为长尾分布。
    - n_components_longtail: int, 默认 3
        长尾分布时 GMM 的高斯成分数。
    - p_threshold_longtail: float, 默认 0.9
        检测到长尾分布时的后验概率阈值。
    - log_transform_for_longtail: bool, 默认 True
        长尾分布情况下是否对非零表达值进行对数变换。
    - return_annotation_df: bool, 默认 False
        是否返回注释结果的 DataFrame。如果为 False，直接更新到 adata.obs。

    返回：
    - 如果 return_annotation_df=True，返回注释结果的 pd.DataFrame；
      否则，直接将注释结果更新到 adata.obs，列名为 f"{program}_anno"。
    """

    # 检查并删除可能存在的 program_anno 列
    existing_columns = [f"{prog}_anno" for prog in programs if f"{prog}_anno" in adata.obs]
    if existing_columns:
        print(f"Removing existing annotation columns: {existing_columns}")
        adata.obs.drop(columns=existing_columns, inplace=True)

    # 存储所有注释结果
    annotation_results = {}

    for prog in programs:
        print("=" * 50)
        print(f"Program: {prog}")

        col_name = f"{prog}_weighted_mean"
        X_all = adata.obs[col_name].values

        # 统计 0/非 0 值
        num_total = len(X_all)
        num_zero = np.sum(X_all == 0)
        num_non_zero = num_total - num_zero
        print(f"  - Total cells: {num_total}")
        print(f"  - Zero cells: {num_zero}")
        print(f"  - Non-zero cells: {num_non_zero}")

        # 筛选非零表达值
        non_zero_mask = (X_all > 0)
        X_non_zero = X_all[non_zero_mask]

        # 若全为 0，跳过
        if len(X_non_zero) == 0:
            print("  -> All values are 0, GMM fitting is skipped")
            annotation_results[f"{prog}_anno"] = np.zeros(num_total, dtype=bool)
            continue

        # 长尾检测逻辑
        if detect_longtail:
            current_skew = skew(X_non_zero, bias=False)

            if not (0.001 <= top_fraction <= 5):
                raise ValueError("top_fraction must be between 0.001 and 5.")
            top_cutoff = 100 - top_fraction
            high_values = X_all[X_all >= np.percentile(X_all, top_cutoff)]
            mean_high_values = np.mean(high_values)

            top_10_cutoff = 90
            top_10_values = X_all[X_all >= np.percentile(X_all, top_10_cutoff)]
            mean_top_10_values = np.mean(top_10_values)

            ratio_high_top10 = mean_high_values / mean_top_10_values if mean_top_10_values > 0 else np.inf
            print(f"  - Skewness: {current_skew:.2f}")
            print(f"  - Mean of top {top_fraction}%: {mean_high_values:.4f}")
            print(f"  - Mean of top 10%: {mean_top_10_values:.4f}")
            print(f"  - Ratio ([top {top_fraction}% mean]/[top 10% mean]): {ratio_high_top10:.2f}")

            is_longtail = (current_skew >= skew_cutoff) or (ratio_high_top10 >= ratio_cutoff)
            if is_longtail:
                print("  -> Long tail distribution detected")
                if log_transform_for_longtail:
                    X_non_zero = np.log1p(X_non_zero)
                n_components_use = n_components_longtail
                current_p_threshold = p_threshold_longtail  # 使用长尾的概率阈值
            else:
                print("  -> Not a long-tail distribution")
                if log_transform:
                    X_non_zero = np.log1p(X_non_zero)
                n_components_use = n_components
                current_p_threshold = p_threshold  # 使用普通分布的概率阈值
        else:
            if log_transform:
                X_non_zero = np.log1p(X_non_zero)
            n_components_use = n_components
            current_p_threshold = p_threshold

        # 绘制非零表达值分布直方图
        if plot_dist_hist:
            plt.figure(figsize=(5, 3))
            plt.hist(X_non_zero, bins=100, color="#377eb8")
            plt.title(f"{prog}: Non-zero distribution")
            plt.xlabel("Expression")
            plt.ylabel("Count")
            plt.tight_layout()
            plt.show()

        # GMM 拟合
        X_non_zero_2d = X_non_zero.reshape(-1, 1)
        gmm = GaussianMixture(
            n_components=n_components_use,
            random_state=random_state,
            max_iter=max_iter
        )
        gmm.fit(X_non_zero_2d)

        means = gmm.means_.flatten()
        high_cluster = np.argmax(means)
        proba = gmm.predict_proba(X_non_zero_2d)
        high_probs_non_zero = proba[:, high_cluster]

        # 绘制概率分布直方图
        if plot_prob_hist:
            plt.figure(figsize=(5, 3))
            plt.hist(high_probs_non_zero, bins=100, color="#4daf4a")
            plt.title(f"{prog}: Probability of High Cluster")
            plt.xlabel("Probability")
            plt.ylabel("Count")
            plt.tight_layout()
            plt.show()

        # 判定高表达
        is_high_non_zero = (high_probs_non_zero >= current_p_threshold)

        # 映射回所有细胞
        is_high_all = np.zeros(num_total, dtype=bool)
        is_high_all[non_zero_mask] = is_high_non_zero
        annotation_results[f"{prog}_anno"] = is_high_all

        # 打印结果
        num_high = np.sum(is_high_all)
        pct_high = num_high / num_total * 100
        print(f"  - High expression cells: {num_high} ({pct_high:.2f}%)")

    # 一次性更新 adata.obs，避免碎片化
    annotation_df = pd.DataFrame(annotation_results, index=adata.obs.index)
    adata.obs = pd.concat([adata.obs, annotation_df], axis=1)

    # 返回 DataFrame（如果需要）
    if return_annotation_df:
        return pd.DataFrame(annotation_df)


# %%
# 进行注释
gmm_annotate_nonzero(
    adata=adata,                           # AnnData 对象，包含数据和基因程序的频次加权平均表达
    programs=anno_programs,                # 待注释的基因程序列表
    n_components=2,                        # 普通情况下 GMM 的高斯成分数
    p_threshold=0.999,                      # 判定高表达的后验概率阈值
    log_transform=False,                   # 普通分布时是否对非零表达值进行对数变换
    plot_dist_hist=True,                   # 是否绘制表达分布直方图
    plot_prob_hist=True,                   # 是否绘制GMM概率分布直方图
    max_iter=200,                          # GMM 最大迭代次数，控制拟合速度与精度
    detect_longtail=True,                  # 是否开启长尾检测，用于识别稀有细胞类型
    top_fraction=0.1,                      # 高表达部分的定义范围 (0.1% 的细胞作为高表达部分)
    skew_cutoff=2.9,                       # 偏度阈值，超过则认为数据分布长尾
    ratio_cutoff=5,                        # 高表达部分均值与前10%均值的倍数阈值
    n_components_longtail=3,               # 长尾分布时 GMM 使用的高斯成分数目
    p_threshold_longtail=0.95,             # 长尾分布时的后验概率阈值
    log_transform_for_longtail=False,      # 长尾分布时是否对非零表达值进行对数变换
    return_annotation_df=False,            # 是否返回注释结果 DataFrame 而不是直接更新到 adata.obs
    random_state=42,                       # 随机种子，确保结果可复现
)


# %% 
# 2. 平滑处理，基于 k-nearest neighbors

# 定义函数
from sklearn.neighbors import NearestNeighbors
import numpy as np
import pandas as pd

def smooth_annotations(adata, programs, k_neighbors=24, min_neighbors=2):
    """
    对多个 Program 的注释结果进行平滑，基于 k-邻居规则。

    参数：
    - adata: AnnData 对象，要求包含空间坐标 adata.obsm["spatial"]
    - programs: list[str]，需要平滑的 Program 名
    - k_neighbors: int，最近邻细胞数目，默认 24
    - min_neighbors: int，平滑条件，至少有多少个邻居被注释，默认 2

    返回：
    - None，结果直接更新到 adata.obs 中，以列名 `f"{program}_anno_smooth"` 存储。
    """

    # 0) 检查并提取空间坐标
    if "spatial" not in adata.obsm_keys():
        raise ValueError("adata.obsm must contain 'spatial' coordinates under key 'spatial'.")
    spatial_coords = adata.obsm["spatial"]

    # 检查并删除已有的 program_anno_smooth 列
    existing_columns = [f"{program}_anno_smooth" for program in programs if f"{program}_anno_smooth" in adata.obs]
    if existing_columns:
        print(f"Removing existing smooth annotation columns: {existing_columns}")
        adata.obs.drop(columns=existing_columns, inplace=True)

    # 1) 计算最近邻索引
    k = k_neighbors + 1  # 包含自身
    nbrs = NearestNeighbors(n_neighbors=k, algorithm='auto').fit(spatial_coords)
    _, indices = nbrs.kneighbors(spatial_coords)

    # 2) 存储所有平滑结果
    smooth_results = {}

    # 3) 对每个 Program 进行平滑处理
    for program in programs:
        anno_col = f"{program}_anno"
        
        if anno_col not in adata.obs.columns:
            raise KeyError(f"'{anno_col}' not found in adata.obs.")

        # 初步注释的布尔值
        program_mask = adata.obs[anno_col].values
        corrected_mask = np.zeros(len(program_mask), dtype=bool)

        for i in range(len(program_mask)):
            if not program_mask[i]:
                # 如果这个细胞本来就没被注释，则不需要继续判断
                continue

            # 取出它的 k-邻居（不算自身）
            neighbor_idx = indices[i, 1:]

            # 统计邻居中被注释为该 Program 的数量
            neighbor_annotations = program_mask[neighbor_idx]
            if np.sum(neighbor_annotations) >= min_neighbors:  # 至少需要 min_neighbors 个邻居被注释
                corrected_mask[i] = True
            else:
                corrected_mask[i] = False

        # 保存平滑结果
        smooth_results[f"{program}_anno_smooth"] = corrected_mask

        # 打印平滑处理后的注释结果
        initial_count = np.sum(program_mask)
        smoothed_count = np.sum(corrected_mask)
        print(f"Program: {program}")
        print(f"  Initial annotated cells: {initial_count}")
        print(f"  Smoothed annotated cells: {smoothed_count}")

    # 4) 批量更新 adata.obs
    smooth_df = pd.DataFrame(smooth_results, index=adata.obs.index)
    adata.obs = pd.concat([adata.obs, smooth_df], axis=1)


# %%
# 进行平滑处理
smooth_annotations(
    adata=adata,                            # AnnData 对象，包含数据和基因程序的粗注释
    programs=anno_programs,                 # 待平滑处理的基因程序列表
    k_neighbors=24,                         # 最近邻数目，默认值24
    min_neighbors=2                         # 至少需要多少个邻居被标记为相同 Program才保留该注释，默认值为2
)



# %%
# 对当前得到的这些注释进行可视化
from matplotlib.colors import ListedColormap

for program in anno_programs:
    # 1. 原始注释绘图
    raw_png_file = f"figures/Colorectal_Cancer/{program}_in_Colorectal_Cancer_8um_Program_Anno_Raw.png"
    adata.obs['plot_anno'] = adata.obs[f"{program}_anno"].apply(lambda x: program if x else np.nan)
    adata_filtered = adata[~adata.obs['plot_anno'].isna()].copy()
    plt.figure()
    sq.pl.spatial_scatter(
        adata_filtered,
        color="plot_anno",
        palette=ListedColormap(['blue']),
        na_color=None,
        alpha=1,
        size=1.2,
        dpi=300,
        img_alpha=0.5,
        img_cmap="gray",
        crop_coord=crop_coord,
        title="",
        legend_loc='none',
        frameon=False,
    )
    plt.savefig(raw_png_file, format="png", dpi=300, bbox_inches="tight")
    plt.close()

    # 2. 平滑注释绘图
    smooth_png_file = f"figures/Colorectal_Cancer/{program}_in_Colorectal_Cancer_8um_Program_Anno_Smooth.png"
    adata.obs['plot_anno'] = adata.obs[f"{program}_anno_smooth"].apply(lambda x: program if x else np.nan)
    adata_filtered = adata[~adata.obs['plot_anno'].isna()].copy()
    plt.figure()
    sq.pl.spatial_scatter(
        adata_filtered,
        color="plot_anno",
        palette=ListedColormap(['blue']),
        na_color=None,
        alpha=1,
        size=1.2,
        dpi=300,
        img_alpha=0.5,
        img_cmap="gray",
        crop_coord=crop_coord,
        title="",
        legend_loc='none',
        frameon=False,
    )
    plt.savefig(smooth_png_file, format="png", dpi=300, bbox_inches="tight")
    plt.close()


# %%
# 基于可视化结果和生物学常识，对部分Programs进行校准
# adjusted_programs = ['M0019']
# gmm_annotate_nonzero(
#     adata=adata,                           # AnnData 对象，包含数据和基因程序的频次加权平均表达
#     programs=adjusted_programs,                # 待注释的基因程序列表
#     n_components=3,                        # 普通情况下 GMM 的高斯成分数
#     p_threshold=0.95,                      # 判定高表达的后验概率阈值
#     log_transform=False,                   # 普通分布时是否对非零表达值进行对数变换
#     plot_dist_hist=True,                   # 是否绘制表达分布直方图
#     plot_prob_hist=True,                   # 是否绘制GMM概率分布直方图
#     max_iter=200,                          # GMM 最大迭代次数，控制拟合速度与精度
#     detect_longtail=False,                  # 是否开启长尾检测，用于识别稀有细胞类型
#     top_fraction=0.1,                      # 高表达部分的定义范围 (0.1% 的细胞作为高表达部分)
#     skew_cutoff=2.9,                       # 偏度阈值，超过则认为数据分布长尾
#     ratio_cutoff=5,                        # 高表达部分均值与前10%均值的倍数阈值
#     n_components_longtail=3,               # 长尾分布时 GMM 使用的高斯成分数目
#     p_threshold_longtail=0.95,             # 长尾分布时的后验概率阈值
#     log_transform_for_longtail=False,      # 长尾分布时是否对非零表达值进行对数变换
#     return_annotation_df=False,            # 是否返回注释结果 DataFrame 而不是直接更新到 adata.obs
#     random_state=42,                       # 随机种子，确保结果可复现
# )

# smooth_annotations(
#     adata=adata,                            # AnnData 对象，包含数据和基因程序的粗注释
#     programs=adjusted_programs,                 # 待平滑处理的基因程序列表
#     k_neighbors=24,                         # 最近邻数目，默认值24
#     min_neighbors=2                         # 至少需要多少个邻居被标记为相同 Program才保留该注释，默认值为2
# )

# %%
# smooth_png_file = f"figures/Colorectal_Cancer/{adjusted_programs[0]}_in_Colorectal_Cancer_8um_Program_Anno_Smooth_Adjusted.png"
# adata.obs['plot_anno'] = adata.obs[f"{adjusted_programs[0]}_anno_smooth"].apply(lambda x: adjusted_programs[0] if x else np.nan)
# adata_filtered = adata[~adata.obs['plot_anno'].isna()].copy()
# plt.figure()
# sq.pl.spatial_scatter(
#     adata_filtered,
#     color="plot_anno",
#     palette=ListedColormap(['blue']),
#     na_color=None,
#     alpha=1,
#     size=1.2,
#     dpi=300,
#     img_alpha=0.5,
#     img_cmap="gray",
#     crop_coord=crop_coord,
#     title="",
#     legend_loc='none',
#     frameon=False,
# )
# plt.savefig(smooth_png_file, format="png", dpi=300, bbox_inches="tight")
# plt.close()





# %%
# 3. 合并注释             
# 定义注释冲突解决函数
from sklearn.neighbors import NearestNeighbors

def resolve_conflicts(
    adata,
    target_programs,
    use_smoothed=False,
    k_neighbors=24,
    neighbor_majority_frac=0.90
):
    """
    对多个 Program 的细胞注释进行合并，支持以下逻辑：
      1) 是否使用平滑后的注释（use_smoothed 控制）；
      2) 自动计算 k_neighbors 的最近邻索引；
      3) 若某细胞被多个 Program 注释：
         3.1 若其邻居中 >= 90% (可调) 都属于同一 Program，则选该 Program；
         3.2 否则，根据表达分数(= rank(ascending=True)*expression)决策，数值越大，优先级越高。
    
    参数:
    - adata: AnnData对象，要求 adata.obsm["spatial"] 存放空间坐标
    - target_programs: list[str]，需合并注释的 Program 名
    - use_smoothed: bool，是否使用平滑后注释列 (f"{prog}_anno_smooth")；否则用 f"{prog}_anno"
    - k_neighbors: int，默认24，用于计算最近邻
    - neighbor_majority_frac: float，默认0.90；邻居中若某 Program 占比 >= 90% 时，直接注释为该 Program

    返回:
    - pd.Series，索引与 adata.obs 相同，列名 "merged_program"。
    """

    # 0) 检查并提取空间坐标
    if "spatial" not in adata.obsm_keys():
        raise ValueError("adata.obsm must contain 'spatial' coordinates under key 'spatial'.")
    spatial_coords = adata.obsm["spatial"]

    # 1) 计算最近邻
    k = k_neighbors + 1  # 包含自身
    nbrs = NearestNeighbors(n_neighbors=k, algorithm='auto').fit(spatial_coords)
    _, indices = nbrs.kneighbors(spatial_coords)

    n_obs = adata.n_obs
    combined_annotation = [None] * n_obs  # 用于存储最终注释结果

    # 2) 预先计算表达分数 (score = rank(ascending=True) * expression) 和注释mask
    expr_score = {}
    anno_dict = {}
    for prog in target_programs:
        program_col = f"{prog}_weighted_mean"
        if program_col not in adata.obs.columns:
            raise KeyError(f"'{program_col}' not found in adata.obs.")
        
        # 排名逻辑: ascending=True => 值越大 => rank 值越大
        rank_vals = adata.obs[program_col].rank(ascending=True).astype(float)
        expr_vals = adata.obs[program_col].values
        # 乘积 => 表达量越高 且 rank越大 => 分数越大
        expr_score[prog] = rank_vals * expr_vals

        # 选择 anno 列
        if use_smoothed:
            anno_col = f"{prog}_anno_smooth"
        else:
            anno_col = f"{prog}_anno"

        if anno_col not in adata.obs.columns:
            raise KeyError(f"'{anno_col}' not found in adata.obs.")
        
        anno_dict[prog] = adata.obs[anno_col].values

    # 3) 对每个细胞做合并注释
    for i in range(n_obs):
        # 找到该细胞被哪些 Program 注释
        annotated_programs = [p for p in target_programs if anno_dict[p][i]]

        if len(annotated_programs) == 0:
            combined_annotation[i] = "None"
            continue
        if len(annotated_programs) == 1:
            combined_annotation[i] = annotated_programs[0]
            continue

        # 多重注释 => step1: 邻居表决
        neighbor_idx = indices[i, 1:]  # 排除自身
        n_nb = len(neighbor_idx)

        # 统计邻居中各 Program 注释数量
        neighbor_counts = {}
        for prog in annotated_programs:
            neighbor_anno = anno_dict[prog][neighbor_idx]
            neighbor_counts[prog] = np.sum(neighbor_anno)

        # 寻找是否存在 >= neighbor_majority_frac 的 Program
        major_prog = None
        for prog in annotated_programs:
            frac = neighbor_counts[prog] / n_nb
            if frac >= neighbor_majority_frac:
                major_prog = prog
                break
        
        if major_prog is not None:
            # 若某个 Program 在邻居中占比 >= 90%，直接选它
            combined_annotation[i] = major_prog
            continue
        
        # step2: 若邻居表决无法决定 => 用表达分数
        best_prog = None
        best_score = -1
        for prog in annotated_programs:
            sc = expr_score[prog][i]
            if sc > best_score:
                best_score = sc
                best_prog = prog
        
        combined_annotation[i] = best_prog
    
    # 4) 返回 Series
    return pd.Series(combined_annotation, index=adata.obs.index, name="merged_program")


# %%
# # 列出准备参加合并注释的 Programs
show_programs = ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045','M0266', 'M0019', 'M0027',
                 'M0020', 'M0047', 'M0056', 'M0097', ]

# show_programs = ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045','M0266', 'M0019', 'M0027',
#                  'M0020', 'M0047', 'M0056', 'M0097', 
#                  'S0007','S0004','S0013']

# show_programs = ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045','M0266', 'M0019', 'M0027',
#                  'M0020', 'M0047', 'M0056', 'M0097', 
#                  'S0007']

# 生成合并注释
adata.obs["merged_annotation"] = resolve_conflicts(
    adata = adata,
    target_programs = show_programs,
    use_smoothed = True,            # 使用平滑后的注释 
    k_neighbors = 24,               # 邻居数
    neighbor_majority_frac = 0.90  # 对于注释冲突的Program，若某Program在邻居中占比 >= 90% （可选0到1），直接选它
    #neighbor_majority_frac = 1,     # 不考虑邻居，仅考虑表达排名
)
adata.obs["merged_annotation"].value_counts()

# %%
# 如果提前不加入S0007或某些特定programs来合并注释，可以手动添加肿瘤细胞的注释
adata.obs["S007_removed"] = adata.obs["S0007_anno_smooth"].copy()
adata.obs.loc[adata.obs["merged_annotation"] != "None", "S007_removed"] = False
adata.obs.loc[adata.obs["S007_removed"], "merged_annotation"] = "S0007"
adata.obs["merged_annotation"].value_counts()

# %%
# 对注释进行排序
adata.obs["merged_annotation"] = pd.Categorical(adata.obs["merged_annotation"], 
                                                ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045','M0266', 'M0019', 'M0027',
                                                 'M0020', 'M0047', 'M0056', 'M0097', 
                                                 'S0007', 'None'], 
                                                ordered=True)
adata.obs["merged_annotation"].cat.categories


# %%
# 可视化合并注释结果
from matplotlib.colors import ListedColormap
unique_annotations = adata.obs["merged_annotation"].unique()
n_colors = len(unique_annotations)
cmap = plt.get_cmap("tab20")
colors = cmap.colors[:n_colors]
custom_colormap = ListedColormap(colors)

sq.pl.spatial_scatter(
    adata,
    color = "merged_annotation",
    palette = custom_colormap,
    na_color = "lightgray",
    legend_na = False,
    alpha = 1,
    size = 1.2,
    dpi = 300,    
    img = False,
    #img_res_key =' lowres',
    #img_alpha = 0.5,
    #img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    #save = "Colorectal_Cancer/Colorectal_Cancer_8um_Merged_Annotation_AddS7S4S13.pdf"
)

# %%
# 提取非None细胞进行可视化
from matplotlib.colors import ListedColormap
adata_filtered = adata[adata.obs["merged_annotation"] != "None"].copy()
adata_filtered.obs["merged_annotation"].value_counts()
unique_annotations = adata_filtered.obs["merged_annotation"].unique()
n_colors = len(unique_annotations)
cmap = plt.get_cmap("tab20")  
colors = cmap.colors[:n_colors]
custom_colormap = ListedColormap(colors)

sq.pl.spatial_scatter(
    adata_filtered,
    color = "merged_annotation",
    palette = custom_colormap,
    na_color = "lightgray",
    legend_na = False,
    alpha = 1,
    size = 1.2,
    dpi = 300,
    img = False,
    #img_res_key = 'lowres',
    #img_alpha = 0.5,
    #img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    #save = "Colorectal_Cancer/Colorectal_Cancer_8um_Merged_Annotation_Test4.pdf"
)



# %%
# 根据原始注释可视化细胞
from matplotlib.colors import ListedColormap
unique_annotations = adata.obs["Raw_Cluster"].unique()
n_colors = len(unique_annotations)
# 自动生成配色
cmap = plt.get_cmap("tab20")  # 选择合适的 colormap，例如 "tab20"
colors = cmap.colors[:n_colors]  # 提取前 n_colors 个颜色
custom_colormap = ListedColormap(colors)
sq.pl.spatial_scatter(
    adata,
    color = "Raw_Cluster",
    palette = custom_colormap,
    alpha = 1,
    size = 1.2,
    dpi = 300,
    img_alpha = 0.5,
    img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    #save = "Colorectal_Cancer/Colorectal_Cancer_8um_Raw_Cluster.pdf"
)

# %%

# %%
# 计算注释结果相对原始数据集分析结果的ARI和NMI
from sklearn import metrics
ari = metrics.adjusted_rand_score(adata.obs["Raw_Cluster"], adata.obs["merged_annotation"])
nmi = metrics.normalized_mutual_info_score(adata.obs["Raw_Cluster"], adata.obs["merged_annotation"])
print(f"Adjusted Rand Index: {ari:.4f}")
print(f"Normalized Mutual Information: {nmi:.4f}")

# %%
# 去除S0007后再计算ARI和NMI
adata_filtered = adata[adata.obs["merged_annotation"] != "S0007"].copy()
ari = metrics.adjusted_rand_score(adata_filtered.obs["Raw_Cluster"], adata_filtered.obs["merged_annotation"])
nmi = metrics.normalized_mutual_info_score(adata_filtered.obs["Raw_Cluster"], adata_filtered.obs["merged_annotation"])
print(f"Adjusted Rand Index: {ari:.4f}")
print(f"Normalized Mutual Information: {nmi:.4f}")


# %%
# 保存现在的adata.obs为csv文件
coldata = adata.obs
# 删除部分列
coldata.drop(columns=['in_tissue', 'array_row' , 'array_col', 'expressed_gene_count', 'S007_removed'], 
             inplace=True)
coldata.to_csv("data/Colorectal_Cancer/Colorectal_Cancer_8um_Programs_Exp_and_Anno_Test4_250113.csv")
