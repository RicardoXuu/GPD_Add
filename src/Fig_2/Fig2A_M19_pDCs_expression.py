
# %%
# # Fig 2A - M19 pDCs expression
# 从部分单细胞数据集中可视化程序M19 中的部分module在不同数据集中的表达情况 
# https://cellxgene.cziscience.com/e/ed5d841d-6346-47d4-ab2f-7119ad7e3a35.cxg/
# N1408_M2
# N1411_M3
# Hao et al. (2021) Cell
# https://doi.org/10.1016/j.cell.2021.04.048

# https://cellxgene.cziscience.com/e/218acb0f-9f2f-4f76-b90b-15a4b7c7f629.cxg/
# N0562_M1
# Perez et al. (2022) Science
# https://doi.org/10.1126/science.abf1970

# https://cellxgene.cziscience.com/e/01ad3cd7-3929-4654-84c0-6db05bd5fd59.cxg/
# N1071_M10
# N1060_M12
# van der Wijst et al. (2021) Sci. Transl. Med.
# https://doi.org/10.1126/scitranslmed.abh2624

# https://cellxgene.cziscience.com/e/3faad104-2ab8-4434-816d-474d8d2641db.cxg/
# N1639_N4
# Yazar et al. (2022) Science
# https://doi.org/10.1126/science.abf3041

# https://cellxgene.cziscience.com/e/b0e547f0-462b-4f81-b31b-5b0a5d96f537.cxg/
# N1560_M5
# Kock et al. (2025) Cell
# https://doi.org/10.1016/j.cell.2025.02.017


# %%
import os 
os.chdir("/dta/ypxu/ScAutoAnno/Python_Project/Fig_Plot")
os.getcwd()

# %%
import scanpy as sc
import os
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
import gc

# %%
# 读取程序M19的信息
Program_M19 = pd.read_csv("data/census_human/Pannetwork.programs.txt", sep="\t", index_col=None)
Program_M19 = Program_M19[Program_M19['Group'] == 'M0019']
Program_M19.index = range(len(Program_M19))
# %%
# 读取完整网络并提取各个模块
Modules_detail = pd.read_csv("data/census_human/gep.gene.annotation.txt", sep="\t", index_col=None)

Module_N1408_M2 = Modules_detail[Modules_detail['ModuleID'] == 'N1408_M2']
Module_N1408_M2.index = range(len(Module_N1408_M2))
Module_N1411_M3 = Modules_detail[Modules_detail['ModuleID'] == 'N1411_M3']
Module_N1411_M3.index = range(len(Module_N1411_M3))
Module_N0562_M1 = Modules_detail[Modules_detail['ModuleID'] == 'N0562_M1']
Module_N0562_M1.index = range(len(Module_N0562_M1))
Module_N1060_M12 = Modules_detail[Modules_detail['ModuleID'] == 'N1060_M12']
Module_N1060_M12.index = range(len(Module_N1060_M12))
Module_N1071_M10 = Modules_detail[Modules_detail['ModuleID'] == 'N1071_M10']
Module_N1071_M10.index = range(len(Module_N1071_M10))
Module_N1639_M4 = Modules_detail[Modules_detail['ModuleID'] == 'N1639_M4']
Module_N1639_M4.index = range(len(Module_N1639_M4))
Module_N1560_M5 = Modules_detail[Modules_detail['ModuleID'] == 'N1560_M5']
Module_N1560_M5.index = range(len(Module_N1560_M5))

del(Modules_detail)
gc.collect()    

# %%
# 构建用于计算平均表达值的数据表，数据表包括4列，分别为GeneSets_ID, Gene, Symbol, Weight。
# 对于每个基因集，仅使用前30个基因参与计算。
# 对于程序M19，其Weight列来自SampleNum列
# 对于其他模块，其Weight列来自Degree列
rows = []
# Program M19
for i in range(len(Program_M19)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'Program_M19',        
            'Gene':        Program_M19.iloc[i]['Gene'],      
            'Symbol':      Program_M19.iloc[i]['Symbol'],    
            'Weight':      Program_M19.iloc[i]['SampleNum']  
        }
        rows.append(row_dict)
