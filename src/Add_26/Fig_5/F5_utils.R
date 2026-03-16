# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - R 版本：建议 R >= 4.2
# - 依赖包：dplyr, ggplot2, readxl, stringr, tidyr, scales, viridis, pheatmap
# - 本文件只提供 Fig 5 的共享数据整理与绘图参数，不写入原始输入文件

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
  library(pheatmap)
  library(readxl)
  library(scales)
  library(stringr)
  library(tidyr)
  library(viridis)
})

fig5_paths <- list(
  raw_gwas_dir = "data/gwas_analysis",
  raw_program_summary = "data/census_human/Pannetwork.programs.summary.txt",
  raw_program_book = "data/Human.GPD.xlsx",
  data_dir = "data/Add_26/Fig_5",
  result_dir = "results/Add_26/Fig_5",
  figure_dir = "figures/Add_26/Fig_5",
  report_dir = "reports/Add_26/Fig_5"
)

fig5_init_dirs <- function() {
  dir.create(fig5_paths$data_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(fig5_paths$result_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(fig5_paths$figure_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(fig5_paths$report_dir, recursive = TRUE, showWarnings = FALSE)
}

fig5_data_file <- function(filename) {
  file.path(fig5_paths$data_dir, filename)
}

fig5_result_file <- function(filename) {
  file.path(fig5_paths$result_dir, filename)
}

fig5_figure_file <- function(filename) {
  file.path(fig5_paths$figure_dir, filename)
}

fig5_report_file <- function(filename) {
  file.path(fig5_paths$report_dir, filename)
}

fig5_write_tsv <- function(x, path) {
  write.table(
    x,
    file = path,
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
}

fig5_read_tsv <- function(path) {
  read.delim(path, check.names = FALSE, stringsAsFactors = FALSE, quote = "")
}

fig5_ascii_text <- function(x) {
  out <- x
  out <- str_replace_all(out, "[\u2018\u2019\u201C\u201D]", "'")
  iconv(out, from = "", to = "ASCII//TRANSLIT")
}

fig5_system_map <- data.frame(
  raw_system = c("blood.bone.marrow", "brain", "gut", "kidney", "eye", "lung"),
  system = c("blood", "brain", "gut", "kidney", "eye", "lung"),
  system_label = c("Blood / bone marrow", "Brain", "Digestive tract", "Kidney", "Eye", "Lung"),
  stringsAsFactors = FALSE
)

fig5_canonical_program_id <- function(x) {
  digits <- str_extract(x, "[0-9]+")
  ifelse(is.na(digits), NA_character_, sprintf("M%04d", as.integer(digits)))
}

fig5_display_program_id <- function(x) {
  digits <- str_extract(x, "[0-9]+")
  ifelse(is.na(digits), x, paste0("M", sprintf("%03d", as.integer(digits))))
}

fig5_panel_trait_spec <- function() {
  data.frame(
    panel = c("B", "B", "B", "B", "C", "C", "C", "E", "F", "F", "F", "F"),
    system = c(
      "blood", "blood", "blood", "blood",
      "brain", "brain", "brain",
      "gut",
      "kidney", "kidney", "kidney", "kidney"
    ),
    trait = c(
      "Red blood cell count",
      "Red cell distribution width",
      "Platelet count",
      "Platelet large cell ratio",
      "Multiple sclerosis",
      "Alzheimer's disease",
      "Parkinson disease",
      "Colorectal cancer",
      "Chronic kidney disease",
      "Gout",
      "Creatinine levels",
      "Uric acid levels"
    ),
    trait_label_panel = c(
      "RBC count",
      "RDW",
      "Platelet count",
      "Platelet large-cell ratio",
      "Multiple sclerosis",
      "Alzheimer's disease",
      "Parkinson disease",
      "CRC",
      "CKD",
      "Gout",
      "Creatinine",
      "Uric acid"
    ),
    trait_order = c(1, 2, 3, 4, 1, 2, 3, 1, 1, 2, 3, 4),
    stringsAsFactors = FALSE
  )
}

fig5_compact_annotation <- function(annotation, max_width = 24) {
  out <- annotation
  out <- str_replace_all(out, "Plasmablast / plasma cell", "Plasma cell")
  out <- str_replace_all(out, "Cholesterol biosynthesis", "Cholesterol biosyn.")
  out <- str_replace_all(out, "Cytotoxic \\(NK cell / CD8-EM\\)", "Cytotoxic NK/CD8")
  out <- str_replace_all(out, "CD14\\+ monocyte \\(classical monocyte\\)", "CD14+ monocyte")
  out <- str_replace_all(out, "Inflammatory response \\(NFKB\\)", "Inflammatory NFKB")
  out <- str_replace_all(out, "Cell cycle - late S phase \\(chromatin genes\\)", "Cell cycle late S")
  out <- str_replace_all(out, "Cell cycle - S phase", "Cell cycle S")
  out <- str_replace_all(out, "Cell cycle - G2M", "Cell cycle G2M")
  out <- str_replace_all(out, "IEG \\(immediate early genes, FOS-JUNB\\)", "IEG FOS/JUNB")
  out <- str_replace_all(out, "Type I interferon response", "Type I IFN")
  out <- str_replace_all(out, "Smooth muscle cell", "Smooth muscle")
  out <- str_replace_all(out, "Endoplasmic reticulum", "ER")
  out <- str_replace_all(out, "Other / unannotated", "Unannotated")
  out <- str_squish(out)

  ifelse(nchar(out) > max_width, paste0(substr(out, 1, max_width - 3), "..."), out)
}

fig5_hub_label <- function(hubs, n = 2) {
  vapply(
    hubs,
    function(one_hub) {
      if (is.na(one_hub) || !nzchar(one_hub)) {
        return("Unannotated program")
      }

      hub_tokens <- unlist(strsplit(one_hub, " +"))
      hub_genes <- unique(gsub("-[0-9]+$", "", hub_tokens))
      hub_genes <- hub_genes[nzchar(hub_genes)]

      if (!length(hub_genes)) {
        return("Unannotated program")
      }

      paste(utils::head(hub_genes, n), collapse = " / ")
    },
    FUN.VALUE = character(1)
  )
}

fig5_standardize_cell_type <- function(annotation_text) {
  lower <- str_to_lower(str_squish(annotation_text))

  case_when(
    is.na(lower) | lower == "" ~ "Other / unannotated",
    str_detect(lower, "b cell|plasma") ~ "B / plasma",
    str_detect(lower, "t cell|t/nk|cd4|cd8|nk|treg") ~ "T / NK",
    str_detect(lower, "microglia|myeloid|monocyte|macrophage|dendritic|dc\\b|mhc ii|antigen") ~ "Myeloid / microglia",
    str_detect(lower, "endothelial|\\bec\\b") ~ "Endothelial",
    str_detect(lower, "epithelial") ~ "Epithelial",
    str_detect(lower, "stromal|fibro|pericyte|smooth muscle|mesench|vlmc|mural|perivascular") ~ "Stromal",
    str_detect(lower, "eryth|megakaryo|platelet") ~ "Erythroid / megakaryocyte",
    str_detect(lower, "astro|oligodend|opc|glia") ~ "Glia",
    str_detect(lower, "neuron") ~ "Neuron",
    TRUE ~ "Other / unannotated"
  )
}

fig5_trait_category <- function(system, trait) {
  trait_lower <- str_to_lower(trait)

  case_when(
    system == "blood" ~ "Hematologic",
    system == "gut" ~ "Digestive",
    system == "kidney" ~ "Renal / metabolic",
    system == "eye" ~ "Ophthalmic",
    system == "lung" ~ "Pulmonary",
    system == "brain" & str_detect(
      trait_lower,
      paste(
        c(
          "anxiety",
          "depression",
          "major depressive",
          "schizophrenia",
          "insomnia",
          "chronotype",
          "neurotic",
          "positive affect",
          "restless legs",
          "risk tolerance",
          "intelligence",
          "drinks per week",
          "autism",
          "bipolar",
          "attention deficit",
          "adhd"
        ),
        collapse = "|"
      )
    ) ~ "Psychiatric / behavioral",
    system == "brain" & str_detect(
      trait_lower,
      "alzheimer|multiple sclerosis|parkinson|epilepsy|migraine|stroke|dementia"
    ) ~ "Neurologic / neurodegenerative",
    system == "brain" ~ "Brain / other",
    TRUE ~ "Other"
  )
}

fig5_odds_ratio_ci <- function(overlap, program_size, trait_size, universe_size) {
  a <- as.numeric(overlap)
  b <- pmax(as.numeric(program_size) - a, 0)
  c_value <- pmax(as.numeric(trait_size) - a, 0)
  d <- pmax(as.numeric(universe_size) - a - b - c_value, 0)

  corrected <- matrix(c(a, b, c_value, d), nrow = 2, byrow = TRUE) + 0.5
  odds_ratio <- (corrected[1, 1] * corrected[2, 2]) / (corrected[1, 2] * corrected[2, 1])
  se <- sqrt(sum(1 / corrected))
  ci <- exp(log(odds_ratio) + c(-1, 1) * 1.96 * se)

  c(odds_ratio = odds_ratio, ci_low = ci[1], ci_high = ci[2])
}

fig5_base_theme <- function(base_size = 11.5, base_family = "Helvetica") {
  theme_minimal(base_size = base_size, base_family = base_family) +
    theme(
      plot.background = element_rect(fill = "white", color = NA),
      panel.background = element_rect(fill = "white", color = NA),
      panel.grid.major.x = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major.y = element_line(color = "#E8E0D5", linewidth = 0.32),
      axis.title = element_blank(),
      axis.text = element_text(color = "#2F2A24"),
      axis.text.x = element_text(angle = 0, hjust = 0.5, vjust = 1),
      strip.background = element_rect(fill = "#F4EEE5", color = NA),
      strip.text = element_text(face = "bold", color = "#2F2A24", size = rel(0.92)),
      legend.title = element_text(face = "bold", color = "#2F2A24"),
      legend.text = element_text(color = "#2F2A24"),
      legend.key = element_rect(fill = "white", color = NA),
      plot.margin = margin(8, 12, 8, 8)
    )
}

fig5_signal_colors <- function() {
  c("#FCFAF6", "#E9D8C3", "#D2A77E", "#A76443", "#6D3528")
}

fig5_bubble_fill_scale <- function() {
  scale_fill_gradientn(
    colors = fig5_signal_colors(),
    limits = c(0, 10),
    oob = squish,
    name = expression(-log[10]("FDR"))
  )
}

fig5_bubble_color_scale <- function() {
  scale_color_gradientn(
    colors = fig5_signal_colors(),
    limits = c(0, 10),
    oob = squish,
    name = expression(-log[10]("FDR"))
  )
}

fig5_bubble_size_scale <- function() {
  scale_size_continuous(
    range = c(2.4, 6.4),
    limits = c(0, 10),
    breaks = c(1, 5, 10),
    name = "ER"
  )
}

fig5_celltype_order <- function(cell_types) {
  preferred <- c(
    "Erythroid / megakaryocyte",
    "B / plasma",
    "T / NK",
    "Myeloid / microglia",
    "Glia",
    "Neuron",
    "Endothelial",
    "Epithelial",
    "Stromal",
    "Other / unannotated"
  )

  ordered <- preferred[preferred %in% cell_types]
  extras <- sort(setdiff(unique(cell_types), preferred))
  c(ordered, extras)
}

fig5_celltype_colors <- function(cell_types) {
  base_palette <- c(
    "Erythroid / megakaryocyte" = "#B86A58",
    "B / plasma" = "#9B86AF",
    "T / NK" = "#6B89A8",
    "Myeloid / microglia" = "#B89A66",
    "Glia" = "#8193C1",
    "Neuron" = "#B88D4A",
    "Endothelial" = "#79A09A",
    "Epithelial" = "#A89B63",
    "Stromal" = "#8F9AA3",
    "Other / unannotated" = "#D3CEC6"
  )

  cell_types <- fig5_celltype_order(unique(cell_types[!is.na(cell_types)]))
  extras <- setdiff(cell_types, names(base_palette))

  if (length(extras)) {
    extra_colors <- grDevices::hcl.colors(length(extras), "Temps")
    names(extra_colors) <- extras
    base_palette <- c(base_palette, extra_colors)
  }

  base_palette[cell_types]
}

fig5_celltype_band_fills <- function(cell_types, alpha = 0.18) {
  scales::alpha(fig5_celltype_colors(cell_types), alpha = alpha)
}

fig5_celltype_band_label <- function(cell_type) {
  dplyr::recode(
    cell_type,
    "Erythroid / megakaryocyte" = "Erythroid /\nmegakaryocyte",
    "B / plasma" = "B / plasma",
    "T / NK" = "T / NK",
    "Myeloid / microglia" = "Myeloid /\nmicroglia",
    "Other / unannotated" = "Other",
    .default = cell_type
  )
}

fig5_program_hub_tag <- function(display_program_id, hubs, multiline = FALSE, n = 3) {
  hub_text <- fig5_hub_label(hubs, n = n)

  if (multiline) {
    paste(display_program_id, hub_text, sep = "\n")
  } else {
    paste(display_program_id, hub_text, sep = "  ")
  }
}

fig5_compact_trait_label <- function(trait, max_width = 44) {
  out <- trait
  out <- str_replace_all(out, "attention-deficit/hyperactivity disorder", "ADHD")
  out <- str_replace_all(out, "attention deficit hyperactivity disorder", "ADHD")
  out <- str_replace_all(out, "autism spectrum disorder", "ASD")
  out <- str_replace_all(out, "major depressive disorder", "MDD")
  out <- str_replace_all(out, "bipolar disorder", "BIP")
  out <- str_replace_all(out, "schizophrenia", "SCZ")
  out <- str_replace_all(out, "obsessive-compulsive disorder", "OCD")
  out <- str_replace_all(out, "Tourette syndrome", "TS")
  out <- str_replace_all(out, "conditioned on", "cond. on")
  out <- str_replace_all(out, "interaction", "int.")
  out <- str_replace_all(out, "multi-trait conditioning and joint analysis", "")
  out <- str_replace_all(out, "major depression", "depression")
  out <- str_replace_all(out, " and/or ", " / ")
  out <- str_replace_all(out, " or ", " / ")
  out <- str_replace_all(out, " x ", " x ")
  out <- str_replace_all(out, "\\(MTAG\\)", "")
  out <- str_replace_all(out, "\\(2df test\\)", "")
  out <- str_replace_all(out, "\\(2df\\)", "")
  out <- str_replace_all(out, "\\(ordinary least squares \\(OLS\\)\\)", "(OLS)")
  out <- str_replace_all(out, "\\(pleiotropy\\)", "")
  out <- str_replace_all(out, "\\s+", " ")
  out <- str_squish(out)
  str_trunc(out, width = max_width, side = "right", ellipsis = "...")
}

fig5_program_order_table <- function(panel_df) {
  panel_df %>%
    group_by(display_program_id, cell_type) %>%
    summarise(
      trait_hits = n_distinct(trait[significant]),
      max_log10_q = max(log10_q_capped, na.rm = TRUE),
      max_effect_ratio = max(effect_ratio_capped, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(cell_type = factor(cell_type, levels = fig5_celltype_order(cell_type))) %>%
    arrange(cell_type, desc(trait_hits), desc(max_log10_q), desc(max_effect_ratio), display_program_id)
}

fig5_read_program_metadata <- function() {
  program_summary <- read.delim(fig5_paths$raw_program_summary, check.names = FALSE) %>%
    transmute(
      program_id = fig5_canonical_program_id(Program),
      module_count = ModuleCount,
      network_count = NetworkCount,
      program_size = Size,
      hubs = Hubs,
      hub_label = fig5_hub_label(Hubs),
      genes = Genes,
      tissues = `Tissues(>1)`
    )

  fig1_annotation <- read_excel(fig5_paths$raw_program_book, sheet = "Figure 1", .name_repair = "unique_quiet") %>%
    transmute(
      program_id = fig5_canonical_program_id(Program),
      annotation = fig5_ascii_text(Annotation_final),
      annotation_source = "Figure 1"
    )

  fig3_annotation <- read_excel(fig5_paths$raw_program_book, sheet = "Figure 3", .name_repair = "unique_quiet") %>%
    transmute(
      program_id = fig5_canonical_program_id(Program),
      annotation = fig5_ascii_text(Annotation_final),
      annotation_source = "Figure 3"
    )

  bind_rows(fig1_annotation, fig3_annotation) %>%
    filter(!is.na(program_id), !is.na(annotation), annotation != "") %>%
    distinct(program_id, .keep_all = TRUE) %>%
    right_join(program_summary, by = "program_id") %>%
    mutate(
      annotation = ifelse(is.na(annotation) | annotation == "", hub_label, annotation),
      annotation_source = ifelse(is.na(annotation_source), "Hub genes fallback", annotation_source),
      display_program_id = fig5_display_program_id(program_id),
      cell_type = fig5_standardize_cell_type(annotation),
      program_label = paste(display_program_id, annotation),
      program_label_panel = paste(display_program_id, fig5_compact_annotation(annotation))
    ) %>%
    select(
      program_id, display_program_id, program_label, program_label_panel, annotation, cell_type,
      annotation_source, module_count, network_count, program_size,
      hubs, hub_label, genes, tissues
    ) %>%
    arrange(program_id)
}

fig5_read_enrichment_long <- function(program_metadata) {
  gwas_files <- Sys.glob(file.path(fig5_paths$raw_gwas_dir, "gaws.*.csv"))

  raw_long <- lapply(gwas_files, function(one_file) {
    one_tbl <- read.csv(one_file, check.names = FALSE)
    colnames(one_tbl) <- make.names(colnames(one_tbl), unique = TRUE)

    current_raw_system <- basename(one_file)
    current_raw_system <- sub("^gaws\\.", "", current_raw_system)
    current_raw_system <- sub("\\.csv$", "", current_raw_system)
    system_meta <- fig5_system_map %>% filter(raw_system == !!current_raw_system)

    one_tbl %>%
      transmute(
        raw_system = current_raw_system,
        system = system_meta$system[[1]],
        system_label = system_meta$system_label[[1]],
        trait = fig5_ascii_text(mp_id),
        program_id = fig5_canonical_program_id(cluster_id),
        n_prog_genes = as.numeric(cluster_size),
        n_overlap = as.numeric(cluster_go_count),
        n_trait_genes = as.numeric(genome_go_count),
        total_gene_number = as.numeric(total_gene_number),
        genes_with_mp_in_cluster = fig5_ascii_text(genes_with_mp_in_cluster),
        p_value = as.numeric(pValue),
        q_value = as.numeric(pValueAdjusted),
        p_adj_method = "BH",
        effect_ratio = (cluster_go_count / pmax(cluster_size, 1)) /
          (genome_go_count / pmax(total_gene_number, 1)),
        dataset_file = basename(one_file),
        background_gene_set = "data/gwas_analysis/bk.genes.protein.txt",
        seed = NA_integer_
      )
  }) %>%
    bind_rows()

  or_matrix <- t(
    mapply(
      FUN = fig5_odds_ratio_ci,
      overlap = raw_long$n_overlap,
      program_size = raw_long$n_prog_genes,
      trait_size = raw_long$n_trait_genes,
      universe_size = raw_long$total_gene_number
    )
  )

  raw_long %>%
    bind_cols(as.data.frame(or_matrix)) %>%
    left_join(program_metadata, by = "program_id") %>%
    mutate(
      trait_category = fig5_trait_category(system, trait),
      figure = "Fig5",
      panel = case_when(
        system == "blood" ~ "B",
        system == "brain" ~ "C/D",
        system == "gut" ~ "E",
        system == "kidney" ~ "F",
        TRUE ~ "Supp"
      ),
      display_program_id = ifelse(is.na(display_program_id), fig5_display_program_id(program_id), display_program_id),
      annotation = ifelse(is.na(annotation), "Unannotated program", annotation),
      cell_type = ifelse(is.na(cell_type), "Other / unannotated", cell_type),
      program_label = ifelse(is.na(program_label), paste(display_program_id, annotation), program_label),
      program_label_panel = ifelse(
        is.na(program_label_panel),
        paste(display_program_id, fig5_compact_annotation(annotation)),
        program_label_panel
      ),
      log10_q = -log10(pmax(q_value, .Machine$double.xmin)),
      log10_q_capped = pmin(log10_q, 10),
      effect_ratio_capped = pmin(effect_ratio, 10),
      significant = !is.na(q_value) & q_value <= 0.05
    ) %>%
    arrange(system, trait, q_value, desc(effect_ratio))
}

fig5_select_programs <- function(long_df, system, top_per_cell_type = 3, max_programs = 12, top_per_trait = 1, top_other = 2) {
  candidate_tbl <- long_df %>%
    filter(system == !!system, significant)

  score_tbl <- candidate_tbl %>%
    group_by(program_id, program_label, cell_type) %>%
    summarise(
      trait_hits = n_distinct(trait),
      max_log10_q = max(log10_q, na.rm = TRUE),
      max_effect_ratio = max(effect_ratio, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(is_other = cell_type == "Other / unannotated") %>%
    arrange(is_other, cell_type, desc(trait_hits), desc(max_log10_q), desc(max_effect_ratio), program_label)

  trait_anchor_tbl <- candidate_tbl %>%
    mutate(is_other = cell_type == "Other / unannotated") %>%
    arrange(trait, is_other, desc(log10_q), desc(effect_ratio), program_label) %>%
    group_by(trait) %>%
    slice_head(n = top_per_trait) %>%
    ungroup() %>%
    group_by(program_id, program_label, cell_type) %>%
    summarise(
      trait_hits = n_distinct(trait),
      max_log10_q = max(log10_q, na.rm = TRUE),
      max_effect_ratio = max(effect_ratio, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(is_other = cell_type == "Other / unannotated")

  if (!nrow(score_tbl)) {
    candidate_tbl <- long_df %>%
      filter(system == !!system)

    score_tbl <- candidate_tbl %>%
      group_by(program_id, program_label, cell_type) %>%
      summarise(
        trait_hits = n_distinct(trait),
        max_log10_q = max(log10_q, na.rm = TRUE),
        max_effect_ratio = max(effect_ratio, na.rm = TRUE),
        .groups = "drop"
      ) %>%
      mutate(is_other = cell_type == "Other / unannotated") %>%
      arrange(is_other, cell_type, desc(max_log10_q), desc(max_effect_ratio), program_label)

    trait_anchor_tbl <- candidate_tbl %>%
      mutate(is_other = cell_type == "Other / unannotated") %>%
      arrange(trait, is_other, desc(log10_q), desc(effect_ratio), program_label) %>%
      group_by(trait) %>%
      slice_head(n = top_per_trait) %>%
      ungroup() %>%
      group_by(program_id, program_label, cell_type) %>%
      summarise(
        trait_hits = n_distinct(trait),
        max_log10_q = max(log10_q, na.rm = TRUE),
        max_effect_ratio = max(effect_ratio, na.rm = TRUE),
        .groups = "drop"
      ) %>%
      mutate(is_other = cell_type == "Other / unannotated")
  }

  bind_rows(
    trait_anchor_tbl,
    score_tbl %>% filter(!is_other) %>% group_by(cell_type) %>% slice_head(n = top_per_cell_type) %>% ungroup(),
    score_tbl %>% filter(is_other) %>% slice_head(n = top_other),
    score_tbl
  ) %>%
    arrange(is_other, desc(trait_hits), desc(max_log10_q), desc(max_effect_ratio), program_label) %>%
    distinct(program_id, .keep_all = TRUE) %>%
    slice_head(n = max_programs) %>%
    pull(program_id)
}

fig5_get_curated_panel_traits <- function(system, panel) {
  fig5_panel_trait_spec() %>%
    filter(system == !!system, panel == !!panel)
}

fig5_build_bubble_table <- function(long_df, system, panel_id, selected_programs) {
  trait_spec <- fig5_get_curated_panel_traits(system, panel_id)

  observed_df <- long_df %>%
    filter(system == !!system, trait %in% trait_spec$trait, program_id %in% selected_programs) %>%
    left_join(trait_spec, by = c("system", "trait"))

  program_tbl <- long_df %>%
    filter(system == !!system, program_id %in% selected_programs) %>%
    distinct(program_id, display_program_id, program_label, program_label_panel, cell_type)

  if (!nrow(program_tbl)) {
    return(observed_df)
  }

  panel_df <- tidyr::crossing(
    trait_spec %>% select(system, trait, trait_label_panel, trait_order),
    program_tbl
  ) %>%
    left_join(
      observed_df %>%
        mutate(panel = dplyr::coalesce(panel.x, panel.y)) %>%
        select(
          system, trait, program_id, system_label, raw_system, n_prog_genes, n_overlap,
          n_trait_genes, total_gene_number, genes_with_mp_in_cluster, p_value, q_value,
          p_adj_method, effect_ratio, dataset_file, background_gene_set, seed,
          odds_ratio, ci_low, ci_high, annotation, annotation_source, module_count,
          network_count, program_size, hubs, hub_label, genes, tissues, trait_category,
          figure, panel, log10_q, log10_q_capped, effect_ratio_capped, significant
        ),
      by = c("system", "trait", "program_id")
    ) %>%
    mutate(
      system_label = ifelse(is.na(system_label), fig5_system_map$system_label[match(system, fig5_system_map$system)], system_label),
      trait_category = ifelse(is.na(trait_category), fig5_trait_category(system, trait), trait_category),
      figure = ifelse(is.na(figure), "Fig 5", figure),
      panel = ifelse(is.na(panel), paste0("Fig5", panel_id), panel),
      log10_q = ifelse(is.na(log10_q), 0, log10_q),
      log10_q_capped = ifelse(is.na(log10_q_capped), 0, log10_q_capped),
      effect_ratio = ifelse(is.na(effect_ratio), 0, effect_ratio),
      effect_ratio_capped = ifelse(is.na(effect_ratio_capped), 0, effect_ratio_capped),
      significant = ifelse(is.na(significant), FALSE, significant)
    )

  program_order <- panel_df %>%
    group_by(program_id, program_label_panel, cell_type) %>%
    summarise(
      trait_hits = n_distinct(trait[significant]),
      max_log10_q = max(log10_q, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    arrange(cell_type, desc(trait_hits), desc(max_log10_q), program_label_panel)

  panel_df %>%
    mutate(
      trait_label_plot = factor(trait_label_panel, levels = trait_spec$trait_label_panel[order(trait_spec$trait_order)]),
      program_label_plot = factor(program_label_panel, levels = program_order$program_label_panel),
      cell_type = factor(cell_type, levels = unique(program_order$cell_type))
    ) %>%
    arrange(trait_order, cell_type, program_label)
}

fig5_build_brain_heatmap_tables <- function(long_df) {
  brain_df <- long_df %>%
    filter(system == "brain", trait_category == "Psychiatric / behavioral", significant)

  if (n_distinct(brain_df$trait) < 4) {
    brain_df <- long_df %>%
      filter(system == "brain", significant)
  }

  shared_programs <- brain_df %>%
    count(program_id, name = "trait_hits") %>%
    filter(trait_hits >= 2) %>%
    pull(program_id)

  top_programs <- brain_df %>%
    arrange(trait, desc(log10_q), desc(effect_ratio)) %>%
    group_by(trait) %>%
    slice_head(n = 4) %>%
    ungroup() %>%
    pull(program_id) %>%
    unique()

  program_rank_tbl <- brain_df %>%
    filter(program_id %in% unique(c(shared_programs, top_programs))) %>%
    group_by(program_id, display_program_id, cell_type) %>%
    summarise(
      trait_hits = n_distinct(trait),
      max_log10_q = max(log10_q, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(annotated = cell_type != "Other / unannotated") %>%
    mutate(cell_type = factor(cell_type, levels = fig5_celltype_order(cell_type))) %>%
    arrange(desc(annotated), desc(trait_hits), desc(max_log10_q), cell_type, display_program_id)

  selected_programs <- bind_rows(
    program_rank_tbl %>% filter(annotated) %>% slice_head(n = 9),
    program_rank_tbl %>% filter(!annotated) %>% slice_head(n = 1)
  ) %>%
    distinct(program_id, .keep_all = TRUE) %>%
    pull(program_id)

  panel_df <- brain_df %>%
    filter(program_id %in% selected_programs)

  selected_traits <- panel_df %>%
    group_by(trait, trait_category) %>%
    summarise(
      program_hits = n_distinct(program_id),
      max_log10_q = max(log10_q, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    arrange(desc(program_hits), desc(max_log10_q), trait) %>%
    slice_head(n = 12) %>%
    pull(trait)

  panel_df <- panel_df %>%
    filter(trait %in% selected_traits)

  matrix_tbl <- panel_df %>%
    select(trait, display_program_id, log10_q_capped) %>%
    distinct() %>%
    pivot_wider(names_from = display_program_id, values_from = log10_q_capped, values_fill = 0)

  row_meta <- panel_df %>%
    distinct(trait, trait_category) %>%
    mutate(trait_label = fig5_compact_trait_label(trait, max_width = 28)) %>%
    slice(match(selected_traits, trait)) %>%
    filter(!is.na(trait))

  row_meta$trait_label <- make.unique(row_meta$trait_label, sep = " / ")

  col_meta <- panel_df %>%
    distinct(display_program_id, program_id, cell_type) %>%
    mutate(cell_type = factor(cell_type, levels = fig5_celltype_order(cell_type))) %>%
    arrange(cell_type, display_program_id)

  matrix_tbl <- matrix_tbl %>%
    mutate(trait = factor(trait, levels = row_meta$trait)) %>%
    arrange(trait)

  ordered_cols <- col_meta$display_program_id[col_meta$display_program_id %in% colnames(matrix_tbl)]
  heatmap_matrix <- matrix_tbl %>%
    select(all_of(ordered_cols)) %>%
    as.matrix()
  rownames(heatmap_matrix) <- row_meta$trait_label

  list(
    matrix = heatmap_matrix,
    row_meta = row_meta,
    col_meta = col_meta
  )
}

fig5_build_celltype_summary <- function(long_df) {
  long_df %>%
    filter(significant) %>%
    group_by(cell_type) %>%
    summarise(
      significant_traits = n_distinct(trait),
      trait_categories = n_distinct(trait_category),
      systems = n_distinct(system),
      programs = n_distinct(program_id),
      max_log10_q = max(log10_q, na.rm = TRUE),
      mean_effect_ratio = mean(effect_ratio, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    arrange(desc(significant_traits), desc(systems), desc(programs), cell_type)
}
