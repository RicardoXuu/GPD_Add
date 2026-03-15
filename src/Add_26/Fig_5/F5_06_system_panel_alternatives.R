# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_06_system_panel_alternatives.R`
# - 依赖包：ggplot2, dplyr, scales
# - 输入：
#   - `data/Add_26/Fig_5/fig5_panel_B_bubble.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_C_bubble.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_E_bubble.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_F_bubble.tsv`
# - 输出：
#   - `figures/Add_26/Fig_5/alternatives/Fig5*_alt_*.pdf`
#   - `reports/Add_26/Fig_5/Fig5_BF_alternative_views.md`

source("src/Add_26/Fig_5/F5_utils.R")

fig5_init_dirs()

alt_dir <- file.path(fig5_paths$figure_dir, "alternatives")
dir.create(alt_dir, recursive = TRUE, showWarnings = FALSE)

panel_map <- list(
  B = list(file = fig5_data_file("fig5_panel_B_bubble.tsv"), stem = "Fig5B"),
  C = list(file = fig5_data_file("fig5_panel_C_bubble.tsv"), stem = "Fig5C"),
  E = list(file = fig5_data_file("fig5_panel_E_bubble.tsv"), stem = "Fig5E"),
  F = list(file = fig5_data_file("fig5_panel_F_bubble.tsv"), stem = "Fig5F")
)

fig5_alt_restore <- function(panel_df) {
  cell_levels <- fig5_celltype_order(unique(panel_df$cell_type))

  panel_df %>%
    mutate(
      trait_label_plot = factor(trait_label_plot, levels = unique(trait_label_plot)),
      program_id_plot = factor(display_program_id, levels = unique(display_program_id)),
      cell_type = factor(cell_type, levels = cell_levels)
    )
}

fig5_alt_tile_plot <- function(panel_df) {
  plot_df <- fig5_alt_restore(panel_df)

  ggplot(plot_df, aes(x = program_id_plot, y = trait_label_plot, fill = log10_q_capped)) +
    geom_tile(color = "#F4EEE5", linewidth = 0.6, width = 0.95, height = 0.95) +
    geom_text(
      aes(label = ifelse(significant, sprintf("%.1f", effect_ratio_capped), "")),
      size = 2.7,
      color = "#2F2A24",
      family = "Helvetica"
    ) +
    facet_grid(. ~ cell_type, scales = "free_x", space = "free_x", switch = "x") +
    fig5_bubble_fill_scale() +
    fig5_base_theme(base_size = 11.2) +
    theme(
      strip.placement = "outside",
      axis.text.x = element_text(size = 8.2, face = "bold"),
      axis.text.y = element_text(size = 9.8),
      axis.ticks = element_blank(),
      legend.position = "bottom"
    ) +
    guides(fill = guide_colorbar(barwidth = grid::unit(4.2, "cm")))
}

fig5_alt_forest_plot <- function(panel_df) {
  plot_df <- fig5_alt_restore(panel_df) %>%
    filter(significant) %>%
    arrange(trait_label_plot, desc(effect_ratio_capped), program_id_plot) %>%
    group_by(trait_label_plot) %>%
    mutate(program_id_plot = factor(as.character(program_id_plot), levels = rev(unique(as.character(program_id_plot))))) %>%
    ungroup()

  ggplot(plot_df, aes(x = effect_ratio_capped, y = program_id_plot)) +
    geom_segment(
      aes(x = 0, xend = effect_ratio_capped, yend = program_id_plot),
      color = "#D8CFC4",
      linewidth = 0.7
    ) +
    geom_point(
      aes(fill = log10_q_capped),
      shape = 21,
      size = 3.7,
      color = "#3B322B",
      stroke = 0.24
    ) +
    facet_grid(trait_label_plot ~ cell_type, scales = "free_y", space = "free_y", switch = "y") +
    fig5_bubble_fill_scale() +
    scale_x_continuous(expand = expansion(mult = c(0, 0.08)), breaks = c(0, 2, 4, 6, 8, 10)) +
    fig5_base_theme(base_size = 10.8) +
    theme(
      strip.placement = "outside",
      axis.text.y = element_text(size = 8.5, face = "bold"),
      axis.text.x = element_text(size = 8.6),
      axis.ticks.y = element_blank(),
      legend.position = "bottom"
    ) +
    guides(fill = guide_colorbar(barwidth = grid::unit(4.2, "cm")))
}