# Module_N1408_M2
for i in range(len(Module_N1408_M2)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N1408_M2',        
            'Gene':        Module_N1408_M2.iloc[i]['Gene'],      
            'Symbol':      Module_N1408_M2.iloc[i]['Symbol'],    
            'Weight':      Module_N1408_M2.iloc[i]['Degree']  
        }
        rows.append(row_dict)
# Module_N1411_M3
for i in range(len(Module_N1411_M3)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N1411_M3',        
            'Gene':        Module_N1411_M3.iloc[i]['Gene'],      
            'Symbol':      Module_N1411_M3.iloc[i]['Symbol'],    
            'Weight':      Module_N1411_M3.iloc[i]['Degree']  
        }
        rows.append(row_dict)
# Module_N0562_M1
for i in range(len(Module_N0562_M1)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N0562_M1',        
            'Gene':        Module_N0562_M1.iloc[i]['Gene'],      
            'Symbol':      Module_N0562_M1.iloc[i]['Symbol'],    
            'Weight':      Module_N0562_M1.iloc[i]['Degree']  
        }
        rows.append(row_dict)
# Module_N1060_M12
for i in range(len(Module_N1060_M12)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N1060_M12',        
            'Gene':        Module_N1060_M12.iloc[i]['Gene'],      
            'Symbol':      Module_N1060_M12.iloc[i]['Symbol'],    
            'Weight':      Module_N1060_M12.iloc[i]['Degree']  
        }
        rows.append(row_dict)
# Module_N1071_M10
for i in range(len(Module_N1071_M10)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N1071_M10',        
            'Gene':        Module_N1071_M10.iloc[i]['Gene'],      
            'Symbol':      Module_N1071_M10.iloc[i]['Symbol'],    
            'Weight':      Module_N1071_M10.iloc[i]['Degree']  
        }
        rows.append(row_dict)
# Module_N1639_M4
for i in range(len(Module_N1639_M4)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N1639_M4',        
            'Gene':        Module_N1639_M4.iloc[i]['Gene'],      
            'Symbol':      Module_N1639_M4.iloc[i]['Symbol'],    
            'Weight':      Module_N1639_M4.iloc[i]['Degree']  
        }
        rows.append(row_dict)
# Module_N1560_M5
for i in range(len(Module_N1560_M5)):
    if i < 30:
        row_dict = {
            'GeneSets_ID': 'N1560_M5',        
            'Gene':        Module_N1560_M5.iloc[i]['Gene'],      
            'Symbol':      Module_N1560_M5.iloc[i]['Symbol'],    
            'Weight':      Module_N1560_M5.iloc[i]['Degree']  
        }
        rows.append(row_dict)

# %%
# 构建总的GeneSets数据表
total_GeneSets = pd.concat(
    [pd.DataFrame(rows)],
    ignore_index=True
)
total_GeneSets

# %%
# 设置颜色参考
cell_color_dict = {
    'pDC': '#59A14F', # 参考之前设置的DCs程序颜色
    'Others': '#D3D3D3'
}

# %%
# 设计程序加权表达的计算函数
import numpy as np
import pandas as pd
import scipy.sparse as sp
from anndata import AnnData

