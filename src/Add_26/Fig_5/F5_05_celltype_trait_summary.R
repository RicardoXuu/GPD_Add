# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_05_celltype_trait_summary.R`
# - 依赖包：ggplot2, dplyr, scales
# - 输入：`data/Add_26/Fig_5/fig5_panel_G_summary.tsv`
# - 输出：
#   - `figures/Add_26/Fig_5/Fig5G_celltype_summary.*`
#   - `reports/Add_26/Fig_5/Fig5G_plot_note.md`

source("src/Add_26/Fig_5/F5_utils.R")

fig5_init_dirs()

summary_tbl <- fig5_read_tsv(fig5_data_file("fig5_panel_G_summary.tsv"))

# Panel G 简化为单一排序 summary，不再把多个辅助指标挤进主图。
plot_tbl <- summary_tbl %>%
  filter(cell_type != "Other / unannotated", significant_traits > 0) %>%
  arrange(desc(significant_traits), desc(programs), desc(trait_categories), cell_type) %>%
  mutate(cell_type = factor(cell_type, levels = rev(cell_type)))

max_traits <- max(plot_tbl$significant_traits)
celltype_palette <- fig5_celltype_colors(as.character(plot_tbl$cell_type))

summary_plot <- ggplot(plot_tbl, aes(x = significant_traits, y = cell_type)) +
  geom_col(aes(fill = cell_type), width = 0.68, color = NA) +
  geom_text(
    aes(
      x = significant_traits + max_traits * 0.015,
      label = paste0(comma(significant_traits), "  traits")
    ),
    hjust = 0,
    size = 3.8,
    family = "Helvetica",
    color = "#2F2A24"
  ) +
  scale_fill_manual(values = celltype_palette, guide = "none") +
  scale_x_continuous(
    expand = expansion(mult = c(0, 0.02)),
    breaks = pretty(c(0, max_traits), n = 6),
    labels = comma
  ) +
  coord_cartesian(xlim = c(0, max_traits * 1.42), clip = "off") +
  fig5_base_theme(base_size = 12) +
  theme(
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(color = "#E4DDD2", linewidth = 0.42),
    axis.text.y = element_text(face = "bold"),
    axis.ticks = element_blank(),
    plot.margin = margin(10, 34, 10, 8)
  )

ggsave(fig5_figure_file("Fig5G_celltype_summary.pdf"), summary_plot, width = 9.8, height = 5.6)
ggsave(fig5_figure_file("Fig5G_celltype_summary.png"), summary_plot, width = 9.8, height = 5.6, dpi = 320)

writeLines(
  c(
    "# Fig 5G Plot Note",
    "",
    "- This panel excludes `Other / unannotated` from the plotted view.",
    "- The full summary table remains in `data/Add_26/Fig_5/fig5_panel_G_summary.tsv` and `results/Add_26/Fig_5/fig5_celltype_summary.tsv`."
  ),
  fig5_report_file("Fig5G_plot_note.md")
)

message("Fig 5G written to figures/Add_26/Fig_5/.")
