# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R`
# - 依赖包：pheatmap, dplyr, viridis
# - 输入：
#   - `data/Add_26/Fig_5/fig5_panel_D_heatmap_matrix.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_D_row_meta.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_D_col_meta.tsv`
# - 输出：
#   - `figures/Add_26/Fig_5/Fig5D_brain_trait_heatmap.*`
#   - `results/Add_26/Fig_5/fig5_panel_D_heatmap_matrix_ordered.tsv`

source("src/Add_26/Fig_5/F5_utils.R")

fig5_init_dirs()

heatmap_tbl <- fig5_read_tsv(fig5_data_file("fig5_panel_D_heatmap_matrix.tsv"))
row_meta <- fig5_read_tsv(fig5_data_file("fig5_panel_D_row_meta.tsv"))
col_meta <- fig5_read_tsv(fig5_data_file("fig5_panel_D_col_meta.tsv"))

heatmap_matrix <- as.matrix(heatmap_tbl[, -1, drop = FALSE])
rownames(heatmap_matrix) <- heatmap_tbl$trait

row_cluster <- hclust(dist(heatmap_matrix))
col_cluster <- hclust(dist(t(heatmap_matrix)))

row_order <- rownames(heatmap_matrix)[row_cluster$order]
col_order <- colnames(heatmap_matrix)[col_cluster$order]
ordered_matrix <- heatmap_matrix[row_order, col_order, drop = FALSE]

annotation_row <- row_meta %>%
  filter(trait %in% row_order) %>%
  slice(match(row_order, trait)) %>%
  data.frame(row.names = row_order, stringsAsFactors = FALSE)
annotation_row <- annotation_row[, "trait_category", drop = FALSE]
colnames(annotation_row) <- "TraitCategory"

annotation_col <- col_meta %>%
  filter(program_label %in% col_order) %>%
  slice(match(col_order, program_label)) %>%
  data.frame(row.names = col_order, stringsAsFactors = FALSE)
annotation_col <- annotation_col[, "cell_type", drop = FALSE]
colnames(annotation_col) <- "CellType"

annotation_colors <- list(
  TraitCategory = c(
    "Psychiatric / behavioral" = "#C44E52",
    "Neurologic / neurodegenerative" = "#4C72B0",
    "Brain / other" = "#55A868"
  ),
  CellType = fig5_celltype_colors(annotation_col$CellType)
)

ordered_matrix_tbl <- data.frame(trait = row_order, ordered_matrix, check.names = FALSE)
fig5_write_tsv(ordered_matrix_tbl, fig5_result_file("fig5_panel_D_heatmap_matrix_ordered.tsv"))

# Panel D 去除标题，只保留矩阵与注释条本身。
pdf(fig5_figure_file("Fig5D_brain_trait_heatmap.pdf"), width = 13.5, height = 8.4)
pheatmap(
  ordered_matrix,
  color = viridis(100, option = "C"),
  breaks = seq(0, 10, length.out = 101),
  cluster_rows = FALSE,
  cluster_cols = FALSE,
  border_color = NA,
  angle_col = 45,
  fontsize_row = 8.8,
  fontsize_col = 8,
  cellwidth = 11,
  cellheight = 14,
  annotation_row = annotation_row,
  annotation_col = annotation_col,
  annotation_colors = annotation_colors,
  silent = FALSE
)
invisible(dev.off())

png(fig5_figure_file("Fig5D_brain_trait_heatmap.png"), width = 13.5, height = 8.4, units = "in", res = 320)
pheatmap(
  ordered_matrix,
  color = viridis(100, option = "C"),
  breaks = seq(0, 10, length.out = 101),
  cluster_rows = FALSE,
  cluster_cols = FALSE,
  border_color = NA,
  angle_col = 45,
  fontsize_row = 8.8,
  fontsize_col = 8,
  cellwidth = 11,
  cellheight = 14,
  annotation_row = annotation_row,
  annotation_col = annotation_col,
  annotation_colors = annotation_colors,
  silent = FALSE
)
invisible(dev.off())

message("Fig 5D written to figures/Add_26/Fig_5/.")
