# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_03_system_bubble_panels.R`
# - 依赖包：ggplot2, dplyr, scales
# - 输入：
#   - `data/Add_26/Fig_5/fig5_panel_B_bubble.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_C_bubble.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_E_bubble.tsv`
#   - `data/Add_26/Fig_5/fig5_panel_F_bubble.tsv`
# - 输出：
#   - `figures/Add_26/Fig_5/Fig5B_blood_bubble.*`
#   - `figures/Add_26/Fig_5/Fig5C_brain_bubble.*`
#   - `figures/Add_26/Fig_5/Fig5E_digestive_bubble.*`
#   - `figures/Add_26/Fig_5/Fig5F_kidney_bubble.*`

source("src/Add_26/Fig_5/F5_utils.R")

fig5_init_dirs()

panel_b <- fig5_read_tsv(fig5_data_file("fig5_panel_B_bubble.tsv"))
panel_c <- fig5_read_tsv(fig5_data_file("fig5_panel_C_bubble.tsv"))
panel_e <- fig5_read_tsv(fig5_data_file("fig5_panel_E_bubble.tsv"))
panel_f <- fig5_read_tsv(fig5_data_file("fig5_panel_F_bubble.tsv"))

fig5_prepare_matrix_panel <- function(panel_df) {
  program_order <- fig5_program_order_table(panel_df) %>%
    mutate(
      x = seq_len(n()),
      band_label = fig5_celltype_band_label(as.character(cell_type))
    )

  trait_levels <- rev(unique(panel_df$trait_label_plot))
  trait_tbl <- data.frame(
    trait_label_plot = trait_levels,
    y = seq_along(trait_levels),
    stringsAsFactors = FALSE
  )

  plot_df <- panel_df %>%
    filter(significant) %>%
    left_join(program_order %>% select(display_program_id, cell_type, x), by = c("display_program_id", "cell_type")) %>%
    left_join(trait_tbl, by = "trait_label_plot")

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
    )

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
    program_order = program_order,
    trait_tbl = trait_tbl,
    band_df = band_df,
    separator_df = separator_df
  )
}

fig5_matrix_panel_plot <- function(panel_df) {
  payload <- fig5_prepare_matrix_panel(panel_df)
  plot_df <- payload$plot_df
  program_order <- payload$program_order
  trait_tbl <- payload$trait_tbl
  band_df <- payload$band_df
  separator_df <- payload$separator_df
  top_y <- max(trait_tbl$y)

  ggplot() +
    geom_segment(
      data = trait_tbl,
      aes(x = 0.55, xend = max(program_order$x) + 0.45, y = y, yend = y),
      color = "#E4DDD2",
      linewidth = 0.55
    ) +
    geom_vline(
      data = separator_df,
      aes(xintercept = xintercept),
      color = "#EAE3D8",
      linewidth = 0.5
    ) +
    geom_segment(
      data = band_df,
      aes(x = xmin, xend = xmax, y = top_y + 0.68, yend = top_y + 0.68),
      color = "#D9D0C4",
      linewidth = 0.75,
      lineend = "butt",
      alpha = 1
    ) +
    geom_text(
      data = band_df,
      aes(x = (xmin + xmax) / 2, y = top_y + 0.92, label = band_label),
      family = "Helvetica",
      fontface = "bold",
      size = 3.0,
      color = "#2F2A24",
      lineheight = 0.9
    ) +
    geom_point(
      data = plot_df,
      aes(x = x, y = y, size = effect_ratio_capped, fill = log10_q_capped),
      shape = 21,
      color = "#4B5563",
      stroke = 0.32
    ) +
    fig5_bubble_size_scale() +
    fig5_bubble_fill_scale() +
    scale_x_continuous(
      breaks = program_order$x,
      labels = program_order$display_program_id,
      expand = expansion(add = c(0.2, 0.2))
    ) +
    scale_y_continuous(
      breaks = trait_tbl$y,
      labels = trait_tbl$trait_label_plot,
      expand = expansion(add = c(0.25, 0.95))
    ) +
    coord_cartesian(
      xlim = c(0.55, max(program_order$x) + 0.45),
      ylim = c(0.7, top_y + 1.02),
      clip = "off"
    ) +
    fig5_base_theme(base_size = 11.8) +
    theme(
      panel.grid = element_blank(),
      axis.text.x = element_text(size = 8.5, face = "plain", margin = margin(t = 7)),
      axis.text.y = element_text(size = 10.6),
      axis.ticks = element_blank(),
      legend.position = "bottom",
      legend.box = "horizontal",
      legend.title = element_text(size = 9.8),
      legend.text = element_text(size = 8.8),
      legend.spacing.x = grid::unit(0.15, "cm"),
      plot.margin = margin(10, 12, 16, 8)
    ) +
    guides(
      size = guide_legend(
        order = 1,
        override.aes = list(shape = 21, fill = "#6F97BA", color = "#4B5563"),
        title.position = "left",
        label.position = "right"
      ),
      fill = guide_colorbar(order = 2, barwidth = grid::unit(3.4, "cm"), barheight = grid::unit(0.35, "cm"), title.position = "left")
    )
}

