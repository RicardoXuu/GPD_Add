# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_02_workflow_diagram.R`
# - 依赖包：ggplot2, dplyr
# - 输入：
#   - `data/gwas_analysis/ModuleEnrichmentAnalysis.R`
#   - `data/gwas_analysis/data/Human.MP.annotation.txt`
#   - `data/gwas_analysis/programs.census.*.txt`
#   - `data/gwas_analysis/bk.genes.protein.txt`
#   - `data/gwas_analysis/gwas_analysis.Rhistory`
# - 输出：
#   - `data/Add_26/Fig_5/fig5_panel_A_workflow_boxes.tsv`
#   - `reports/Add_26/Fig_5/Fig5A_workflow_provenance.md`
#   - `figures/Add_26/Fig_5/Fig5A_gwas_workflow.pdf`
#   - `figures/Add_26/Fig_5/Fig5A_gwas_workflow.png`

source("src/Add_26/Fig_5/F5_utils.R")

fig5_init_dirs()

# Panel A 的数据层保留真实 provenance，但正式图只保留关键分析步骤。
workflow_boxes <- data.frame(
  box_id = c("upstream", "mp_annotation", "program_sets", "background", "enrichment", "exports", "add26"),
  xmin = c(0.3, 2.45, 4.6, 4.6, 7.0, 9.55, 9.55),
  xmax = c(2.0, 4.15, 6.3, 6.3, 9.25, 11.55, 11.55),
  ymin = c(1.75, 1.75, 2.55, 0.95, 1.75, 2.55, 0.95),
  ymax = c(3.45, 3.45, 3.95, 2.35, 3.45, 3.95, 2.35),
  fill = c("#EEF4F7", "#F4EFE6", "#EDF4EA", "#F7EEE4", "#EFEAF6", "#E8F1F6", "#F6EFDF"),
  box_title = c(
    "Upstream GWAS variant-to-gene",
    "Trait gene sets in repo",
    "Program gene sets per system",
    "Background gene universe",
    "mp_enrichment_analysis() in ModuleEnrichmentAnalysis.R",
    "Legacy exports per system",
    "Add_26 trace and panels"
  ),
  box_text = c(
    "Trait-associated genes prepared before this repo",
    "data/Human.MP.annotation.txt; trait-to-gene table",
    "programs.census.*.txt; cluster_file input",
    "bk.genes.protein.txt; readLines() universe",
    "phyper upper tail, then p.adjust by mp_id across programs",
    "gaws.*.csv via gwas_analysis.Rhistory",
    "fig5_enrichment_long.tsv and panel B/C/E/F inputs"
  ),
  source_ref = c(
    "External upstream step",
    "data/gwas_analysis/data/Human.MP.annotation.txt",
    "data/gwas_analysis/programs.census.<system>.txt",
    "data/gwas_analysis/bk.genes.protein.txt",
    "data/gwas_analysis/ModuleEnrichmentAnalysis.R",
    "data/gwas_analysis/gaws.<system>.csv",
    "src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R"
  ),
  stringsAsFactors = FALSE
)

workflow_arrows <- data.frame(
  x = c(2.0, 4.15, 6.3, 6.3, 9.25, 9.25),
  xend = c(2.45, 7.0, 7.0, 7.0, 9.55, 9.55),
  y = c(2.6, 2.6, 3.25, 1.65, 3.25, 1.65),
  yend = c(2.6, 2.6, 2.9, 2.2, 3.25, 1.65)
)

fig5_write_tsv(workflow_boxes, fig5_data_file("fig5_panel_A_workflow_boxes.tsv"))

workflow_boxes_plot <- workflow_boxes %>%
  mutate(
    box_title_plot = c(
      "GWAS variants\nto genes",
      "Trait gene\nsets",
      "Program gene\nsets",
      "Background gene\nuniverse",
      "Enrichment\nstatistics",
      "BH-FDR",
      "Program-trait\nsignals"
    ),
    box_text_plot = c(
      "Curated trait\ngene sets",
      "Disease-linked\ngene members",
      "System-specific\nprogram members",
      "Protein-coding\ngene background",
      "Overlap, OR,\nER and q value",
      "Adjusted per trait\nacross programs",
      "Panel-ready tables\nand summaries"
    )
  )

provenance_lines <- c(
  "# Fig 5A workflow provenance",
  "",
  "- Panel A boxes are tied to repository files, not generic placeholder steps.",
  "- Statistical core: `data/gwas_analysis/ModuleEnrichmentAnalysis.R::mp_enrichment_analysis()`.",
  "- Background universe: `data/gwas_analysis/bk.genes.protein.txt`.",
  "- Trait gene annotations: `data/gwas_analysis/data/Human.MP.annotation.txt`.",
  "- Program gene sets: `data/gwas_analysis/programs.census.<system>.txt`.",
  "- Legacy exports: `data/gwas_analysis/gaws.<system>.csv`, written in `data/gwas_analysis/gwas_analysis.Rhistory`.",
  "- Final q-value scope in the legacy function is per trait (`mp_id`) across programs after concatenation, not one global BH across every row.",
  "- Add_26 only reads those legacy exports and writes new derived tables under `data/Add_26/` and `results/Add_26/`."
)

writeLines(provenance_lines, fig5_report_file("Fig5A_workflow_provenance.md"))

workflow_plot <- ggplot() +
  geom_rect(
    data = workflow_boxes_plot,
    aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, fill = fill),
    color = "#B9B0A3",
    linewidth = 0.55
  ) +
  scale_fill_identity() +
  geom_segment(
    data = workflow_arrows,
    aes(x = x, xend = xend, y = y, yend = yend),
    color = "#6B645D",
    linewidth = 0.68,
    arrow = grid::arrow(length = grid::unit(0.17, "cm"), type = "closed")
  ) +
  geom_text(
    data = workflow_boxes_plot,
    aes(x = (xmin + xmax) / 2, y = ymax - 0.33, label = box_title_plot),
    fontface = "bold",
    lineheight = 0.95,
    size = 3.65,
    color = "#2F2A24"
  ) +
  geom_text(
    data = workflow_boxes_plot,
    aes(x = (xmin + xmax) / 2, y = ymin + 0.45, label = box_text_plot),
    lineheight = 0.98,
    size = 3.0,
    color = "#4A443D"
  ) +
  coord_cartesian(xlim = c(0, 11.9), ylim = c(0.55, 4.2), clip = "off") +
  theme_void() +
  theme(
    plot.background = element_rect(fill = "white", color = NA),
    panel.background = element_rect(fill = "white", color = NA)
  )

ggsave(fig5_figure_file("Fig5A_gwas_workflow.pdf"), workflow_plot, width = 12.0, height = 4.7)
ggsave(fig5_figure_file("Fig5A_gwas_workflow.png"), workflow_plot, width = 12.0, height = 4.7, dpi = 320)

message("Fig 5A written to figures/Add_26/Fig_5/.")
