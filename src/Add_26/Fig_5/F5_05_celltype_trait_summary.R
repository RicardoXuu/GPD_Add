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

# Panel G 改为 publication-style ranked bar plus compact metric columns，避免棒棒糖语法。
plot_tbl <- summary_tbl %>%
  filter(cell_type != "Other / unannotated", significant_traits > 0) %>%
  arrange(desc(significant_traits), desc(programs), desc(trait_categories), cell_type)

plot_tbl$cell_type <- factor(plot_tbl$cell_type, levels = rev(plot_tbl$cell_type))

celltype_palette <- fig5_celltype_colors(as.character(plot_tbl$cell_type))
max_traits <- max(plot_tbl$significant_traits)
col_programs_x <- max_traits * 1.12
col_categories_x <- max_traits * 1.24
col_systems_x <- max_traits * 1.34

summary_plot <- ggplot(plot_tbl, aes(x = significant_traits, y = cell_type, fill = cell_type)) +
  geom_col(width = 0.68, color = NA) +
  geom_text(
    aes(label = comma(significant_traits)),
    hjust = -0.08,
    size = 3.4,
    color = "#2F2A24",
    family = "Helvetica"
  ) +
  geom_text(
    aes(x = col_programs_x, label = programs),
    size = 3.3,
    color = "#2F2A24",
    family = "Helvetica"
  ) +
  geom_text(
    aes(x = col_categories_x, label = trait_categories),
    size = 3.3,
    color = "#2F2A24",
    family = "Helvetica"
  ) +
  geom_text(
    aes(x = col_systems_x, label = systems),
    size = 3.3,
    color = "#2F2A24",
    family = "Helvetica"
  ) +
  annotate("text", x = col_programs_x, y = length(levels(plot_tbl$cell_type)) + 0.72, label = "Programs", fontface = "bold", size = 3.4, family = "Helvetica") +
  annotate("text", x = col_categories_x, y = length(levels(plot_tbl$cell_type)) + 0.72, label = "Categories", fontface = "bold", size = 3.4, family = "Helvetica") +
  annotate("text", x = col_systems_x, y = length(levels(plot_tbl$cell_type)) + 0.72, label = "Systems", fontface = "bold", size = 3.4, family = "Helvetica") +
  annotate("segment", x = 0, xend = max_traits * 1.02, y = length(levels(plot_tbl$cell_type)) + 0.45, yend = length(levels(plot_tbl$cell_type)) + 0.45, color = "#D8CFC4", linewidth = 0.4) +
  scale_fill_manual(values = celltype_palette, guide = "none") +
  scale_x_continuous(
    expand = expansion(mult = c(0, 0.02)),
    breaks = pretty(c(0, max_traits), n = 5),
    labels = comma
  ) +
  coord_cartesian(xlim = c(0, max_traits * 1.43), clip = "off") +
  fig5_base_theme(base_size = 11.8) +
  theme(
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(color = "#E8E0D5", linewidth = 0.32),
    axis.text.y = element_text(face = "bold"),
    axis.ticks = element_blank(),
    plot.margin = margin(14, 24, 10, 8)
  )

ggsave(fig5_figure_file("Fig5G_celltype_summary.pdf"), summary_plot, width = 8.8, height = 5.5)
ggsave(fig5_figure_file("Fig5G_celltype_summary.png"), summary_plot, width = 8.8, height = 5.5, dpi = 320)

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
