# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_03_system_bubble_panels.R`
# - 依赖包：ggplot2, dplyr, scales, viridis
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

fig5_restore_bubble_factors <- function(panel_df) {
  cell_levels <- fig5_celltype_order(unique(panel_df$cell_type))

  panel_df %>%
    mutate(
      trait_label_plot = factor(trait_label_plot, levels = unique(trait_label_plot)),
      program_id_plot = factor(display_program_id, levels = unique(display_program_id)),
      cell_type = factor(cell_type, levels = cell_levels)
    )
}

fig5_make_bubble_plot <- function(panel_df) {
  plot_df <- fig5_restore_bubble_factors(panel_df)

  ggplot(plot_df, aes(x = program_id_plot, y = trait_label_plot)) +
    geom_tile(
      fill = "#FCF9F5",
      color = "#E7DED1",
      linewidth = 0.35,
      width = 0.92,
      height = 0.92
    ) +
    geom_point(
      data = plot_df %>% filter(significant),
      aes(size = effect_ratio_capped, fill = log10_q_capped),
      shape = 21,
      color = "#3B322B",
      stroke = 0.22
    ) +
    facet_grid(. ~ cell_type, scales = "free_x", space = "free_x", switch = "x") +
    fig5_bubble_size_scale() +
    fig5_bubble_fill_scale() +
    scale_x_discrete(drop = FALSE) +
    fig5_base_theme(base_size = 11.6) +
    theme(
      strip.placement = "outside",
      panel.spacing.x = grid::unit(0.28, "lines"),
      axis.text.x = element_text(size = 8.6, face = "bold"),
      axis.text.y = element_text(size = 10.2),
      axis.ticks.x = element_blank(),
      axis.ticks.y = element_blank(),
      legend.position = "bottom",
      legend.box = "horizontal"
    ) +
    guides(
      size = guide_legend(
        order = 1,
        override.aes = list(shape = 21, fill = "#A7724B", color = "#3B322B")
      ),
      fill = guide_colorbar(order = 2, barwidth = grid::unit(4.3, "cm"))
    )
}

fig5_make_single_trait_plot <- function(panel_df) {
  plot_df <- fig5_restore_bubble_factors(panel_df) %>%
    filter(significant) %>%
    group_by(program_id_plot, cell_type) %>%
    summarise(
      log10_q_capped = max(log10_q_capped, na.rm = TRUE),
      effect_ratio_capped = max(effect_ratio_capped, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    arrange(cell_type, desc(log10_q_capped), desc(effect_ratio_capped), program_id_plot) %>%
    mutate(program_id_plot = factor(program_id_plot, levels = rev(unique(program_id_plot))))

  ggplot(plot_df, aes(x = effect_ratio_capped, y = program_id_plot)) +
    geom_segment(
      aes(x = 0, xend = effect_ratio_capped, yend = program_id_plot),
      color = "#D8CFC4",
      linewidth = 0.9
    ) +
    geom_point(
      aes(size = log10_q_capped, fill = log10_q_capped),
      shape = 21,
      color = "#3B322B",
      stroke = 0.24
    ) +
    facet_grid(cell_type ~ ., scales = "free_y", space = "free_y", switch = "y") +
    scale_size_continuous(range = c(3.2, 8.8), breaks = c(2, 5, 10), name = expression(-log[10]("FDR"))) +
    fig5_bubble_fill_scale() +
    scale_x_continuous(expand = expansion(mult = c(0, 0.08)), breaks = c(0, 2, 4, 6, 8, 10)) +
    fig5_base_theme(base_size = 11.6) +
    theme(
      strip.placement = "outside",
      axis.text.x = element_text(angle = 0, hjust = 0.5),
      axis.text.y = element_text(size = 9.2, face = "bold"),
      axis.ticks.y = element_blank(),
      legend.position = "bottom",
      legend.box = "horizontal"
    ) +
    guides(
      size = guide_legend(
        order = 1,
        override.aes = list(shape = 21, fill = "#A7724B", color = "#3B322B")
      ),
      fill = guide_colorbar(order = 2, barwidth = grid::unit(4.3, "cm"))
    )
}

fig5_save_panel_plot <- function(plot_obj, stem, width, height) {
  ggsave(fig5_figure_file(paste0(stem, ".pdf")), plot_obj, width = width, height = height)
  ggsave(fig5_figure_file(paste0(stem, ".png")), plot_obj, width = width, height = height, dpi = 320)
}

# Panel B: blood bubble
fig5_save_panel_plot(fig5_make_bubble_plot(panel_b), "Fig5B_blood_bubble", width = 10.2, height = 4.5)

# Panel C: brain disease bubble
fig5_save_panel_plot(fig5_make_bubble_plot(panel_c), "Fig5C_brain_bubble", width = 9.6, height = 4.3)

# Panel E: digestive panel 可能只有单 trait，此时切换为更稳定的 lollipop 形式。
if (dplyr::n_distinct(panel_e$trait[panel_e$significant]) <= 1) {
  fig5_save_panel_plot(fig5_make_single_trait_plot(panel_e), "Fig5E_digestive_bubble", width = 6.6, height = 4.1)
} else {
  fig5_save_panel_plot(fig5_make_bubble_plot(panel_e), "Fig5E_digestive_bubble", width = 8.0, height = 4.3)
}

# Panel F: kidney bubble
fig5_save_panel_plot(fig5_make_bubble_plot(panel_f), "Fig5F_kidney_bubble", width = 9.4, height = 4.5)

message("Fig 5B, 5C, 5E and 5F written as independent panel files.")
