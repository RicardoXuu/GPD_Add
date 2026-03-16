# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_04_brain_trait_heatmap.R`
# - 依赖包：pheatmap, dplyr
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

ordered_matrix_tbl <- data.frame(trait = row_order, ordered_matrix, check.names = FALSE)
fig5_write_tsv(ordered_matrix_tbl, fig5_result_file("fig5_panel_D_heatmap_matrix_ordered.tsv"))

row_tbl <- data.frame(
  trait = row_order,
  y = rev(seq_along(row_order)),
  stringsAsFactors = FALSE
)

col_tbl <- col_meta %>%
  filter(display_program_id %in% col_order) %>%
  mutate(
    display_program_id = factor(display_program_id, levels = col_order),
    x = seq_along(col_order)
  )

heatmap_long <- ordered_matrix_tbl %>%
  tidyr::pivot_longer(-trait, names_to = "display_program_id", values_to = "log10_q_capped") %>%
  left_join(row_tbl, by = "trait") %>%
  left_join(col_tbl %>% select(display_program_id, x), by = "display_program_id")

strip_df <- col_tbl %>%
  mutate(
    xmin = x - 0.5,
    xmax = x + 0.5,
    ymin = max(row_tbl$y) + 0.72,
    ymax = max(row_tbl$y) + 1.02,
    strip_fill = unname(fig5_celltype_colors(cell_type)[cell_type])
  )

group_df <- col_tbl %>%
  group_by(cell_type) %>%
  summarise(
    xmin = min(x) - 0.5,
    xmax = max(x) + 0.5,
    .groups = "drop"
  ) %>%
  mutate(
    x = (xmin + xmax) / 2,
    label = fig5_celltype_band_label(cell_type)
  )

heatmap_plot <- ggplot(heatmap_long, aes(x = x, y = y, fill = log10_q_capped)) +
  geom_tile(width = 0.94, height = 0.94, color = "#F3EDE2", linewidth = 0.35) +
  geom_rect(
    data = strip_df,
    aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax),
    inherit.aes = FALSE,
    fill = strip_df$strip_fill,
    color = NA
  ) +
  geom_text(
    data = group_df,
    aes(x = x, y = max(row_tbl$y) + 1.36, label = label),
    inherit.aes = FALSE,
    family = "Helvetica",
    fontface = "bold",
    size = 3.0,
    lineheight = 0.9,
    color = "#2F2A24"
  ) +
  scale_fill_gradientn(
    colors = c("#F8FBFF", "#D2E3F1", "#7FAFD1", "#225C8D"),
    limits = c(0, 10),
    breaks = c(0, 2, 4, 6, 8, 10),
    name = expression(-log[10]("FDR"))
  ) +
  scale_x_continuous(
    breaks = col_tbl$x,
    labels = col_order,
    expand = expansion(add = c(0, 0))
  ) +
  scale_y_continuous(
    breaks = row_tbl$y,
    labels = row_tbl$trait,
    expand = expansion(add = c(0.2, 1.5))
  ) +
  coord_cartesian(clip = "off") +
  fig5_base_theme(base_size = 10.8) +
  theme(
    panel.grid = element_blank(),
    axis.text.x = element_text(size = 8.1, face = "plain", margin = margin(t = 7)),
    axis.text.y = element_text(size = 8.2),
    axis.ticks = element_blank(),
    legend.position = "right",
    legend.title = element_text(size = 9.8),
    legend.text = element_text(size = 8.6),
    plot.margin = margin(16, 18, 12, 8)
  ) +
  guides(fill = guide_colorbar(barheight = grid::unit(3.2, "cm"), barwidth = grid::unit(0.45, "cm"), title.position = "top"))

ggsave(fig5_figure_file("Fig5D_brain_trait_heatmap.pdf"), heatmap_plot, width = 6.9, height = 4.6)
ggsave(fig5_figure_file("Fig5D_brain_trait_heatmap.png"), heatmap_plot, width = 6.9, height = 4.6, dpi = 320)

message("Fig 5D written to figures/Add_26/Fig_5/.")
