
# %%
# 工作环境 ： ST_GGM
# 尝试对来自空间转录组测序的肠癌数据集进行分析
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
# ID 转换
adata.var['Symbol'] = adata.var_names
adata.var_names = adata.var['gene_ids']

# %%
# 数据标准化
sc.pp.normalize_total(adata, target_sum=1e4)
sc.pp.log1p(adata)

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
# 可视化测试
# PDF
sq.pl.spatial_scatter(adata, 
                      color="S0007_weighted_mean",
                      alpha = 0.8,
                      size = 1.2,
                      dpi = 300,
                      img_alpha = 1,
                      img_cmap = "gray",
                      cmap = "Reds",
                      crop_coord = crop_coord,
                      title = "",
                      colorbar=False,
                      #frameon = False,
                      #save = "Colorectal_Cancer/M0201_in_Colorectal_Cancer_8um_Program_WeightEXP.pdf"
                      )


# %%
# PNG
#plt.figure()
sq.pl.spatial_scatter(adata, 
                      color="M0201_weighted_mean",
                      alpha = 0.8,
                      size = 1.2,
                      dpi = 300,
                      img_alpha = 1,
                      img_cmap = "gray",
                      cmap = "Reds",
                      crop_coord = crop_coord,
                      title = "",
                      colorbar=False,
                      frameon = False 
                      )
#plt.savefig("figures/Colorectal_Cancer/M0201_in_Colorectal_Cancer_8um_Program_WeightEXP.png", format="png", dpi=300, bbox_inches="tight")
#plt.close()


# %%
# 循环做图
for program in Programs_ST_All:
    color_col = f"{program}_weighted_mean"
    
    pdf_file = f"Colorectal_Cancer/{program}_in_Colorectal_Cancer_8um_Program_WeightEXP.pdf"
    png_file = f"figures/Colorectal_Cancer/{program}_in_Colorectal_Cancer_8um_Program_WeightEXP.png"
    
    sq.pl.spatial_scatter(
        adata,
        color=color_col,
        alpha=0.8,
        size=1.2,
        dpi=300,
        img_alpha=1,
        img_cmap="gray",
        cmap="Reds",
        crop_coord=crop_coord,
        title="",
        colorbar=False,
        # frameon=False,  
        save=pdf_file
    )
    
    plt.figure() 
    sq.pl.spatial_scatter(
        adata,
        color=color_col,
        alpha=0.8,
        size=1.2,
        dpi=300,
        img_alpha=1,
        img_cmap="gray",
        cmap="Reds",
        crop_coord=crop_coord,
        title="",
        colorbar=False,
        frameon=False  
    )
    plt.savefig(png_file, format="png", dpi=300, bbox_inches="tight")
    plt.close()  


# %%
# 对部分肿瘤相关的Program单独用其他配色做图
Programs_ST_Tumor = ['S0007', 'M0621', 'S0006', 'M0062', 'S0004', 'S0013', 
                     'M0023', 'M0027', 'M0058', 'M0573', 'M1065']
for program in Programs_ST_Tumor:
    color_col = f"{program}_weighted_mean"
    
    pdf_file = f"Colorectal_Cancer/{program}_in_Colorectal_Cancer_8um_Program_WeightEXP_Blues.pdf"
    png_file = f"figures/Colorectal_Cancer/{program}_in_Colorectal_Cancer_8um_Program_WeightEXP_Blues.png"
    
    sq.pl.spatial_scatter(
        adata,
        color=color_col,
        alpha=0.8,
        size=1.2,
        dpi=300,
        img_alpha=1,
        img_cmap="gray",
        cmap="Blues",
        crop_coord=crop_coord,
        title="",
        colorbar=False,
        # frameon=False,  
        save=pdf_file
    )
    
    plt.figure() 
    sq.pl.spatial_scatter(
        adata,
        color=color_col,
        alpha=0.8,
        size=1.2,
        dpi=300,
        img_alpha=1,
        img_cmap="gray",
        cmap="Blues",
        crop_coord=crop_coord,
        title="",
        colorbar=False,
        frameon=False  
    )
    plt.savefig(png_file, format="png", dpi=300, bbox_inches="tight")
    plt.close()  