fig5_ranked_single_trait_plot <- function(panel_df) {
  plot_df <- panel_df %>%
    filter(significant) %>%
    group_by(display_program_id, cell_type) %>%
    summarise(
      log10_q_capped = max(log10_q_capped, na.rm = TRUE),
      effect_ratio_capped = max(effect_ratio_capped, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(cell_type = factor(cell_type, levels = fig5_celltype_order(cell_type))) %>%
    arrange(cell_type, desc(log10_q_capped), desc(effect_ratio_capped), display_program_id) %>%
    mutate(
      y = rev(seq_len(n()))
    )

  group_df <- plot_df %>%
    group_by(cell_type) %>%
    summarise(
      ymin = min(y) - 0.45,
      ymax = max(y) + 0.45,
      ylab = max(y) + 0.62,
      .groups = "drop"
    )

  ggplot(plot_df, aes(x = log10_q_capped, y = y)) +
    geom_segment(
      aes(x = 0, xend = log10_q_capped, yend = y),
      color = "#D8CFC4",
      linewidth = 0.9
    ) +
    geom_segment(
      data = group_df,
      aes(x = 0, xend = max(plot_df$log10_q_capped) + 0.15, y = ymax, yend = ymax),
      inherit.aes = FALSE,
      color = "#D9D0C4",
      linewidth = 0.65
    ) +
    geom_text(
      data = group_df,
      aes(x = 0.02, y = ylab, label = fig5_celltype_band_label(as.character(cell_type))),
      inherit.aes = FALSE,
      hjust = 0,
      family = "Helvetica",
      fontface = "bold",
      size = 3.0,
      lineheight = 0.9,
      color = "#2F2A24"
    ) +
    geom_point(
      aes(size = effect_ratio_capped, fill = log10_q_capped),
      shape = 21,
      color = "#4B5563",
      stroke = 0.35
    ) +
    fig5_bubble_size_scale() +
    fig5_bubble_fill_scale() +
    scale_x_continuous(
      breaks = c(0, 2, 4, 6, 8, 10),
      expand = expansion(mult = c(0, 0.04))
    ) +
    scale_y_continuous(
      breaks = plot_df$y,
      labels = plot_df$display_program_id,
      expand = expansion(add = c(0.35, 1.15))
    ) +
    coord_cartesian(xlim = c(0, max(plot_df$log10_q_capped) + 0.35), clip = "off") +
    fig5_base_theme(base_size = 11.8) +
    theme(
      panel.grid.major.y = element_blank(),
      axis.text.x = element_text(size = 9.6),
      axis.text.y = element_text(size = 10.6, face = "bold"),
      axis.ticks = element_blank(),
      legend.position = "bottom",
      legend.box = "horizontal",
      legend.title = element_text(size = 9.8),
      legend.text = element_text(size = 8.8),
      legend.spacing.x = grid::unit(0.15, "cm"),
      plot.margin = margin(12, 18, 10, 26)
    ) +
    guides(
      size = guide_legend(
        order = 1,
        override.aes = list(shape = 21, fill = "#6F97BA", color = "#4B5563"),
        title.position = "left",
        label.position = "right"
      ),
      fill = guide_colorbar(order = 2, barwidth = grid::unit(3.4, "cm"), barheight = grid::unit(0.35, "cm"), title.position = "left")
    )
}

fig5_save_panel_plot <- function(plot_obj, stem, width, height) {
  ggsave(fig5_figure_file(paste0(stem, ".pdf")), plot_obj, width = width, height = height)
  ggsave(fig5_figure_file(paste0(stem, ".png")), plot_obj, width = width, height = height, dpi = 320)
}

# Panel B: blood
fig5_save_panel_plot(fig5_matrix_panel_plot(panel_b), "Fig5B_blood_bubble", width = 9.8, height = 4.2)

# Panel C: brain disease
fig5_save_panel_plot(fig5_matrix_panel_plot(panel_c), "Fig5C_brain_bubble", width = 8.8, height = 4.2)

# Panel E: digestive
fig5_save_panel_plot(fig5_ranked_single_trait_plot(panel_e), "Fig5E_digestive_bubble", width = 6.2, height = 4.0)

# Panel F: kidney
fig5_save_panel_plot(fig5_matrix_panel_plot(panel_f), "Fig5F_kidney_bubble", width = 8.8, height = 4.2)

message("Fig 5B, 5C, 5E and 5F written as independent panel files.")