def add_weighted_geneset_expression(adata, GeneSets):
    """
    """
    X = adata.X.copy()
    if sp.issparse(X):
        X = X.tocsr()
    else:
        X = np.asarray(X)
    
    gene_to_col = {g: idx for idx, g in enumerate(adata.var_names)}

    for geneset_id, sub_df in GeneSets.groupby('GeneSets_ID'):
        genes = sub_df['Gene'].astype(str).values
        weights = sub_df['Weight'].astype(float).values
        
        valid_mask = [g in gene_to_col for g in genes]
        if not any(valid_mask):
            print(f"[add_weighted_geneset_expression] Warning: no valid genes found in adata for {geneset_id}, skipping.")
            continue
        
        genes_valid   = [g for g, keep in zip(genes, valid_mask) if keep]
        weights_valid = np.array([w for w, keep in zip(weights, valid_mask) if keep], dtype=float)
        
        weight_sum = weights_valid.sum()
        if weight_sum == 0:
            weights_valid = np.ones_like(weights_valid) / len(weights_valid)
        else:
            weights_valid = weights_valid / weight_sum  
        
        col_idx = [gene_to_col[g] for g in genes_valid]
        
        if sp.issparse(X):
            X_sub = X[:, col_idx]
            expr_vec = X_sub.dot(weights_valid)
            expr_vec = np.asarray(expr_vec).ravel()
        else:
            X_sub = X[:, col_idx]  
            expr_vec = X_sub.dot(weights_valid) 
        
        col_name = f"{geneset_id}_exp"
        adata.obs[col_name] = expr_vec





# %%
############################
# 读取 N1408 和 N1411 对应的AnnData对象，进行可视化
adata_N1408_N1411 = sc.read_h5ad("data/exp_h5ad/N1408/3f3dec10-a48a-4c3d-a96e-8926da82b67e.h5ad")
print(adata_N1408_N1411)
print(adata_N1408_N1411.X.max())

# %%
# 可视化细胞类型分布
sc.pl.umap(adata_N1408_N1411, color=['celltype.l3'], frameon=False, 
           size=10, title='Hao et al. (2021) Cell', 
           show = True)