# %%
# H&E 染色图
sq.pl.spatial_scatter(adata,
                      color=None,         # 不绘制任何基因/obs
                      crop_coord = crop_coord,
                      img=True,           # 显示H&E图像
                      frameon=False,     
                      title="",
                      save = "Colorectal_Cancer/HE_staining.pdf"

)

# %%
plt.figure()
sq.pl.spatial_scatter(adata,
                      color=None,         # 不绘制任何基因/obs
                      crop_coord = crop_coord,
                      img=True,           # 显示H&E图像
                      frameon=False,      
                      title="",
)
plt.savefig("figures/Colorectal_Cancer/HE_staining.png", format="png", dpi=300, bbox_inches="tight") 
plt.close()  



# %%
# 构建示范图例PDF用于提取图例渐变色条
sq.pl.spatial_scatter(adata, 
                      color="S0007_weighted_mean",
                      alpha = 0.8,
                      size = 1.2,
                      dpi = 300,
                      img_alpha = 1,
                      img_cmap = "gray",
                      cmap = "Reds",
                      crop_coord = [(40809, 0, 41809, 22295)],
                      title = "",
                      colorbar=True,
                      save = "Colorectal_Cancer/Legend_Reds_Dot_Alpha_0_8_IMG_Alpha_1_Size_1_2_DPI_300.pdf"
                      )

sq.pl.spatial_scatter(adata, 
                      color="S0007_weighted_mean",
                      alpha = 0.8,
                      size = 1.2,
                      dpi = 300,
                      img_alpha = 1,
                      img_cmap = "gray",
                      cmap = "Blues",
                      crop_coord = [(40809, 0, 41809, 22295)],
                      title = "",
                      colorbar=True,
                      save = "Colorectal_Cancer/Legend_Blues_Dot_Alpha_0_8_IMG_Alpha_1_Size_1_2_DPI_300.pdf"
                      )

# %%

# %%
Programs_ST_All







# %%
###############
# 下面我们尝试根据模块平均表达值对细胞类型进行注释
# 观察表达分布
PP = 'M0283'
plt.hist(adata.obs[f"{PP}_weighted_mean"].values[adata.obs[f"{PP}_weighted_mean"].values >0 ], bins=100)


# %%
# 参与细胞类型注释的 Programs
anno_programs = ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045', 'M0266', 'S0007',
                 'M0019', 'M0027', 'M0621', 'S0006', 'M0062', 'S0004', 'S0013',
                 'M0023', 'M0058', 'M0573', 'M1065']

#anno_programs = ['M0201', 'M0283', 'S0007',]


# %%
# 1 计算所有细胞的最近邻细胞
from sklearn.neighbors import NearestNeighbors
spatial_coords = adata.obsm["spatial"]

# 手动定义 neighbors 的数量（例如 24 个）
k_neighbours = 24
k = k_neighbours + 1  # +1 是因为自身也会被算进去
nbrs = NearestNeighbors(n_neighbors=k, algorithm='auto').fit(spatial_coords)
distances, indices = nbrs.kneighbors(spatial_coords)

# %%
# 2. 粗注释
# 方案1 ： 通过均值和标准差来判断是否注释  (均值 + 2 * 标准差)
# for program in anno_programs:
#     program_col = f"{program}_weighted_mean"
#     mean_value = adata.obs[program_col].mean()
#     std_value = adata.obs[program_col].std()
#     threshold = mean_value + 2 * std_value
    
#     # 注释列：布尔值
#     adata.obs[f"{program}_anno"] = adata.obs[program_col] > threshold

# 方案2 ： 通过高斯混合模型来判断是否注释
# from sklearn.mixture import GaussianMixture
# # 2.1 训练 GMM 并标记高表达
# for program in anno_programs:
#     col_name = f"{program}_weighted_mean"
#     X = adata.obs[col_name].values.reshape(-1, 1)
    
#     # 可选：若数据有极端高值，可先对表达值做 clip 或 log1p
#     # X = np.clip(X, None, np.percentile(X, 99))  # 只做上截断示例
#     # X = np.log1p(X)  # 如果倾向用 log 变换
    
#     # 拟合 2 成分 GMM
#     gmm = GaussianMixture(n_components=2, random_state=42)
#     gmm.fit(X)
    
#     # 获取 2 个成分的均值
#     means = gmm.means_.flatten()
#     # high_cluster 索引 (0 或 1)
#     high_cluster = np.argmax(means)
    
