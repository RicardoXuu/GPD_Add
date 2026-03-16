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

fig5_alt_layout <- function(panel_df) {
  plot_df <- fig5_alt_restore(panel_df)
  program_order <- fig5_program_order_table(plot_df) %>%
    mutate(
      x = seq_len(n()),
      band_label = fig5_celltype_band_label(as.character(cell_type))
    )

  trait_levels <- rev(unique(as.character(plot_df$trait_label_plot)))
  trait_tbl <- data.frame(
    trait_label_plot = trait_levels,
    y = seq_along(trait_levels),
    stringsAsFactors = FALSE
  )

  plot_df <- plot_df %>%
    left_join(program_order %>% select(display_program_id, cell_type, x), by = c("display_program_id", "cell_type")) %>%
    left_join(trait_tbl, by = "trait_label_plot") %>%
    mutate(
      tile_label = ifelse(significant, sprintf("%.1f", effect_ratio_capped), ""),
      tile_label_color = ifelse(log10_q_capped >= 6.2, "white", "#2F2A24")
    )

  band_df <- program_order %>%
    transmute(
      x = x,
      cell_type = as.character(cell_type),
      band_label = band_label
    ) %>%
    group_by(cell_type, band_label) %>%
    summarise(
      xmin = min(x) - 0.45,
      xmax = max(x) + 0.45,
      .groups = "drop"
    ) %>%
    mutate(fill = unname(fig5_celltype_band_fills(cell_type, alpha = 0.16)[cell_type]))

  separator_df <- band_df %>%
    arrange(xmin) %>%
    mutate(xintercept = xmax + 0.05)

  if (nrow(separator_df) > 1) {
    separator_df <- separator_df[seq_len(nrow(separator_df) - 1), , drop = FALSE]
  } else {
    separator_df <- separator_df[0, , drop = FALSE]
  }

  list(
    plot_df = plot_df,
    trait_tbl = trait_tbl,
    program_order = program_order,
    band_df = band_df,
    separator_df = separator_df
  )
}

fig5_alt_tile_plot <- function(panel_df) {
  payload <- fig5_alt_layout(panel_df)
  plot_df <- payload$plot_df
  trait_tbl <- payload$trait_tbl
  program_order <- payload$program_order
  band_df <- payload$band_df
  separator_df <- payload$separator_df
  top_y <- max(trait_tbl$y)

  ggplot() +
    geom_vline(
      data = separator_df,
      aes(xintercept = xintercept),
      color = "#E9E1D6",
      linewidth = 0.48
    ) +
    geom_rect(
      data = band_df,
      aes(xmin = xmin, xmax = xmax, ymin = top_y + 0.5, ymax = top_y + 0.82),
      fill = band_df$fill,
      color = NA,
      inherit.aes = FALSE
    ) +
    geom_text(
      data = band_df,
      aes(x = (xmin + xmax) / 2, y = top_y + 1.02, label = band_label),
      family = "Helvetica",
      fontface = "bold",
      size = 2.95,
      color = "#2F2A24",
      lineheight = 0.9
    ) +
    geom_tile(
      data = plot_df,
      aes(x = x, y = y, fill = log10_q_capped),
      color = "#F4EEE5",
      linewidth = 0.55,
      width = 0.94,
      height = 0.94
    ) +
    geom_text(
      data = plot_df %>% filter(significant),
      aes(x = x, y = y, label = tile_label),
      size = 2.55,
      color = plot_df %>% filter(significant) %>% pull(tile_label_color),
      family = "Helvetica",
      fontface = "bold"
    ) +
    fig5_bubble_fill_scale() +
    fig5_base_theme(base_size = 11.2) +
    scale_x_continuous(
      breaks = program_order$x,
      labels = program_order$display_program_id,
      expand = expansion(add = c(0.1, 0.1))
    ) +
    scale_y_continuous(
      breaks = trait_tbl$y,
      labels = trait_tbl$trait_label_plot,
      expand = expansion(add = c(0.2, 1.12))
    ) +
    coord_cartesian(
      xlim = c(0.55, max(program_order$x) + 0.45),
      ylim = c(0.7, top_y + 1.12),
      clip = "off"
    ) +
    theme(
      panel.grid = element_blank(),
      axis.text.x = element_text(size = 8.2, face = "bold"),
      axis.text.y = element_text(size = 9.8),
      axis.ticks = element_blank(),
      legend.position = "bottom",
      legend.title = element_text(size = 9.2),
      legend.text = element_text(size = 8.4),
      plot.margin = margin(10, 10, 12, 8)
    ) +
    guides(fill = guide_colorbar(barwidth = grid::unit(3.1, "cm"), barheight = grid::unit(0.34, "cm")))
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
    group_by(program_id_chr, cell_type, hubs) %>%
    summarise(
      max_log10_q = max(log10_q_capped, na.rm = TRUE),
      max_effect_ratio = max(effect_ratio_capped, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    arrange(cell_type, desc(max_log10_q), desc(max_effect_ratio), program_id_chr) %>%
    mutate(
      x = 1,
      y = seq(n(), 1),
      program_label = fig5_program_hub_tag(program_id_chr, hubs, multiline = TRUE, n = 3)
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
      linewidth = 1.0,
      lineend = "round"
    ) +
    geom_point(
      data = trait_tbl,
      aes(x = x, y = y),
      size = 3.9,
      shape = 21,
      fill = "#3B342E",
      color = "#3B342E"
    ) +
    geom_text(
      data = trait_tbl,
      aes(x = x - 0.04, y = y, label = label),
      hjust = 1,
      size = 3.15,
      family = "Helvetica",
      color = "#2F2A24"
    ) +
    geom_point(
      data = program_tbl,
      aes(x = x, y = y, fill = cell_type),
      size = 4.0,
      shape = 21,
      color = "#4D5A67",
      stroke = 0.22
    ) +
    geom_text(
      data = program_tbl,
      aes(x = x + 0.05, y = y, label = program_label),
      hjust = 0,
      size = 2.75,
      family = "Helvetica",
      color = "#2F2A24",
      lineheight = 0.93
    ) +
    scale_fill_manual(values = program_colors, guide = "none") +
    fig5_bubble_color_scale() +
    scale_alpha_continuous(range = c(0.35, 0.95), guide = "none") +
    coord_cartesian(xlim = c(-0.26, 1.42), clip = "off") +
    theme_void(base_family = "Helvetica") +
    theme(
      legend.position = "bottom",
      plot.background = element_rect(fill = "white", color = NA),
      panel.background = element_rect(fill = "white", color = NA),
      legend.background = element_rect(fill = "white", color = NA),
      legend.key = element_rect(fill = "white", color = NA),
      plot.margin = margin(8, 42, 8, 18)
    ) +
    guides(color = guide_colorbar(barwidth = grid::unit(3.1, "cm"), barheight = grid::unit(0.34, "cm")))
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

  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_bipartite.pdf")), bipartite_plot, width = 9.4, height = 5.1)
  ggsave(file.path(alt_dir, paste0(panel_map[[panel_name]]$stem, "_alt_bipartite.png")), bipartite_plot, width = 9.4, height = 5.1, dpi = 320)
}

writeLines(
  c(
    "# Fig 5 B-F alternative views",
    "",
    "- Alternative 1: tile matrix. Best when the goal is fast trait-program scan with ER values written inside cells.",
    "- Alternative 2: faceted forest plot. Best when effect size ranking matters more than matrix completeness.",
    "- Alternative 3: bipartite trait-program map with hub-gene tags on the program side. Best when shared programs and connectivity structure are the main message.",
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