sc.pl.umap(adata_N1408_N1411, color=['celltype.l3'], frameon=False, 
           size=10, title='Hao et al. (2021) Cell', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1408_N1411_raw_celltype.pdf", bbox_inches='tight')
plt.close()

# %%
# 可视化pDCs在UMAP上的分布
adata_N1408_N1411.obs['pDCs'] = np.where(
    adata_N1408_N1411.obs['celltype.l3'].isin(['pDC','ASDC_pDC']),
    'pDC',
    'Others'
)
adata_N1408_N1411.obs['pDCs'] = adata_N1408_N1411.obs['pDCs'].astype('category')
adata_N1408_N1411.obs['pDCs'] = adata_N1408_N1411.obs['pDCs'].cat.reorder_categories(['pDC','Others'])

# %%
sc.pl.umap(adata_N1408_N1411, color=['pDCs'], palette=cell_color_dict,  frameon=False,
           size=10, title='Hao et al. (2021) Cell', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1408_N1411_raw_pDCs.pdf", bbox_inches='tight')
sc.pl.umap(adata_N1408_N1411, color=['pDCs'], palette=cell_color_dict,  frameon=False, legend_loc='none',
           size=10, title='', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1408_N1411_raw_pDCs.png", dpi=300, bbox_inches='tight')
plt.close()

    
# %%
# 计算加权表达值
add_weighted_geneset_expression(adata_N1408_N1411, total_GeneSets)

# %%
# 按照三种配方案，可视化全部程序和模块
for geneset_id in total_GeneSets['GeneSets_ID'].unique():
    exp_col = f"{geneset_id}_exp"
    # 配色方案1
    sc.pl.umap(adata_N1408_N1411, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1408_N1411_expression_color_viridis_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1408_N1411, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1408_N1411_expression_color_viridis_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案2
    sc.pl.umap(adata_N1408_N1411, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1408_N1411_expression_color_Reds_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1408_N1411, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1408_N1411_expression_color_Reds_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案3
    sc.pl.umap(adata_N1408_N1411, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1408_N1411_expression_color_RdYlBu_r_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1408_N1411, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1408_N1411_expression_color_RdYlBu_r_{geneset_id}.png", dpi=300, bbox_inches='tight')

# %%
adata_N1408_N1411.write("data/exp_h5ad/adata_N1408_N1411_with_Module_expression.h5ad")
del(adata_N1408_N1411)
gc.collect()
############################



# %%
############################
# 读取 N0562 对应的AnnData对象，进行可视化
adata_N0562 = sc.read_h5ad("data/exp_h5ad/N0562/4118e166-34f5-4c1f-9eed-c64b90a3dace.h5ad")
print(adata_N0562)
print(adata_N0562.X.max())

# %%
# 可视化细胞类型分布
sc.pl.umap(adata_N0562, color=['author_cell_type'], frameon=False, 
           size=10, title='Perez et al. (2022) Science', 
           show = True)
sc.pl.umap(adata_N0562, color=['author_cell_type'], frameon=False, 
           size=10, title='Perez et al. (2022) Science', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N0562_raw_celltype.pdf", bbox_inches='tight')
plt.close()

# %%
# 可视化pDCs在UMAP上的分布
adata_N0562.obs['pDCs'] = np.where(
    adata_N0562.obs['author_cell_type'].isin(['pDC']),
    'pDC',
    'Others'
)
adata_N0562.obs['pDCs'] = adata_N0562.obs['pDCs'].astype('category')
adata_N0562.obs['pDCs'] = adata_N0562.obs['pDCs'].cat.reorder_categories(['pDC','Others'])

# %%
sc.pl.umap(adata_N0562, color=['pDCs'], palette=cell_color_dict,  frameon=False,
           size=10, title='Perez et al. (2022) Science', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N0562_raw_pDCs.pdf", bbox_inches='tight')
sc.pl.umap(adata_N0562, color=['pDCs'], palette=cell_color_dict,  frameon=False, legend_loc='none',
           size=10, title='', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N0562_raw_pDCs.png", dpi=300, bbox_inches='tight')
plt.close()

    
# %%
# 计算加权表达值
add_weighted_geneset_expression(adata_N0562, total_GeneSets)

# %%
# 按照三种配方案，可视化全部程序和模块
for geneset_id in total_GeneSets['GeneSets_ID'].unique():
    exp_col = f"{geneset_id}_exp"
    # 配色方案1
    sc.pl.umap(adata_N0562, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N0562_expression_color_viridis_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N0562, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N0562_expression_color_viridis_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案2
    sc.pl.umap(adata_N0562, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N0562_expression_color_Reds_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N0562, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N0562_expression_color_Reds_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案3
    sc.pl.umap(adata_N0562, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N0562_expression_color_RdYlBu_r_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N0562, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N0562_expression_color_RdYlBu_r_{geneset_id}.png", dpi=300, bbox_inches='tight')

# %%
adata_N0562.write("data/exp_h5ad/adata_N0562_with_Module_expression.h5ad")
del(adata_N0562)
# %%
gc.collect()
############################


# %%
############################
# 读取 N1060_N1071 对应的AnnData对象，进行可视化
adata_N1060_N1071 = sc.read_h5ad("data/exp_h5ad/N1060/2c2b8974-1fb9-4f6c-b1bf-152daa4659d0.h5ad")
print(adata_N1060_N1071)
print(adata_N1060_N1071.X.max())

# %%
# 可视化细胞类型分布
sc.pl.umap(adata_N1060_N1071, color=['cell_type'], frameon=False, 
           size=10, title='van der Wijst et al. (2021) Sci. Transl. Med.', 
           show = True)
sc.pl.umap(adata_N1060_N1071, color=['cell_type'], frameon=False, 
           size=10, title='van der Wijst et al. (2021) Sci. Transl. Med.', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1060_N1071_raw_celltype.pdf", bbox_inches='tight')
plt.close()

# %%
# 可视化pDCs在UMAP上的分布
adata_N1060_N1071.obs['pDCs'] = np.where(
    adata_N1060_N1071.obs['cell_type'].isin(['plasmacytoid dendritic cell']),
    'pDC',
    'Others'
)
adata_N1060_N1071.obs['pDCs'] = adata_N1060_N1071.obs['pDCs'].astype('category')
adata_N1060_N1071.obs['pDCs'] = adata_N1060_N1071.obs['pDCs'].cat.reorder_categories(['pDC','Others'])

# %%
sc.pl.umap(adata_N1060_N1071, color=['pDCs'], palette=cell_color_dict,  frameon=False,
           size=10, title='van der Wijst et al. (2021) Sci. Transl. Med.', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1060_N1071_raw_pDCs.pdf", bbox_inches='tight')
sc.pl.umap(adata_N1060_N1071, color=['pDCs'], palette=cell_color_dict,  frameon=False, legend_loc='none',
           size=10, title='', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1060_N1071_raw_pDCs.png", dpi=300, bbox_inches='tight')
plt.close()

    
# %%
# 计算加权表达值
add_weighted_geneset_expression(adata_N1060_N1071, total_GeneSets)

# %%
# 按照三种配方案，可视化全部程序和模块
for geneset_id in total_GeneSets['GeneSets_ID'].unique():
    exp_col = f"{geneset_id}_exp"
    # 配色方案1
    sc.pl.umap(adata_N1060_N1071, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1060_N1071_expression_color_viridis_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1060_N1071, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1060_N1071_expression_color_viridis_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案2
    sc.pl.umap(adata_N1060_N1071, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1060_N1071_expression_color_Reds_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1060_N1071, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1060_N1071_expression_color_Reds_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案3
    sc.pl.umap(adata_N1060_N1071, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1060_N1071_expression_color_RdYlBu_r_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1060_N1071, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1060_N1071_expression_color_RdYlBu_r_{geneset_id}.png", dpi=300, bbox_inches='tight')

# %%
adata_N1060_N1071.write("data/exp_h5ad/adata_N1060_N1071_with_Module_expression.h5ad")
del(adata_N1060_N1071)
gc.collect()
############################




# %%
# 读取 N1639 对应的AnnData对象，进行可视化
adata_N1639 = sc.read_h5ad("data/exp_h5ad/N1639/a3f5651f-cd1a-4d26-8165-74964b79b4f2.h5ad")
print(adata_N1639)
print(adata_N1639.X.max())

# %%
#由于表达矩阵未经log1p转换，先进行转换
sc.pp.normalize_total(adata_N1639, target_sum=1e4)
sc.pp.log1p(adata_N1639)

# %%
# 可视化细胞类型分布
sc.pl.umap(adata_N1639, color=['cell_type'], frameon=False, 
           size=10, title='Yazar et al. (2022) Science', 
           show = True)
sc.pl.umap(adata_N1639, color=['cell_type'], frameon=False, 
           size=10, title='Yazar et al. (2022) Science', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1639_raw_celltype.pdf", bbox_inches='tight')
plt.close()

# %%
# 可视化pDCs在UMAP上的分布
adata_N1639.obs['pDCs'] = np.where(
    adata_N1639.obs['cell_type'].isin(['plasmacytoid dendritic cell']),
    'pDC',
    'Others'
)
adata_N1639.obs['pDCs'] = adata_N1639.obs['pDCs'].astype('category')
adata_N1639.obs['pDCs'] = adata_N1639.obs['pDCs'].cat.reorder_categories(['pDC','Others'])

# %%
sc.pl.umap(adata_N1639, color=['pDCs'], palette=cell_color_dict,  frameon=False,
           size=10, title='Yazar et al. (2022) Science', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1639_raw_pDCs.pdf", bbox_inches='tight')
sc.pl.umap(adata_N1639, color=['pDCs'], palette=cell_color_dict,  frameon=False, legend_loc='none',
           size=10, title='', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1639_raw_pDCs.png", dpi=300, bbox_inches='tight')
plt.close()

    
# %%
# 计算加权表达值
add_weighted_geneset_expression(adata_N1639, total_GeneSets)

# %%
# 按照三种配方案，可视化全部程序和模块
for geneset_id in total_GeneSets['GeneSets_ID'].unique():
    exp_col = f"{geneset_id}_exp"
    # 配色方案1
    sc.pl.umap(adata_N1639, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1639_expression_color_viridis_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1639, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1639_expression_color_viridis_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案2
    sc.pl.umap(adata_N1639, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1639_expression_color_Reds_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1639, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1639_expression_color_Reds_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案3
    sc.pl.umap(adata_N1639, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1639_expression_color_RdYlBu_r_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1639, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1639_expression_color_RdYlBu_r_{geneset_id}.png", dpi=300, bbox_inches='tight')

# %%
adata_N1639.write("data/exp_h5ad/adata_N1639_with_Module_expression.h5ad")
del(adata_N1639)
# %%
gc.collect()
############################


# %%
# 读取 N1560 对应的AnnData对象，进行可视化
adata_N1560 = sc.read_h5ad("data/exp_h5ad/N1560/a4be8aed-8456-4be7-9cb4-06ce76bdc0b4.h5ad")
print(adata_N1560)
print(adata_N1560.X.max())

# %%
# 可视化细胞类型分布
sc.pl.umap(adata_N1560, color=['author_cell_type'], frameon=False, 
           size=10, title='Kock et al. (2025) Cell', 
           show = True)
sc.pl.umap(adata_N1560, color=['author_cell_type'], frameon=False, 
           size=10, title='Kock et al. (2025) Cell', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1560_raw_celltype.pdf", bbox_inches='tight')
plt.close()

# %%
# 可视化pDCs在UMAP上的分布
adata_N1560.obs['pDCs'] = np.where(
    adata_N1560.obs['author_cell_type'].isin(['pDC']),
    'pDC',
    'Others'
)
adata_N1560.obs['pDCs'] = adata_N1560.obs['pDCs'].astype('category')
adata_N1560.obs['pDCs'] = adata_N1560.obs['pDCs'].cat.reorder_categories(['pDC','Others'])

# %%
sc.pl.umap(adata_N1560, color=['pDCs'], palette=cell_color_dict,  frameon=False,
           size=10, title='Kock et al. (2025) Cell', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1560_raw_pDCs.pdf", bbox_inches='tight')
sc.pl.umap(adata_N1560, color=['pDCs'], palette=cell_color_dict,  frameon=False, legend_loc='none',
           size=10, title='', 
           show = False)
plt.savefig("figures/Fig_2/Fig2A_UMAP_N1560_raw_pDCs.png", dpi=300, bbox_inches='tight')
plt.close()

    
# %%
# 计算加权表达值
add_weighted_geneset_expression(adata_N1560, total_GeneSets)

# %%
# 按照三种配方案，可视化全部程序和模块
for geneset_id in total_GeneSets['GeneSets_ID'].unique():
    exp_col = f"{geneset_id}_exp"
    # 配色方案1
    sc.pl.umap(adata_N1560, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1560_expression_color_viridis_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1560, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='viridis', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1560_expression_color_viridis_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案2
    sc.pl.umap(adata_N1560, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1560_expression_color_Reds_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1560, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='Reds', 
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1560_expression_color_Reds_{geneset_id}.png", dpi=300, bbox_inches='tight')
    
    # 配色方案3
    sc.pl.umap(adata_N1560, color=[exp_col], frameon=False,
               size=10, title=f'{geneset_id} Expression', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1560_expression_color_RdYlBu_r_{geneset_id}.pdf", bbox_inches='tight')
    sc.pl.umap(adata_N1560, color=[exp_col], frameon=False, colorbar_loc=None,
               size=10, title='', cmap='RdYlBu_r',
               show = False)
    plt.savefig(f"figures/Fig_2/Fig2A_UMAP_N1560_expression_color_RdYlBu_r_{geneset_id}.png", dpi=300, bbox_inches='tight')

# %%
adata_N1560.write("data/exp_h5ad/adata_N1560_with_Module_expression.h5ad")
del(adata_N1560)
# %%
gc.collect()
############################
# %%