#     # 后验概率 (n_cells x n_components)
#     proba = gmm.predict_proba(X)
#     # 取出高表达成分对应的概率向量
#     high_probs = proba[:, high_cluster]
    
#     # 如果希望只标记概率 >= 0.95 的细胞为 True，其他为 False
#     # 也可以只使用 clusters = gmm.predict(X) 的结果
#     p_threshold = 1  # 可根据需求修改
#     adata.obs[f"{program}_anno"] = np.zeros(len(adata.obs[col_name].values), dtype=bool) 
#     adata.obs[f"{program}_anno"] = (high_probs >= p_threshold)

# 方案2改进，去除0值
# 设计注释函数
# from sklearn.mixture import GaussianMixture
# def gmm_annotate_nonzero(
#     adata,
#     programs,
#     n_components=2,
#     p_threshold=0.7,
#     log_transform=False,
#     random_state=42,
#     plot_hist=True,
#     max_iter=100
# ):
#     """
#     使用 GMM 对每个 Program 的非零表达部分进行分群，
#     然后将高表达判定结果映射回所有细胞(0视为非高表达)。

#     参数：
#     - adata: AnnData 对象
#     - programs: list[str]，需要处理的 program 名
#     - n_components: GMM 中高斯成分个数，默认2
#     - p_threshold: 判定高表达的后验概率阈值
#     - log_transform: 是否对非零表达做 log1p 变换
#     - random_state: GMM 随机种子
#     - plot_hist: 是否绘制分布图
#     - max_iter: GMM 最大迭代次数，默认为100
#     """

#     for prog in programs:
#         print("=" * 50)
#         print(f"Program: {prog}")

#         col_name = f"{prog}_weighted_mean"
#         X_all = adata.obs[col_name].values  # shape: (n_obs,)

#         # 1) 统计 0 非 0 值
#         num_total = len(X_all)
#         num_non_zero = num_total - np.sum(X_all == 0)
#         print(f"  - Total cells: {num_total}")
#         print(f"  - Non_zero cells: {num_non_zero}")

#         # 2) 筛选非零
#         non_zero_mask = (X_all > 0)
#         X_non_zero = X_all[non_zero_mask].reshape(-1, 1)

#         # 如果全是 0，就直接跳过
#         if len(X_non_zero) == 0:
#             print("  -> 全部都是 0 值，跳过 GMM 拟合，该 Program 的注释都置为 False")
#             adata.obs[f"{prog}_anno"] = False
#             continue

#         # 3) 可选对数变换
#         if log_transform:
#             X_non_zero = np.log1p(X_non_zero)
#             print("  -> 对非 0 值进行了 np.log1p 变换")

#         # 可选：绘制非零值分布直方图
#         if plot_hist:
#             plt.figure(figsize=(5, 3))
#             plt.hist(X_non_zero, bins=100, color="#377eb8")
#             plt.title(f"{prog}: Non-zero distribution {'(log1p)' if log_transform else ''}")
#             plt.xlabel("Expression" if not log_transform else "log1p(Expression)")
#             plt.ylabel("Count")
#             plt.tight_layout()
#             plt.show()

#         # 4) 拟合 GMM，添加 max_iter 超参数
#         gmm = GaussianMixture(
#             n_components=n_components,
#             random_state=random_state,
#             max_iter=max_iter
#         )
#         gmm.fit(X_non_zero)

#         # 5) 打印 GMM 拟合信息
#         means = gmm.means_.flatten()
#         covars = gmm.covariances_
#         weights = gmm.weights_
#         print(f"  - GMM converged: {gmm.converged_}")
#         print(f"  - GMM iteration used: {gmm.n_iter_}/{max_iter}")
#         print(f"  - GMM means: {means}")
#         # 若 covariances_ 是 (n_components, 1, 1)，则 flatten
#         if covars.ndim == 3 and covars.shape[1] == 1 and covars.shape[2] == 1:
#             covars = covars.flatten()
#         print(f"  - GMM covariances: {covars}")
#         print(f"  - GMM weights: {weights}")

#         # 6) 判断哪一簇均值最高
#         high_cluster = np.argmax(means)

#         # 7) 后验概率
#         proba = gmm.predict_proba(X_non_zero)
#         high_probs_non_zero = proba[:, high_cluster]

