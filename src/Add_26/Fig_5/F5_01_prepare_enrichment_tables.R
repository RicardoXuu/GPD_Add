# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`Rscript src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R`
# - 依赖包：dplyr, readxl, stringr, tidyr, ggplot2, scales, viridis, pheatmap
# - 输入：
#   - `data/gwas_analysis/gaws.*.csv`
#   - `data/census_human/Pannetwork.programs.summary.txt`
#   - `data/Human.GPD.xlsx`
# - 输出：
#   - `data/Add_26/Fig_5/fig5_*.tsv`
#   - `results/Add_26/Fig_5/fig5_stats_trace.tsv`
#   - `results/Add_26/Fig_5/fig5_celltype_summary.tsv`
#   - `reports/Add_26/Fig_5/Fig5_data_manifest.md`

source("src/Add_26/Fig_5/F5_utils.R")

fig5_init_dirs()

# 统一整理 program 元数据与 enrichment 长表，作为所有 panel 的共享输入。
program_metadata <- fig5_read_program_metadata()
enrichment_long <- fig5_read_enrichment_long(program_metadata)

trait_metadata <- enrichment_long %>%
  distinct(system, system_label, trait, trait_category) %>%
  arrange(system, trait_category, trait)

stats_trace <- enrichment_long %>%
  transmute(
    figure,
    panel,
    system,
    system_label,
    trait,
    trait_category,
    program = program_id,
    display_program_id,
    program_label,
    annotation,
    cell_type,
    n_prog_genes,
    n_overlap,
    odds_ratio,
    effect_ratio,
    p_value,
    p_adj_method,
    q_value,
    ci_low,
    ci_high,
    background_gene_set,
    seed,
    genes_with_mp_in_cluster,
    dataset_file,
    annotation_source
  ) %>%
  arrange(system, trait, q_value, desc(effect_ratio))

# Panel B: blood
panel_b_source <- enrichment_long %>%
  filter(system == "blood", trait %in% fig5_get_curated_panel_traits("blood", "B")$trait)
panel_b_programs <- fig5_select_programs(panel_b_source, system = "blood", top_per_cell_type = 2, max_programs = 10, top_other = 2)
panel_b_table <- fig5_build_bubble_table(enrichment_long, system = "blood", panel_id = "B", selected_programs = panel_b_programs)

# Panel C: curated neuro disease traits
panel_c_source <- enrichment_long %>%
  filter(system == "brain", trait %in% fig5_get_curated_panel_traits("brain", "C")$trait)
panel_c_programs <- fig5_select_programs(panel_c_source, system = "brain", top_per_cell_type = 2, max_programs = 10, top_other = 3)
panel_c_table <- fig5_build_bubble_table(enrichment_long, system = "brain", panel_id = "C", selected_programs = panel_c_programs)

# Panel D: psychiatric / shared brain convergence heatmap
panel_d_payload <- fig5_build_brain_heatmap_tables(enrichment_long)
panel_d_matrix <- data.frame(
  trait = rownames(panel_d_payload$matrix),
  panel_d_payload$matrix,
  check.names = FALSE
)

# Panel E: digestive
panel_e_source <- enrichment_long %>%
  filter(system == "gut", trait %in% fig5_get_curated_panel_traits("gut", "E")$trait)
panel_e_programs <- fig5_select_programs(panel_e_source, system = "gut", top_per_cell_type = 2, max_programs = 3, top_other = 2)
panel_e_table <- fig5_build_bubble_table(enrichment_long, system = "gut", panel_id = "E", selected_programs = panel_e_programs)

# Panel F: kidney
panel_f_source <- enrichment_long %>%
  filter(system == "kidney", trait %in% fig5_get_curated_panel_traits("kidney", "F")$trait)
panel_f_programs <- fig5_select_programs(panel_f_source, system = "kidney", top_per_cell_type = 2, max_programs = 6, top_other = 3)
panel_f_table <- fig5_build_bubble_table(enrichment_long, system = "kidney", panel_id = "F", selected_programs = panel_f_programs)

# Panel G: cell-type summary
panel_g_summary <- fig5_build_celltype_summary(enrichment_long)

fig5_write_tsv(enrichment_long, fig5_data_file("fig5_enrichment_long.tsv"))
fig5_write_tsv(program_metadata, fig5_data_file("fig5_program_metadata.tsv"))
fig5_write_tsv(trait_metadata, fig5_data_file("fig5_trait_metadata.tsv"))
fig5_write_tsv(panel_b_table, fig5_data_file("fig5_panel_B_bubble.tsv"))
fig5_write_tsv(panel_c_table, fig5_data_file("fig5_panel_C_bubble.tsv"))
fig5_write_tsv(panel_d_matrix, fig5_data_file("fig5_panel_D_heatmap_matrix.tsv"))
fig5_write_tsv(panel_d_payload$row_meta, fig5_data_file("fig5_panel_D_row_meta.tsv"))
fig5_write_tsv(panel_d_payload$col_meta, fig5_data_file("fig5_panel_D_col_meta.tsv"))
fig5_write_tsv(panel_e_table, fig5_data_file("fig5_panel_E_bubble.tsv"))
fig5_write_tsv(panel_f_table, fig5_data_file("fig5_panel_F_bubble.tsv"))
fig5_write_tsv(panel_g_summary, fig5_data_file("fig5_panel_G_summary.tsv"))

fig5_write_tsv(stats_trace, fig5_result_file("fig5_stats_trace.tsv"))
fig5_write_tsv(panel_g_summary, fig5_result_file("fig5_celltype_summary.tsv"))

manifest_lines <- c(
  "# Fig 5 Data Manifest",
  "",
  "- Run directory: repository root `Fig_Plot`",
  "- Script owner: `src/Add_26/Fig_5/F5_01_prepare_enrichment_tables.R`",
  "- Raw inputs remain unchanged under `data/gwas_analysis/` and `data/census_human/`.",
  "",
  "## Intermediate tables",
  "- `data/Add_26/Fig_5/fig5_enrichment_long.tsv`",
  "- `data/Add_26/Fig_5/fig5_program_metadata.tsv`",
  "- `data/Add_26/Fig_5/fig5_trait_metadata.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_B_bubble.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_C_bubble.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_D_heatmap_matrix.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_D_row_meta.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_D_col_meta.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_E_bubble.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_F_bubble.tsv`",
  "- `data/Add_26/Fig_5/fig5_panel_G_summary.tsv`",
  "",
  "## Final result tables",
  "- `results/Add_26/Fig_5/fig5_stats_trace.tsv`",
  "- `results/Add_26/Fig_5/fig5_celltype_summary.tsv`"
)

writeLines(manifest_lines, fig5_report_file("Fig5_data_manifest.md"))

message("Fig 5 data tables written to Add_26 output directories.")
