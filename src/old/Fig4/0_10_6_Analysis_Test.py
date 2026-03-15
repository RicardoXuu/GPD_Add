
# %%
# 工作环境 ： ST_GGM
# 尝试对Colon Cancer中注释得到的细胞类型进行功能分析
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
# 读取ColData
coldata = pd.read_csv("data/Colorectal_Cancer/Colorectal_Cancer_8um_Programs_Exp_and_Anno_Test4_250113.csv", index_col=0,header=0,sep=',')
coldata.head()

# %%
# 添加obs信息
adata.obs = pd.concat([adata.obs, coldata], axis=1)
adata.obs.head()

# %%
# 定义需要作为Category的列
adata.obs['Raw_Cluster'] = adata.obs['Raw_Cluster'].astype('category')
adata.obs["merged_annotation"] = pd.Categorical(adata.obs["merged_annotation"], 
                                                ['M0201', 'M0283', 'M0566', 'M0315', 'M0186', 'M0045','M0266', 'M0019', 'M0027',
                                                 'M0020', 'M0047', 'M0056', 'M0097', 
                                                 'S0007', 'None'], 
                                                ordered=True)

# %%
# 读取 Programs 信息
gene_programs = pd.read_csv("data/Pannetwork.novel.programs.txt", sep='\t')

# %%
# 提取 Programs 的 Top30 Gene
gene_programs_top30 = gene_programs.groupby('Group').head(30)
gene_programs_top30['Group'].value_counts()





################################################


# %%
# 尝试找出M19前三十个基因中 不符合M19整体表达趋势的基因
gene_programs_top30_M19 = gene_programs_top30[gene_programs_top30['Group'] == 'M0019']
# 提取包含在adata中的基因
gene_programs_top30_M19 = gene_programs_top30_M19[gene_programs_top30_M19['Gene'].isin(adata.var_names)]
gene_programs_top30_M19['Gene'].values

# %%
for gene in gene_programs_top30_M19['Gene'].values:
    png_file = f"figures/Colorectal_Cancer/M19_{gene}_{gene_programs_top30_M19['Symbl'][gene_programs_top30_M19['Gene'] == gene].values[0]}_in_Colorectal_Cancer_8um_Program_EXP.png"
    plt.figure() 
    sq.pl.spatial_scatter(
        adata,
        color=gene,
        alpha=0.8,
        size=1.2,
        dpi=300,
        img_res_key="lowres",
        img_alpha=1,
        img_cmap="gray",
        cmap="Reds",
        crop_coord=crop_coord,
        title=f"{gene} : {gene_programs_top30_M19['Symbl'][gene_programs_top30_M19['Gene'] == gene].values[0]}",
        colorbar=False,
        #frameon=False,    
    )
    plt.savefig(png_file, format="png", dpi=300, bbox_inches="tight")
    plt.close()

# %%


# %%


# %%