#         # 绘制概率分布
#         if plot_hist:
#             plt.figure(figsize=(5, 3))
#             plt.hist(high_probs_non_zero, bins=100, color="#4daf4a")
#             plt.title(f"{prog}: Probability of High Cluster")
#             plt.xlabel("Probability")
#             plt.ylabel("Count")
#             plt.tight_layout()
#             plt.show()

#         # 8) 判定高表达
#         is_high_non_zero = (high_probs_non_zero >= p_threshold)

#         # 映射回所有细胞
#         is_high_all = np.zeros(num_total, dtype=bool)
#         is_high_all[non_zero_mask] = is_high_non_zero
#         adata.obs[f"{prog}_anno"] = is_high_all

#         # 9) 打印高表达细胞数
#         num_high = np.sum(is_high_all)
#         pct_high = num_high / num_total * 100
#         print(f"  - p_threshold={p_threshold}")
#         print(f"  - High expression cells: {num_high} ({pct_high:.2f}%)")
#         print("=" * 50, "\n")

# 方案2改进，添加稀有细胞类型检验
from sklearn.mixture import GaussianMixture
from scipy.stats import skew

def gmm_annotate_nonzero(
    adata,
    programs,
    n_components=2,
    p_threshold=0.8,
    log_transform=False,
    random_state=42,
    plot_hist=True,
    max_iter=100,
    detect_longtail=True,        # 是否开启长尾检测
    top_fraction=1,              # 高表达部分的定义范围，默认前1% (0.001~50)
    skew_cutoff=3,             # 偏度阈值
    ratio_cutoff=5,              # 高表达部分平均值与中位数的倍数阈值
    n_components_longtail=3,     # 长尾时使用的 GMM 成分数
    log_transform_for_longtail=True  # 长尾时是否对非零数据做 log1p
):
    """
    使用 GMM 对每个 Program 的非零表达部分进行分群，
    然后将高表达判定结果映射回所有细胞(0视为非高表达)。

    参数：
    - adata: AnnData 对象
    - programs: list[str]，需要处理的 program 名
    - n_components: (普通情况下) GMM 中高斯成分个数，默认2
    - p_threshold: 判定高表达的后验概率阈值
    - log_transform: 是否对非零表达做 log1p 变换(当 detect_longtail=False 或 未触发长尾时)
    - random_state: GMM 随机种子
    - plot_hist: 是否绘制分布图
    - max_iter: GMM 最大迭代次数，默认为100

    # 长尾处理相关
    - detect_longtail: 是否开启长尾检测
    - skew_cutoff: 若偏度 > skew_cutoff，则认为分布长尾
    - ratio_cutoff: 高表达部分平均值与中位数的倍数阈值
    - n_components_longtail: 长尾时使用的 GMM 成分数(默认3)
    - log_transform_for_longtail: 仅在长尾时对非零表达做 log1p
    - top_fraction: 高表达部分的定义范围 (百分比)，取值范围为 0.001 到 50
    """

    for prog in programs:
        print("=" * 50)
        print(f"Program: {prog}")

        col_name = f"{prog}_weighted_mean"
        X_all = adata.obs[col_name].values  # shape: (n_obs,)

        # 1) 统计 0/非0 值
        num_total = len(X_all)
        num_zero = np.sum(X_all == 0)
        num_non_zero = num_total - num_zero
        print(f"  - Total cells: {num_total}")
        print(f"  - Zero cells: {num_zero}")
        print(f"  - Non-zero cells: {num_non_zero}")

        # 2) 筛选非零
        non_zero_mask = (X_all > 0)
        X_non_zero = X_all[non_zero_mask]

        # 如果全是 0，就直接跳过
        if len(X_non_zero) == 0:
            print("  -> All values are 0, GMM fitting is skipped")
            adata.obs[f"{prog}_anno"] = False
            print("=" * 50, "\n")
            continue

        # 3) 如开启了长尾检测，则计算 skew 和高表达部分的倍数比
        if detect_longtail:
            current_skew = skew(X_non_zero, bias=False)

            # 计算高表达部分和前10%的平均值
            if not (0.001 <= top_fraction <= 5):
                raise ValueError("top_fraction must be between 0.001 and 5.")

            # 高表达部分的百分位
            top_cutoff = 100 - top_fraction
            high_values = X_non_zero[X_non_zero >= np.percentile(X_non_zero, top_cutoff)]
            mean_high_values = np.mean(high_values)

            # 前10%的平均值
            top_10_cutoff = 90  # 前10%对应百分位
            top_10_values = X_non_zero[X_non_zero >= np.percentile(X_non_zero, top_10_cutoff)]
            mean_top_10_values = np.mean(top_10_values)

            # 高表达部分与前10%平均值的倍数
            ratio_high_top10 = mean_high_values / mean_top_10_values if mean_top_10_values > 0 else np.inf

            # 打印信息
            print(f"  - Skewness: {current_skew:.2f}")
            print(f"  - Mean of top {top_fraction}%: {mean_high_values:.4f}")
            print(f"  - Mean of top 10%: {mean_top_10_values:.4f}")
            print(f"  - Ratio ([top {top_fraction}% mean]/[top 10% mean]): {ratio_high_top10:.2f}")

            # 判断是否为长尾分布
            is_longtail = (current_skew > skew_cutoff) or (ratio_high_top10 > ratio_cutoff)
            if is_longtail:
                print("  -> Long tail distribution")
                # 决定是否 log1p
                if log_transform_for_longtail:
                    X_non_zero = np.log1p(X_non_zero)
                    print("    (Perform log1p transformation on non-zero expressions)")
                # 使用更多的 GMM 成分
                n_components_use = n_components_longtail
            else:
                print("  -> Not long-tail distribution")
                # 若未检测到长尾，则看一下原先的 log_transform 是否为 True
                if log_transform:
                    X_non_zero = np.log1p(X_non_zero)
                    print("    (Perform log1p transformation on non-zero expressions)")
                n_components_use = n_components
        else:
            # 若未开启长尾检测，就全程按固定逻辑
            if log_transform:
                X_non_zero = np.log1p(X_non_zero)
                print("  -> Perform log1p transformation on non-zero expressions")
            n_components_use = n_components

        # (可选) 绘制非零值分布直方图
        if plot_hist:
            plt.figure(figsize=(5, 3))
            plt.hist(X_non_zero, bins=100, color="#377eb8")
            plt.title(f"{prog}: Non-zero distribution")
            plt.xlabel("Expression" if not log_transform else "log1p(Expression)")
            plt.ylabel("Count")
            plt.tight_layout()
            plt.show()

        # 4) 拟合 GMM
        X_non_zero_2d = X_non_zero.reshape(-1, 1)
        gmm = GaussianMixture(
            n_components=n_components_use,
            random_state=random_state,
            max_iter=max_iter
        )
        gmm.fit(X_non_zero_2d)

        # 5) 打印 GMM 拟合信息
        means = gmm.means_.flatten()
        covars = gmm.covariances_
        weights = gmm.weights_
        print(f"  - GMM converged: {gmm.converged_}")
        print(f"  - GMM iteration used: {gmm.n_iter_}/{max_iter}")
        print(f"  - GMM means: {means}")
        # 若 covariances_ 是 (n_components, 1, 1)，则 flatten
        if covars.ndim == 3 and covars.shape[1] == 1 and covars.shape[2] == 1:
            covars = covars.flatten()
        print(f"  - GMM covariances: {covars}")
        print(f"  - GMM weights: {weights}")

        # 6) 判断哪一簇均值最高
        high_cluster = np.argmax(means)

        # 7) 后验概率
        proba = gmm.predict_proba(X_non_zero_2d)
        high_probs_non_zero = proba[:, high_cluster]

        # (可选) 绘制概率分布
        if plot_hist:
            plt.figure(figsize=(5, 3))
            plt.hist(high_probs_non_zero, bins=100, color="#4daf4a")
            plt.title(f"{prog}: Probability of High Cluster")
            plt.xlabel("Probability")
            plt.ylabel("Count")
            plt.tight_layout()
            plt.show()

        # 8) 判定高表达
        is_high_non_zero = (high_probs_non_zero >= p_threshold)

        # 映射回所有细胞
        is_high_all = np.zeros(num_total, dtype=bool)
        is_high_all[non_zero_mask] = is_high_non_zero
        adata.obs[f"{prog}_anno"] = is_high_all

        # 9) 打印高表达细胞数
        num_high = np.sum(is_high_all)
        pct_high = num_high / num_total * 100
        print(f"  - p_threshold={p_threshold}")
        print(f"  - High expression cells: {num_high} ({pct_high:.2f}%)")
        print("=" * 50, "\n")


