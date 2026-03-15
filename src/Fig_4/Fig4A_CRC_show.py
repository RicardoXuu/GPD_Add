
# %%
# 可视化结直肠癌CRC数据集的分析结果
# 在高版本的scanpy中运行此脚本 (SpacGPA_C (Python 3.11.8))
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

import SpacGPA as sg

# %%
adata_CRC = sc.read_h5ad("data/Colorectal_Cancer/CRC.P2.h5ad")

# %%
ggm = sg.load_ggm("data/Colorectal_Cancer/CRC.P2.ggm.h5")

# %%
# crc_modules为 从 M1到M65 的模块列表,手动构建
crc_modules = ['M'+str(i) for i in range(1,66)]

# %%
sg.calculate_module_expression(adata_CRC,ggm)
sg.calculate_gmm_annotations(adata_CRC)
sg.smooth_annotations(adata_CRC)

# %%
#adata_CRC.write("data/Colorectal_Cancer/CRC.P2.with_anno.h5ad")

# %%
adata_CRC

# %%
ax = sc.pl.spatial(
    adata_CRC,
    color=None,
    frameon=False,
    size=1.5,
    alpha=0.0,         
    bw=False,          
    alpha_img=1.0,    
    show=False
)
plt.axis("off")
plt.savefig("figures/Fig_4/Fig4A_CRC_spatial_base.png", dpi=300, bbox_inches='tight', pad_inches=0)




# %%
for module in crc_modules[0:65]:
    module_name_new = "N" + module[1:]
    print(f"Processing {module} as {module_name_new}...")
    sc.pl.spatial(adata_CRC, color=f'{module}_exp', frameon=False, cmap='Reds',colorbar_loc=None,
                   size=1.5, title='', bw=True,alpha_img=0.3,
                   show = False)
    plt.savefig(f"figures/Fig_4/FigS1_CRC_{module_name_new}_exp.png", dpi=300, bbox_inches='tight', pad_inches=0)
    sc.pl.spatial(adata_CRC, color=f'{module}_exp', frameon=False, cmap='Reds',
                   size=1.5, title='', bw=True,alpha_img=0.3,
                   show = False)
    plt.savefig(f"figures/Fig_4/FigS1_CRC_{module_name_new}_exp.pdf", bbox_inches='tight', pad_inches=0)

# %%
for module in ['M28','M39','M15','M24','M3','M42']:
    module_name_new = "N" + module[1:]
    print(f"Processing {module} as {module_name_new}...")
    sc.pl.spatial(adata_CRC, color=f'{module}_anno', frameon=False, cmap='Reds',legend_loc=None,
                   size=1.5, title='', bw=True,alpha_img=0.3,
                   show = False)
    plt.savefig(f"figures/Fig_4/FigS1_CRC_{module_name_new}_anno.png", dpi=300, bbox_inches='tight', pad_inches=0)
    sc.pl.spatial(adata_CRC, color=f'{module}_anno', frameon=False, cmap='Reds',
                   size=1.5, title='', bw=True,alpha_img=0.3,
                   show = False)
    plt.savefig(f"figures/Fig_4/FigS1_CRC_{module_name_new}_anno.pdf", bbox_inches='tight', pad_inches=0)

# %%
for module in ['M28','M39','M15','M24','M3','M42']:
    module_name_new = "N" + module[1:]
    print(f"Processing {module} as {module_name_new}...")
    sc.pl.spatial(adata_CRC, color=f'{module}_anno_smooth', frameon=False, cmap='Reds',legend_loc=None,
                   size=1.5, title='', bw=True,alpha_img=0.3,
                   show = False)
    plt.savefig(f"figures/Fig_4/FigS1_CRC_{module_name_new}_anno_smooth.png", dpi=300, bbox_inches='tight', pad_inches=0)
    sc.pl.spatial(adata_CRC, color=f'{module}_anno_smooth', frameon=False, cmap='Reds',
                   size=1.5, title='', bw=True,alpha_img=0.3,
                   show = False)
    plt.savefig(f"figures/Fig_4/FigS1_CRC_{module_name_new}_anno_smooth.pdf", bbox_inches='tight', pad_inches=0)