fig5_alt_bipartite_plot <- function(panel_df) {
  plot_df <- fig5_alt_restore(panel_df) %>%
    filter(significant) %>%
    mutate(
      trait_id = as.character(trait_label_plot),
      program_id_chr = as.character(program_id_plot)
    )

  trait_tbl <- data.frame(
    label = unique(plot_df$trait_id),
    x = 0,
    y = seq(length(unique(plot_df$trait_id)), 1)
  )

  program_tbl <- plot_df %>%
    distinct(program_id_chr, cell_type) %>%
    arrange(cell_type, program_id_chr) %>%
    mutate(
      x = 1,
      y = seq(n(), 1)
    )

  edge_tbl <- plot_df %>%
    left_join(trait_tbl, by = c("trait_id" = "label")) %>%
    rename(x_trait = x, y_trait = y) %>%
    left_join(program_tbl, by = c("program_id_chr", "cell_type")) %>%
    rename(x_program = x, y_program = y)

  program_colors <- fig5_celltype_colors(program_tbl$cell_type)

  ggplot() +
    geom_segment(
      data = edge_tbl,
      aes(
        x = x_trait,
        y = y_trait,
        xend = x_program,
        yend = y_program,
        color = log10_q_capped,
        alpha = pmin(effect_ratio_capped / 10, 1)
      ),
      linewidth = 0.9
    ) +
    geom_point(
      data = trait_tbl,
      aes(x = x, y = y),
      size = 4.3,
      shape = 21,
      fill = "#2F2A24",
      color = "#2F2A24"
    ) +
    geom_text(
      data = trait_tbl,
      aes(x = x - 0.04, y = y, label = label),
      hjust = 1,
      size = 3.2,
      family = "Helvetica",
      color = "#2F2A24"
    ) +
    geom_point(
      data = program_tbl,
      aes(x = x, y = y, fill = cell_type),
      size = 4.2,
      shape = 21,
      color = "#2F2A24",
      stroke = 0.22
    ) +
    geom_text(
      data = program_tbl,
      aes(x = x + 0.04, y = y, label = program_id_chr),
      hjust = 0,
      size = 3.0,
      family = "Helvetica",
      color = "#2F2A24"
    ) +
    scale_fill_manual(values = program_colors, guide = "none") +
    scale_color_gradientn(colors = c("#E6D3BE", "#B5714E", "#6B3328"), name = expression(-log[10]("FDR"))) +
    scale_alpha_continuous(range = c(0.35, 0.95), guide = "none") +
    coord_cartesian(xlim = c(-0.22, 1.22), clip = "off") +
    theme_void(base_family = "Helvetica") +
    theme(
      legend.position = "bottom",
      plot.margin = margin(8, 16, 8, 16)
    ) +
    guides(color = guide_colorbar(barwidth = grid::unit(4.2, "cm")))
}

for (panel_name in names(panel_map)) {
  panel_df <- fig5_read_tsv(panel_map[[panel_name]]$file)

  tile_plot <- fig5_alt_tile_plot(panel_df)
  forest_plot <- fig5_alt_forest_plot(panel_df)
  bipartite_plot <- fig5_alt_bipartite_plot(panel_df)

  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_tile.pdf")), tile_plot, width = 9.2, height = 4.8)
  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_tile.png")), tile_plot, width = 9.2, height = 4.8, dpi = 320)

  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_forest.pdf")), forest_plot, width = 9.8, height = 5.4)
  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_forest.png")), forest_plot, width = 9.8, height = 5.4, dpi = 320)

  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_bipartite.pdf")), bipartite_plot, width = 8.6, height = 4.8)
  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_bipartite.png")), bipartite_plot, width = 8.6, height = 4.8, dpi = 320)
}

writeLines(
  c(
    "# Fig 5 B-F alternative views",
    "",
    "- Alternative 1: tile matrix. Best when the goal is fast trait-program scan with ER values written inside cells.",
    "- Alternative 2: faceted forest plot. Best when effect size ranking matters more than matrix completeness.",
    "- Alternative 3: bipartite trait-program map. Best when shared programs and connectivity structure are the main message.",
    "- Alternative 4: trait -> cell type -> program alluvial view. Not rendered here because the current curated tables are still small and the program annotation table is pending.",
    "",
    "Current recommendation:",
    "- B and F can stay as matrix-style dot plots or switch to tile matrix if label density rises.",
    "- C is especially suitable for the bipartite map because cross-trait shared programs are part of the message.",
    "- E is better as a ranked forest plot than as a bubble matrix because it contains a single trait."
  ),
  fig5_report_file("Fig5_BF_alternative_views.md")
)

message("Fig 5 B-F alternative views written to figures/Add_26/Fig_5/alternatives/.")