# %%
# 进行注释
gmm_annotate_nonzero(
    adata = adata,
    programs = anno_programs,
    n_components = 2,           # 普通情况下的成分数
    p_threshold = 0.95,         # 判定高表达阈值
    log_transform = False,      # 普通分布时是否对数变换
    random_state = 42,
    plot_hist = True,
    max_iter = 200,
    detect_longtail = True,     # 开启长尾检测
    top_fraction=0.1,              # 高表达部分的定义范围，默认前1% (0.001~50)
    skew_cutoff = 3,
    ratio_cutoff = 5,
    n_components_longtail = 3,  # 长尾时使用更多成分
    log_transform_for_longtail = False  # 长尾时是否对数变换
)



# %%
# 3. 平滑注释
for program in anno_programs:
    anno_col = f"{program}_anno"
    
    program_mask = adata.obs[anno_col].values  # 初步注释的布尔值
    corrected_mask = np.zeros(len(program_mask), dtype=bool)
    
    for i in range(len(program_mask)):
        if not program_mask[i]:
            # 如果这个细胞本来就没被注释，则不需要继续判断
            continue
        
        # 取出它的 k-邻居（不算自身），所以是 indices[i, 1:]
        neighbor_idx = indices[i, 1:]
        
        # 统计邻居中被注释为该 Program 的数量
        neighbor_annotations = program_mask[neighbor_idx]
        if np.sum(neighbor_annotations) >= 2:  
            corrected_mask[i] = True
        else:
            corrected_mask[i] = False
 
    # 更新注释结果
    adata.obs[f"{program}_anno_smooth"] = corrected_mask

    # 打印注释结果
    initial_count = np.sum(program_mask)
    smoothed_count = np.sum(corrected_mask)
    print(f"Program: {program}")
    print(f"  Initial annotated cells: {initial_count}")
    print(f"  Smoothed annotated cells: {smoothed_count}")