# %%
sc.pl.spatial(adata_CRC, color=['leiden_2'], frameon=False, legend_loc='none',
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4C_CRC_leiden2.png", dpi=300, bbox_inches='tight', pad_inches=0)
sc.pl.spatial(adata_CRC, color=['leiden_2'], frameon=False, 
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4C_CRC_leiden2.pdf", bbox_inches='tight', pad_inches=0)


# %%
leiden_2_colors = adata_CRC.uns['leiden_2_colors']
leiden_2_colors = {str(i): color for i, color in enumerate(leiden_2_colors)}

# %%
leiden_2_colors


# %%
# 手动添加注释信息
# 列注释待定

# 行注释如下
module_id_mapping = {
    "M1":  "EC - N1",
    "M2":  "Cell cycle - G2M - N2",
    "M3":  "BEST4+ epithelial - N3",
    "M4":  "Myofibroblast - N4",
    "M5":  "M2 macrophage - N5",
    "M6":  "Smooth muscle cell - N6",
    "M7":  "CD8 Trm - N7",
    "M8":  "Pericytes - N8",
    "M9":  "Plasma - N9",
    "M10": "Tumor (WNT signaling) - N10",
    "M11": "Type I interferon - N11",
    "M12": "S2-fibroblast - N12",
    "M13": "Intestinal stem cell - N13",
    "M14": "Glycolysis - N14",
    "M15": "Goblet - N15",
    "M16": "TREM2 macrophage - N16",
    "M17": "Myofibroblast - N17",
    "M18": "Adventitial fibroblast - N18",
    "M19": "Neuronal - N19",
    "M20": "Macrophage - N20",
    "M21": "Enteric neuron - N21",
    "M22": "Tumor (LCN2, SPINK1) - N22",
    "M23": "Lymphatic EC - N23",
    "M24": "Colonocyte - N24",
    "M25": "Epithelial - N25",
    "M26": "Epithelial - N26",
    "M27": "IEG / stress response - N27",
    "M28": "Neutrophil - N28",
    "M29": "EC arterial - N29",
    "M30": "Cytotoxic (NK cell / CD8-EM) - N30",
    "M31": "RNA processing - N31",
    "M32": "Tumor (CEACAM5/6, EPCAM) - N32",
    "M33": "Inflammatory response - N33",
    "M34": "Tumor (CDX2, GUCY2C) - N34",
    "M35": "Tumor (SP5, AXIN2) - N35",
    "M36": "Enteroendocrine - N36",
    "M37": "Tumor (MSLN, KLK6) - N37",
    "M38": "Translation - N38",
    "M39": "Mast - N39",
    "M40": "Tumor (LAMC2, PRSS3) - N40",
    "M41": "Tumor (TM4SF1, GPRC5a) - N41",
    "M42": "mRegDC - N42",
    "M43": "Tumor (SOX4, HOXA9) - N43",
    "M44": "tRNA aminoacylation - N44",
    "M45": "Tumor (AMACR, MACC1) - N45",
    "M46": "Stromal 4 (MMP1+) - N46",
    "M47": "B cell - N47",
    "M48": "Glycolysis - N48",
    "M49": "Cholesterol biosynthesis - N49",
    "M50": "PNS neuron - N50",
    "M51": "Cytoskeleton - N51",
    "M52": "NIK/NF\u03BAB signaling - N52",
    "M53": "TBD - N53",
    "M54": "Stromal 1 (CCL11+) - N54",
    "M55": "TBD - N55",
    "M56": "Tumor (NQO1, CHCHD2) - N56",
    "M57": "cDC1 - N57",
    "M58": "Tumor (FOXQ1) - N58",
    "M59": "Tuft - N59",
    "M60": "Fibroblast (MARCOL, HAND1) - N60",
    "M61": "Nuclear speckle - N61",
    "M62": "TBD - N62",
    "M63": "Mitochondrion - N63",
    "M64": "Pericyte - N64",
    "M65": "mRegDC - N65"
}


for old_id, new_id in module_id_mapping.items():
    adata_CRC.obs['{}_exp_trim'.format(new_id)] = adata_CRC.obs['{}_exp'.format(old_id)].copy()
adata_CRC.uns['module_stats']['module_id'] = adata_CRC.uns['module_stats']['module_id'].map(module_id_mapping)


# %%
# 调整画图函数，实现对聚类分组上色
import seaborn as sns
from scipy.cluster.hierarchy import linkage, dendrogram, leaves_list
from scipy.spatial.distance import squareform
from matplotlib.lines import Line2D
from typing import List

# module_dot_plot
def module_dot_plot(
    adata,
    ggm_key: str = 'ggm',
    modules_used: List[str] = None,
    modules_excluded: List[str] = None,
    groupby: str = None,
    show_dendrogram: bool = True,
    dendrogram_height: float = 0.15,
    dendrogram_space: float = 0.1,
    scale: bool = False,
    corr_method: str = 'pearson',
    linkage_method: str = 'average',
    fig_height: float = 8,
    fig_width: float = 10,
    dot_max_size: float = 200,
    cmap: str = 'Reds',
    axis_fontsize: int = 12,
    axis_labelsize: int = 15,
    legend_fontsize: int = 12,
    legend_labelsize: int = 15,
    group_colors = None,  
    save_plot_as: str = None,
    return_df: bool = False
):
    # Check if groupby is provided
    if groupby is None:
        raise ValueError("groupby must be specified")
    if groupby not in adata.obs:
        raise ValueError(f"{groupby} not found in adata.obs")
    keys = adata.uns.get('ggm_keys', {})
    if ggm_key not in keys:
        raise ValueError(f"{ggm_key} not found in adata.uns['ggm_keys']")
    
    # 1) Cluster cell groups
    X = adata.X.toarray() if hasattr(adata.X, 'toarray') else adata.X
    expr = pd.DataFrame(X, index=adata.obs_names, columns=adata.var_names)
    grp_means = expr.groupby(adata.obs[groupby]).mean()
    grp_corr = grp_means.T.corr(method=corr_method)
    Zg = linkage(squareform(1 - grp_corr.values), method=linkage_method)
    ordered_groups = list(grp_corr.index[leaves_list(Zg)])

    # 2) Cluster modules
    stats_key = keys[ggm_key]['module_stats']
    expr_key = keys[ggm_key]['module_expression']
    stats_df = adata.uns[stats_key]
    mod_expr = pd.DataFrame(
        adata.obsm[expr_key], index=adata.obs_names,
        columns=stats_df['module_id']
    )
    modules = list(mod_expr.columns) if modules_used is None else [m for m in modules_used if m in mod_expr]
    if modules_excluded:
        modules = [m for m in modules if m not in modules_excluded]
    if len(modules) < 2:
        raise ValueError('At least two modules are required')
    mod_expr = mod_expr[modules]
    mod_corr = mod_expr.corr(method=corr_method)
    Zm = linkage(squareform(1 - mod_corr.values), method=linkage_method)
    ordered_modules = [modules[i] for i in leaves_list(Zm)]

    # 3) Compute mean expression and percent expressing
    trim_cols = [f"{m}_exp_trim" for m in ordered_modules]
    df_trim = adata.obs[[groupby] + trim_cols]
    grp = df_trim.groupby(groupby)
    mean_expr = grp[trim_cols].mean().loc[ordered_groups, trim_cols]
    pct_expr = (
        grp[trim_cols]
        .apply(lambda x: (x > 0).sum() / len(x) * 100)
        .loc[ordered_groups, trim_cols]
    )
    if scale:
        mn, mx = mean_expr.min(), mean_expr.max()
        rng = (mx - mn).replace(0, 1)
        mean_expr = (mean_expr - mn) / rng

    plot_df = pd.DataFrame({
        'group': np.repeat(ordered_groups, len(ordered_modules)),
        'module': ordered_modules * len(ordered_groups),
        'mean_expr': mean_expr.values.flatten(),
        'pct_expr': pct_expr.values.flatten(),
    })
    g2i = {g: i for i, g in enumerate(ordered_groups)}
    m2i = {m: i for i, m in enumerate(ordered_modules)}
    xs = plot_df['module'].map(m2i)
    ys = plot_df['group'].map(g2i)

    # 4) Create figure and axes
    fig = plt.figure(figsize=(fig_width, fig_height))
    if show_dendrogram:
        gs = fig.add_gridspec(
            2, 2,
            width_ratios=(dendrogram_height, 1 - dendrogram_height),
            height_ratios=(dendrogram_height, 1 - dendrogram_height),
            hspace=0, wspace=dendrogram_space
        )
        ax_row = fig.add_subplot(gs[1, 0])
        ax_col = fig.add_subplot(gs[0, 1])
        ax_sc = fig.add_subplot(gs[1, 1])
        dendrogram(Zg, ax=ax_row, labels=ordered_groups[::-1], orientation='left', no_labels=True,
                   link_color_func=lambda *args, **kwargs: 'black')
        ax_row.axis('off')
        dendrogram(Zm, ax=ax_col, labels=ordered_modules, orientation='top', no_labels=True,
                   link_color_func=lambda *args, **kwargs: 'black')
        ax_col.axis('off')
    else:
        ax_sc = fig.add_subplot(1, 1, 1)

    # 5) Plot bubbles
    sc = ax_sc.scatter(
        xs, ys,
        s=plot_df['pct_expr'] / 100 * dot_max_size,
        c=plot_df['mean_expr'], cmap=cmap, edgecolors='none'
    )
    ax_sc.set_xlim(-0.5, len(ordered_modules) - 0.5)
    ax_sc.set_ylim(-0.5, len(ordered_groups) - 0.5)
    ax_sc.set_xticks(range(len(ordered_modules)))
    ax_sc.set_xticklabels(ordered_modules, rotation=45, 
                          ha='right', va='top', rotation_mode='anchor', 
                          fontsize=axis_fontsize,
                          fontdict={'weight': 'bold'})
    ax_sc.set_yticks(range(len(ordered_groups)))
    ax_sc.set_yticklabels(ordered_groups, fontsize=axis_fontsize, fontdict={'weight': 'bold'})
    if group_colors is not None:
        for tick in ax_sc.get_xticklabels():
            g = tick.get_text()
            if g in group_colors:
                tick.set_color(group_colors[g])
    ax_sc.tick_params(axis='both', pad=1) 
    ax_sc.set_xlabel('Module', fontsize=axis_labelsize)
    if not show_dendrogram:
        ax_sc.set_ylabel(groupby, fontsize=axis_labelsize)

    ax_sc.set_ylabel(groupby, fontsize=axis_labelsize)  
    for side in ["left", "right", "top", "bottom"]:
        ax_sc.spines[side].set_linewidth(1.8)
    ax_sc.tick_params(axis='both',       
                    which='both',     
                    width=1.8,           
                    length=6)          

    pos = ax_sc.get_position()          
    pad = 0.02                         
    cb_x = pos.x1 + pad
    lg_x = pos.x1 + pad

    # 6) Add colorbar
    cax = fig.add_axes([cb_x, 0.4, 0.02, 0.2])
    cbar = fig.colorbar(sc, cax=cax, orientation='vertical')
    cbar.ax.set_title('Average Expression', fontsize=legend_labelsize, pad=10, loc='left')
    cbar.ax.tick_params(labelsize=legend_fontsize)

    # 7) Add size legend
    lax = fig.add_axes([lg_x, 0.0, 0.1, 0.30])
    lax.axis('off')
    sizes = [25, 50, 75, 100]
    handles = [
        Line2D([0], [0], linestyle='', marker='o', color='black',
               markersize=np.sqrt(s / 100 * dot_max_size))
        for s in sizes
    ]
    labels = [f"{s}%" for s in sizes]
    lax.legend(handles, labels, loc='upper left', frameon=False,
               handletextpad=0.5, labelspacing=0.8, borderaxespad=0)
    lax.text(0, 1.0, 'Percent Expressed', transform=lax.transAxes,
             va='bottom', ha='left', fontsize=legend_labelsize)
    
    # 8) Save figure if requested
    if save_plot_as:
        fmt = save_plot_as.split('.')[-1]
        if fmt not in ['pdf', 'png']:
            raise ValueError("Supported formats are 'pdf' and 'png'.")
        save_kwargs = {'bbox_inches': 'tight'}
        if fmt == 'png':
            save_kwargs['dpi'] = 300
        fig.savefig(save_plot_as, format=fmt, **save_kwargs)

    if return_df:
        return plot_df
    return



# %%
row_anno_colors = {
    "EC - N1":                                   "#000000",
    "Cell cycle - G2M - N2":                     "#000000",
    "BEST4+ epithelial - N3":                    "#00008B",
    "Myofibroblast - N4":                        "#000000",
    "M2 macrophage - N5":                        "#000000",
    "Smooth muscle cell - N6":                   "#000000",
    "CD8 Trm - N7":                              "#000000",
    "Pericytes - N8":                            "#000000",
    "Plasma - N9":                               "#000000",
    "Tumor (WNT signaling) - N10":               "#8B0000",
    "Type I interferon - N11":                   "#000000",
    "S2-fibroblast - N12":                       "#000000",
    "Intestinal stem cell - N13":                "#000000",
    "Glycolysis - N14":                          "#000000",
    "Goblet - N15":                              "#000000",
    "TREM2 macrophage - N16":                    "#000000",
    "Myofibroblast - N17":                       "#00008B",
    "Adventitial fibroblast - N18":              "#000000",
    "Neuronal - N19":                            "#000000",
    "Macrophage - N20":                          "#00008B",
    "Enteric neuron - N21":                      "#000000",
    "Tumor (LCN2, SPINK1) - N22":                "#8B0000",
    "Lymphatic EC - N23":                        "#000000",
    "Colonocyte - N24":                          "#00008B",
    "Epithelial - N25":                          "#00008B",
    "Epithelial - N26":                          "#000000",
    "IEG / stress response - N27":               "#000000",
    "Neutrophil - N28":                          "#000000",
    "EC arterial - N29":                         "#000000",
    "Cytotoxic (NK cell / CD8-EM) - N30":        "#000000",
    "RNA processing - N31":                      "#000000",
    "Tumor (CEACAM5/6, EPCAM) - N32":            "#8B0000",
    "Inflammatory response - N33":               "#000000",
    "Tumor (CDX2, GUCY2C) - N34":                "#8B0000",
    "Tumor (SP5, AXIN2) - N35":                  "#8B0000",
    "Enteroendocrine - N36":                     "#000000",
    "Tumor (MSLN, KLK6) - N37":                  "#8B0000",
    "Translation - N38":                         "#000000",
    "Mast - N39":                                "#000000",
    "Tumor (LAMC2, PRSS3) - N40":                "#8B0000",
    "Tumor (TM4SF1, GPRC5a) - N41":              "#8B0000",
    "mRegDC - N42":                              "#000000",
    "Tumor (SOX4, HOXA9) - N43":                 "#8B0000",
    "tRNA aminoacylation - N44":                 "#000000",
    "Tumor (AMACR, MACC1) - N45":                "#8B0000",
    "Stromal 4 (MMP1+) - N46":                   "#006400",
    "B cell - N47":                              "#000000",
    "Glycolysis - N48":                          "#006400",
    "Cholesterol biosynthesis - N49":            "#000000",
    "PNS neuron - N50":                          "#000000",
    "Cytoskeleton - N51":                        "#006400",
    "NIK/NF\u03BAB signaling - N52":             "#006400",
    "TBD - N53":                                 "#013220",
    "Stromal 1 (CCL11+) - N54":                  "#00008B",
    "TBD - N55":                                 "#013220",
    "Tumor (NQO1, CHCHD2) - N56":                "#8B0000",
    "cDC1 - N57":                                "#000000",
    "Tumor (FOXQ1) - N58":                       "#8B0000",
    "Tuft - N59":                                "#000000",
    "Fibroblast (MARCOL, HAND1) - N60":          "#006400",
    "Nuclear speckle - N61":                     "#006400",
    "TBD - N62":                                 "#013220",
    "Mitochondrion - N63":                       "#000000",
    "Pericyte - N64":                            "#000000",
    "mRegDC - N65":                              "#006400"
}

# %%
module_dot_plot(
    adata_CRC,
    ggm_key='ggm',
    groupby= 'leiden_2', 
    scale = True,
    corr_method='pearson',
    linkage_method='average',
    show_dendrogram = True,
    dendrogram_height = 0.1,
    dendrogram_space= 0.03,
    fig_height = 12,
    fig_width = 25,
    dot_max_size=200,
    cmap='Reds',
    axis_labelsize=12,
    axis_fontsize=10,
    group_colors=row_anno_colors,  
    return_df=False,
    save_plot_as="figures/Fig_4/Fig4D_CRC_module_dot_plot_add_color.pdf"
)


# %%
sg.module_dot_plot(
    adata_CRC,
    ggm_key='ggm',
    groupby= 'leiden_2', 
    scale = True,
    corr_method='pearson',
    linkage_method='average',
    show_dendrogram = True,
    dendrogram_height = 0.1,
    dendrogram_space= 0.03,
    fig_height = 12,
    fig_width = 25,
    dot_max_size=200,
    cmap='Reds',
    axis_labelsize=12,
    axis_fontsize=10,
    return_df=False,
    save_plot_as="figures/Fig_4/Fig4D_CRC_module_dot_plot_raw.pdf"
)



# %%
# Fig4E  (#4, #3, #8, #7, #1, #28, #2, #18, #12, #36)
tumor_clusters = ['4','3','8','7','1','28','2','18','12','36']
adata_CRC.obs['leiden_2_tumor'] = adata_CRC.obs['leiden_2'].astype(str).copy()
adata_CRC.obs.loc[~adata_CRC.obs['leiden_2_tumor'].isin(tumor_clusters), 'leiden_2_tumor'] = None
sc.pl.spatial(adata_CRC, color=['leiden_2_tumor'], frameon=False, legend_loc='none', palette=leiden_2_colors,
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4E_CRC_leiden2_tumor.png", dpi=300, bbox_inches='tight', pad_inches=0)
sc.pl.spatial(adata_CRC, color=['leiden_2_tumor'], frameon=False,  palette=leiden_2_colors,
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4E_CRC_leiden2_tumor.pdf", bbox_inches='tight', pad_inches=0)


# %%
# Fig4F (#22, #0, #31, #19)
tme_clusters = ['22','0','31','19']
adata_CRC.obs['leiden_2_tme'] = adata_CRC.obs['leiden_2'].astype(str).copy()
adata_CRC.obs.loc[~adata_CRC.obs['leiden_2_tme'].isin(tme_clusters), 'leiden_2_tme'] = None
sc.pl.spatial(adata_CRC, color=['leiden_2_tme'], frameon=False, legend_loc='none', palette=leiden_2_colors,
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4F_CRC_leiden2_tme.png", dpi=300, bbox_inches='tight', pad_inches=0)
sc.pl.spatial(adata_CRC, color=['leiden_2_tme'], frameon=False, palette=leiden_2_colors,
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4F_CRC_leiden2_tme.pdf", bbox_inches='tight', pad_inches=0)

# %%
# Fig4G 
boundary_clusters = ['13','5','9']
adata_CRC.obs['leiden_2_boundary'] = adata_CRC.obs['leiden_2'].astype(str).copy()
adata_CRC.obs.loc[~adata_CRC.obs['leiden_2_boundary'].isin(boundary_clusters), 'leiden_2_boundary'] = None
sc.pl.spatial(adata_CRC, color=['leiden_2_boundary'], frameon=False, legend_loc='none', palette=leiden_2_colors,
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4G_CRC_leiden2_boundary.png", dpi=300, bbox_inches='tight', pad_inches=0)
sc.pl.spatial(adata_CRC, color=['leiden_2_boundary'], frameon=False, palette=leiden_2_colors,
               size=1.5, title='', bw=True,alpha_img=0.3,
               show = False)
plt.savefig("figures/Fig_4/Fig4G_CRC_leiden2_boundary.pdf", bbox_inches='tight', pad_inches=0)  
# %%