# %%

# %%
# 可视化
from matplotlib.colors import ListedColormap
adata.obs['plot_anno'] = adata.obs['M0019_anno'].apply(lambda x: 'M0315' if x else np.nan)
adata_filtered = adata[~adata.obs['plot_anno'].isna()].copy()
sq.pl.spatial_scatter(adata_filtered, 
                      color = "plot_anno",
                      palette = ListedColormap(['blue']) ,
                      na_color = None, 
                      alpha = 1,
                      size = 1.2,
                      dpi = 300,
                      img_alpha = 0.5,
                      img_cmap = "gray",
                      crop_coord = crop_coord,
                      title = "",
                      legend_loc='none',
                      frameon = False,
                      )


# %%
from matplotlib.colors import ListedColormap
adata.obs['plot_anno'] = adata.obs['M0019_anno_smooth'].apply(lambda x: 'M0315' if x else np.nan)
adata_filtered = adata[~adata.obs['plot_anno'].isna()].copy()
sq.pl.spatial_scatter(adata_filtered, 
                      color = "plot_anno",
                      palette = ListedColormap(['blue']) ,
                      na_color = None, 
                      alpha = 1,
                      size = 1.2,
                      dpi = 300,
                      img_alpha = 0.5,
                      img_cmap = "gray",
                      crop_coord = crop_coord,
                      title = "",
                      legend_loc='none',
                      frameon = False,
                      )

# %%



# %%
# 4. 合并注释
# # 列出参加合并注释的 Programs
show_programs = ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045','M0266', 'M0019', 'M0027']

# %%                 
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
        
        # 修正后的排名逻辑: ascending=True => 值越大 => rank 值越大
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
# 生成最终合并注释列
adata.obs["show_annotation"] = resolve_conflicts(
    adata = adata,
    target_programs = show_programs,
    use_smoothed = True,            # 使用平滑后的注释 
    k_neighbors = 24,               # 邻居数
    #neighbor_majority_frac = 0.90  # 90% 邻居
)

# %%
adata.obs["show_annotation"].value_counts()


# %%
adata_filtered = adata[adata.obs["show_annotation"] != "None"]
from matplotlib.colors import ListedColormap

# 获取所有非 None 的注释类别
unique_annotations = adata_filtered.obs["show_annotation"].unique()
n_colors = len(unique_annotations)

# 自动生成配色
cmap = plt.get_cmap("tab20")  # 选择合适的 colormap，例如 "tab20"
colors = cmap.colors[:n_colors]  # 提取前 n_colors 个颜色
custom_colormap = ListedColormap(colors)

# %%
sq.pl.spatial_scatter(
    adata_filtered,
    color = "show_annotation",
    palette = custom_colormap,
    na_color = None,  # 忽略 None
    alpha = 1,
    size = 1.2,
    dpi = 300,
    img_alpha = 0.5,
    img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    save = "Colorectal_Cancer/merged_annotation_test1.pdf"
)
# %%
adata.obs.head()



# %%
# 添加肿瘤细胞
adata.obs["S007_removed"] = adata.obs["S0007_anno_smooth"]
adata.obs["S007_removed"][adata.obs["show_annotation"] != "None"] = False

adata.obs["show_annotation_tumor"]  = adata.obs["show_annotation"]
adata.obs["show_annotation_tumor"][adata.obs["S007_removed"]] = "S0007"

adata.obs["show_annotation_tumor"].value_counts()

# %%
adata_filtered = adata[adata.obs["show_annotation_tumor"] != "None"]
from matplotlib.colors import ListedColormap

# 获取所有非 None 的注释类别
unique_annotations = adata_filtered.obs["show_annotation_tumor"].unique()
n_colors = len(unique_annotations)

# 自动生成配色
cmap = plt.get_cmap("tab20")  # 选择合适的 colormap，例如 "tab20"
colors = cmap.colors[:n_colors]  # 提取前 n_colors 个颜色
custom_colormap = ListedColormap(colors)

# %%
sq.pl.spatial_scatter(
    adata_filtered,
    color = "show_annotation_tumor",
    palette = custom_colormap,
    na_color = None,  # 忽略 None
    alpha = 1,
    size = 1.2,
    dpi = 300,
    img_alpha = 0.5,
    img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    save = "Colorectal_Cancer/merged_annotation_test3.pdf"
)

# %%
adata.obs.head()

# %%
adata.obs["expressed_gene_count"] = adata.X.astype(bool).sum(axis=1)
adata.obs["expressed_gene_count"].describe()

# %%
adata.obs["expressed_gene_count"][adata.obs["expressed_gene_count"] > 100] = 100
adata.obs["expressed_gene_count"].describe()

# %%
sq.pl.spatial_scatter(
    adata,
    color = "expressed_gene_count",
    cmap = 'Reds',
    alpha = 0.8,
    size = 1.2,
    dpi = 300,
    img_alpha = 0.5,
    img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
)
# %%
adata.obs["show_annotation_tumor"].value_counts()
# %%
adata.obs["show_annotation_tumor"][adata.obs["expressed_gene_count"] < 100].value_counts()

# %%
adata_filtered = adata[adata.obs["expressed_gene_count"] < 100]
unique_annotations = adata_filtered.obs["show_annotation_tumor"].unique()
n_colors = len(unique_annotations)
cmap = plt.get_cmap("tab20") 
colors = cmap.colors[:n_colors]
custom_colormap = ListedColormap(colors)

# %%
sq.pl.spatial_scatter(
    adata_filtered,
    color = "show_annotation_tumor",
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
)

# %%

# %%
# 表达分布染色
sq.pl.spatial_scatter(
    adata,
    color = "expressed_gene_count",
    cmap = "Reds",
    alpha = 1,
    size = 1.2,
    dpi = 300,
    img_alpha = 0.5,
    img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    save = "Colorectal_Cancer/Colorectal_Cancer_8um_Expressed_Gene_Counts.pdf"
)
# %%
adata.obs["expressed_gene_count_cutoff"] = adata.obs["expressed_gene_count"].copy()
adata.obs["expressed_gene_count_cutoff"][adata.obs["expressed_gene_count"] > 100] = 100
sq.pl.spatial_scatter(
    adata,
    color = "expressed_gene_count_cutoff",
    cmap = "Reds",
    alpha = 1,
    size = 1.2,
    dpi = 300,
    img_alpha = 0.5,
    img_cmap = "gray",
    crop_coord = crop_coord,
    title = "",
    #legend_loc = "none",
    frameon = False,
    save = "Colorectal_Cancer/Colorectal_Cancer_8um_Expressed_Gene_Counts_Cutoff.pdf"
)
# %%
