#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_4/F4_01_crc_spatial_exports.py`
# - 依赖包：scanpy, numpy, pandas, scipy, matplotlib
# - 主要输入：
#   - `data/Colorectal_Cancer/CRC.P2.h5ad`
#   - 可选 `data/Pannetwork.novel.programs.txt`
#   - 可选 program/domain 人工映射表
# - 主要输出：
#   - `results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv`
#   - `results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv`
#   - `results/Add_26/Fig_4/fig4b_domain_mapping_structural.tsv`
#   - `results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv`
#   - `results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv`
#   - `results/Add_26/Fig_4/fig4def_spatial_labels.tsv`
#   - `reports/Add_26/Fig_4/Fig4_data_manifest.md`

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
import pandas as pd
import scanpy as sc

from f4_common import (
    PANEL_GROUP_DEFAULTS,
    PROGRAM_FAMILY_ORDER,
    STRUCTURAL_GROUP_COLORS,
    STRUCTURAL_GROUP_ORDER,
    build_domain_palette,
    build_program_metadata,
    canonical_program_id,
    clean_text,
    compute_weighted_program_scores,
    data_file,
    detect_program_score_columns,
    ensure_dirs,
    extract_program_score_table,
    extract_spatial_coords,
    infer_program_family,
    program_display_id,
    report_file,
    result_file,
    robust_zscore_frame,
    shorten_program_label,
    write_tsv,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build figure-ready CRC spatial tables for Figure 4.")
    parser.add_argument("--input", default="data/Colorectal_Cancer/CRC.P2.h5ad", help="Input CRC AnnData file.")
    parser.add_argument("--domain-column", default="leiden_2", help="Obs column used as the 42-domain label.")
    parser.add_argument("--dataset-id", default="CRC.P2", help="Dataset identifier used in manifest tables.")
    parser.add_argument("--bin-size-um", type=float, default=16.0, help="Spatial bin size used in the workflow schematic.")
    parser.add_argument("--program-metadata", default=None, help="Optional TSV/XLSX with curated program labels.")
    parser.add_argument("--gene-program-table", default=None, help="Optional TSV used when program scores must be computed.")
    parser.add_argument("--gene-program-group-col", default="Group", help="Program group column in the optional gene table.")
    parser.add_argument("--gene-program-gene-col", default="Gene", help="Gene column in the optional gene table.")
    parser.add_argument("--gene-program-weight-col", default="SampleNum", help="Weight column in the optional gene table.")
    parser.add_argument("--gene-program-top-n", type=int, default=30, help="Top genes per program used for weighted scoring.")
    parser.add_argument("--top-programs-per-domain", type=int, default=4, help="Top informative programs kept per domain.")
    parser.add_argument("--high-z-threshold", type=float, default=1.0, help="Z threshold used for the high-score fraction.")
    parser.add_argument("--manual-domain-map", default=None, help="Optional TSV that overrides structural groups per domain.")
    return parser.parse_args()


def load_program_scores(args: argparse.Namespace, adata) -> tuple[pd.DataFrame, str]:
    detected = detect_program_score_columns(adata.obs.columns)
    if detected:
        return extract_program_score_table(adata, detected), "precomputed_obs_scores"

    if args.gene_program_table:
        gene_programs = pd.read_csv(args.gene_program_table, sep="\t")
        score_df = compute_weighted_program_scores(
            adata,
            gene_programs,
            group_col=args.gene_program_group_col,
            gene_col=args.gene_program_gene_col,
            weight_col=args.gene_program_weight_col,
            top_n=args.gene_program_top_n,
        )
        return score_df, "weighted_top_genes"

    raise ValueError(
        "No program score columns were found in AnnData obs. Provide `--gene-program-table` to compute weighted scores."
    )


def build_domain_program_table(
    *,
    score_df: pd.DataFrame,
    z_df: pd.DataFrame,
    domain_series: pd.Series,
    program_meta: pd.DataFrame,
    high_z_threshold: float,
) -> pd.DataFrame:
    shifted_scores = score_df.copy()
    global_min = np.nanmin(shifted_scores.to_numpy())
    shift = abs(global_min) + 1e-6 if np.isfinite(global_min) and global_min <= 0 else 1e-6

    records: list[dict[str, object]] = []
    total_spots = float(len(domain_series))

    for domain_value, domain_mask in domain_series.groupby(domain_series).groups.items():
        mask = score_df.index.isin(domain_mask)
        domain_scores = score_df.loc[mask]
        rest_scores = score_df.loc[~mask]
        domain_z = z_df.loc[mask]

        mean_score = domain_scores.mean(axis=0)
        mean_z = domain_z.mean(axis=0)
        fraction_high = (domain_z >= high_z_threshold).mean(axis=0)
        rest_mean = rest_scores.mean(axis=0)
        log2_fc = np.log2((mean_score + shift) / (rest_mean + shift))
        specificity = mean_z + 0.45 * log2_fc + 1.15 * fraction_high

        domain_numeric = int(domain_value) if str(domain_value).isdigit() else np.nan
        n_spots = int(mask.sum())
        spot_fraction = n_spots / total_spots

        for program_id in score_df.columns:
            meta_hit = program_meta.loc[program_meta["program_id"] == program_id].iloc[0]
            records.append(
                {
                    "domain": str(domain_value),
                    "domain_numeric": domain_numeric,
                    "program_id": program_id,
                    "program_display_id": meta_hit["program_display_id"],
                    "program_label": meta_hit["program_label"],
                    "program_label_short": meta_hit["program_label_short"],
                    "program_family": meta_hit["program_family"],
                    "annotation_status": meta_hit["annotation_status"],
                    "mean_score": float(mean_score[program_id]),
                    "mean_z": float(mean_z[program_id]),
                    "fraction_high": float(fraction_high[program_id]),
                    "log2_fc": float(log2_fc[program_id]),
                    "specificity_score": float(specificity[program_id]),
                    "n_spots": n_spots,
                    "spot_fraction": spot_fraction,
                }
            )

    full_table = pd.DataFrame(records)
    full_table["specificity_rank"] = (
        full_table.groupby("domain")["specificity_score"].rank(method="first", ascending=False).astype(int)
    )
    return full_table.sort_values(["domain_numeric", "specificity_rank", "program_id"]).reset_index(drop=True)


def infer_structural_group_from_top_programs(domain_frame: pd.DataFrame) -> str:
    labels = " ".join(domain_frame["program_label"].astype(str)).lower()
    family_scores = domain_frame.groupby("program_family")["specificity_score"].sum()
    tumor_score = family_scores.get("Tumor", 0.0)
    immune_score = family_scores.get("Immune", 0.0)
    stromal_score = family_scores.get("Stromal / mesenchymal", 0.0)
    vascular_score = family_scores.get("Vascular / mural", 0.0)
    epithelial_score = family_scores.get("Normal epithelium", 0.0)
    neural_score = family_scores.get("Neural", 0.0)

    dominant_score = max(tumor_score, immune_score, stromal_score, vascular_score, epithelial_score, neural_score)

    if dominant_score == tumor_score:
        if any(token in labels for token in ["wnt", "axin2", "sp5"]):
            return "Tumor core"
        if any(token in labels for token in ["lamc2", "prss3", "klk6", "tm4sf1", "gprc5a", "sox4", "hoxa9"]):
            return "Tumor invasive edge"
        return "Tumor epithelial"
    if dominant_score == immune_score:
        return "Immune niche"
    if dominant_score == vascular_score:
        return "Vascular niche"
    if dominant_score == stromal_score:
        return "Stromal barrier"
    if dominant_score == epithelial_score:
        return "Normal epithelium"
    if dominant_score == neural_score:
        return "Neural niche"
    return "Stress / cycling"


def apply_manual_domain_map(domain_map: pd.DataFrame, manual_path: str | None) -> pd.DataFrame:
    if not manual_path:
        return domain_map
    manual = pd.read_csv(manual_path, sep="\t")
    manual = manual.rename(columns={col: col.strip().lower() for col in manual.columns})
    if "domain" not in manual.columns or "structural_group" not in manual.columns:
        raise ValueError("Manual domain map must contain `domain` and `structural_group` columns.")
    manual["domain"] = manual["domain"].astype(str)
    merged = domain_map.merge(
        manual[["domain", "structural_group"]].drop_duplicates(),
        on="domain",
        how="left",
        suffixes=("", "_manual"),
    )
    merged["structural_group"] = merged["structural_group_manual"].fillna(merged["structural_group"])
    merged = merged.drop(columns=["structural_group_manual"])
    return merged


def build_domain_mapping(
    *,
    full_table: pd.DataFrame,
    top_table: pd.DataFrame,
    coords: pd.DataFrame,
    domain_series: pd.Series,
    manual_domain_map: str | None,
) -> pd.DataFrame:
    centroid = coords.assign(domain=domain_series.astype(str).values).groupby("domain").agg({"x": "median", "y": "median"})
    counts = domain_series.astype(str).value_counts().rename_axis("domain").reset_index(name="n_spots")
    counts["domain_numeric"] = counts["domain"].map(lambda value: int(value) if str(value).isdigit() else np.nan)
    counts["spot_fraction"] = counts["n_spots"] / counts["n_spots"].sum()

    top1 = (
        top_table.sort_values(["domain", "specificity_rank"])
        .groupby("domain", as_index=False)
        .first()[["domain", "program_id", "program_display_id", "program_label", "program_label_short", "program_family"]]
        .rename(
            columns={
                "program_id": "top_program_id",
                "program_display_id": "top_program_display_id",
                "program_label": "top_program_label",
                "program_label_short": "top_program_label_short",
                "program_family": "top_program_family",
            }
        )
    )

    top_summary = (
        top_table.sort_values(["domain", "specificity_rank"])
        .groupby("domain")
        .apply(
            lambda frame: pd.Series(
                {
                    "top_programs_text": "; ".join(
                        f"{row.program_display_id} {shorten_program_label(row.program_label_short, width=18)}"
                        for row in frame.head(3).itertuples(index=False)
                    ),
                    "structural_group": infer_structural_group_from_top_programs(frame.head(4)),
                }
            )
        )
        .reset_index()
    )

    domain_map = counts.merge(top1, on="domain", how="left").merge(top_summary, on="domain", how="left")
    domain_map = domain_map.merge(centroid.reset_index(), on="domain", how="left")
    domain_map = apply_manual_domain_map(domain_map, manual_domain_map)
    domain_map["structural_group_order"] = domain_map["structural_group"].map(
        lambda value: STRUCTURAL_GROUP_ORDER.index(value) if value in STRUCTURAL_GROUP_ORDER else len(STRUCTURAL_GROUP_ORDER)
    )
    domain_map = domain_map.sort_values(["structural_group_order", "n_spots", "domain_numeric"], ascending=[True, False, True]).reset_index(drop=True)
    domain_map["domain_rank_within_group"] = domain_map.groupby("structural_group").cumcount() + 1
    domain_map["domain_order"] = np.arange(1, len(domain_map) + 1)
    domain_map["domain_display_id"] = domain_map["domain"].map(lambda value: f"D{int(value):02d}" if str(value).isdigit() else str(value))
    domain_map["structural_color"] = domain_map["structural_group"].map(STRUCTURAL_GROUP_COLORS)
    domain_palette = build_domain_palette(domain_map)
    domain_map["domain_color"] = domain_map["domain"].map(domain_palette)
    return domain_map


def decorate_domain_program_tables(
    *,
    full_table: pd.DataFrame,
    top_table: pd.DataFrame,
    domain_map: pd.DataFrame,
) -> tuple[pd.DataFrame, pd.DataFrame]:
    domain_cols = [
        "domain",
        "domain_numeric",
        "domain_display_id",
        "domain_order",
        "n_spots",
        "spot_fraction",
        "structural_group",
        "structural_group_order",
        "domain_rank_within_group",
        "domain_color",
        "structural_color",
    ]
    decorated_full = full_table.merge(domain_map[domain_cols], on="domain", how="left")
    decorated_top = top_table.merge(domain_map[domain_cols], on="domain", how="left")

    program_priority = (
        decorated_top.groupby("program_id")
        .agg(
            domain_hits=("domain", "nunique"),
            max_specificity=("specificity_score", "max"),
            mean_specificity=("specificity_score", "mean"),
        )
        .reset_index()
    )
    program_priority["panel_priority"] = (
        2.0 * program_priority["domain_hits"] + 1.1 * program_priority["max_specificity"] + 0.3 * program_priority["mean_specificity"]
    )

    decorated_full = decorated_full.merge(program_priority[["program_id", "panel_priority"]], on="program_id", how="left")
    decorated_top = decorated_top.merge(program_priority[["program_id", "panel_priority"]], on="program_id", how="left")
    return decorated_full, decorated_top


def make_bbox(points: np.ndarray, pad_frac: float = 0.18) -> tuple[float, float, float, float]:
    x_low, x_high = np.quantile(points[:, 0], [0.02, 0.98])
    y_low, y_high = np.quantile(points[:, 1], [0.02, 0.98])
    pad_x = (x_high - x_low) * pad_frac + 60.0
    pad_y = (y_high - y_low) * pad_frac + 60.0
    return x_low - pad_x, x_high + pad_x, y_low - pad_y, y_high + pad_y


def build_spatial_label_table(
    *,
    coords: pd.DataFrame,
    domain_series: pd.Series,
    domain_map: pd.DataFrame,
) -> pd.DataFrame:
    spot_table = coords.copy()
    spot_table["domain"] = domain_series.astype(str).values
    spot_table = spot_table.merge(
        domain_map[
            [
                "domain",
                "domain_display_id",
                "structural_group",
                "domain_color",
                "top_program_display_id",
                "top_program_label_short",
            ]
        ],
        on="domain",
        how="left",
    )

    records: list[dict[str, object]] = []
    for panel_id, panel_spec in PANEL_GROUP_DEFAULTS.items():
        focus_groups = set(panel_spec["focus_groups"])
        context_groups = set(panel_spec["context_groups"])
        select_n = int(panel_spec["select_n"])

        focus_domains = (
            domain_map.loc[domain_map["structural_group"].isin(focus_groups)]
            .sort_values(["n_spots", "domain_numeric"], ascending=[False, True])
            .head(select_n)
        )
        if focus_domains.empty:
            continue

        focus_spots = spot_table.loc[spot_table["domain"].isin(focus_domains["domain"])]
        bbox = make_bbox(focus_spots[["x", "y"]].to_numpy())

        for row in focus_domains.itertuples(index=False):
            domain_points = focus_spots.loc[focus_spots["domain"] == row.domain, ["x", "y"]]
            label_x = float(domain_points["x"].median()) if not domain_points.empty else float(row.x)
            label_y = float(domain_points["y"].median()) if not domain_points.empty else float(row.y)
            label_text = f"{row.domain_display_id}\n{row.top_program_display_id} {row.top_program_label_short}"
            records.append(
                {
                    "panel_id": panel_id,
                    "panel_name": panel_spec["panel_name"],
                    "domain": row.domain,
                    "domain_display_id": row.domain_display_id,
                    "structural_group": row.structural_group,
                    "domain_color": row.domain_color,
                    "focus_or_context": "focus",
                    "label_text": label_text,
                    "label_x": label_x,
                    "label_y": label_y,
                    "bbox_xmin": bbox[0],
                    "bbox_xmax": bbox[1],
                    "bbox_ymin": bbox[2],
                    "bbox_ymax": bbox[3],
                }
            )

        context_domains = (
            domain_map.loc[domain_map["structural_group"].isin(context_groups)]
            .sort_values(["n_spots", "domain_numeric"], ascending=[False, True])
            .head(max(2, select_n))
        )
        for row in context_domains.itertuples(index=False):
            records.append(
                {
                    "panel_id": panel_id,
                    "panel_name": panel_spec["panel_name"],
                    "domain": row.domain,
                    "domain_display_id": row.domain_display_id,
                    "structural_group": row.structural_group,
                    "domain_color": row.domain_color,
                    "focus_or_context": "context",
                    "label_text": "",
                    "label_x": np.nan,
                    "label_y": np.nan,
                    "bbox_xmin": bbox[0],
                    "bbox_xmax": bbox[1],
                    "bbox_ymin": bbox[2],
                    "bbox_ymax": bbox[3],
                }
            )

    return pd.DataFrame(records).drop_duplicates(["panel_id", "domain", "focus_or_context"]).reset_index(drop=True)


def build_workflow_meta(
    *,
    args: argparse.Namespace,
    adata,
    score_source: str,
    program_meta: pd.DataFrame,
    domain_map: pd.DataFrame,
) -> pd.DataFrame:
    records = [
        {"metric": "dataset_id", "value": args.dataset_id, "display": args.dataset_id},
        {"metric": "input_file", "value": args.input, "display": Path(args.input).name},
        {"metric": "bin_size_um", "value": args.bin_size_um, "display": f"{int(args.bin_size_um)} um bins"},
        {"metric": "n_spots", "value": int(adata.n_obs), "display": f"{adata.n_obs:,} bins"},
        {"metric": "n_genes", "value": int(adata.n_vars), "display": f"{adata.n_vars:,} genes"},
        {"metric": "n_programs", "value": int(program_meta.shape[0]), "display": f"{program_meta.shape[0]} programs"},
        {"metric": "domain_column", "value": args.domain_column, "display": args.domain_column},
        {"metric": "n_domains", "value": int(domain_map.shape[0]), "display": f"{domain_map.shape[0]} domains"},
        {
            "metric": "n_structural_groups",
            "value": int(domain_map["structural_group"].nunique()),
            "display": f"{domain_map['structural_group'].nunique()} structural groups",
        },
        {"metric": "score_source", "value": score_source, "display": score_source.replace("_", " ")},
        {
            "metric": "workflow_summary",
            "value": "CRC Visium HD -> gene-program scoring -> spot x program matrix -> KNN/Leiden -> structural domains",
            "display": "Figure 4 evidence chain",
        },
    ]
    return pd.DataFrame(records)


def write_manifest(*, args: argparse.Namespace, score_source: str) -> None:
    lines = [
        "# Fig 4 Data Manifest",
        "",
        f"- Run directory: repository root `Fig_Plot`",
        f"- Script owner: `src/Add_26/Fig_4/F4_01_crc_spatial_exports.py`",
        f"- Dataset: `{args.dataset_id}`",
        f"- Input AnnData: `{args.input}`",
        f"- Program score source: `{score_source}`",
        "",
        "## Result tables",
        "- `results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv`",
        "- `results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv`",
        "- `results/Add_26/Fig_4/fig4b_domain_mapping_structural.tsv`",
        "- `results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv`",
        "- `results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv`",
        "- `results/Add_26/Fig_4/fig4def_spatial_labels.tsv`",
    ]
    report_file("Fig4_data_manifest.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    args = parse_args()
    ensure_dirs()

    adata = sc.read_h5ad(args.input)
    if args.domain_column not in adata.obs.columns:
        raise ValueError(f"`{args.domain_column}` was not found in AnnData obs.")

    score_df, score_source = load_program_scores(args, adata)
    score_df = score_df.loc[:, score_df.notna().any(axis=0)].copy()
    if score_df.empty:
        raise ValueError("Program score matrix is empty after removing all-NaN columns.")

    program_meta = build_program_metadata(
        score_df.columns,
        metadata_path=Path(args.program_metadata) if args.program_metadata else None,
    )
    score_df = score_df.loc[:, program_meta["program_id"].tolist()].copy()
    z_df = robust_zscore_frame(score_df)

    domain_series = adata.obs[args.domain_column].astype(str)
    coords = extract_spatial_coords(adata)

    full_table = build_domain_program_table(
        score_df=score_df,
        z_df=z_df,
        domain_series=domain_series,
        program_meta=program_meta,
        high_z_threshold=args.high_z_threshold,
    )
    top_table = full_table.loc[full_table["specificity_rank"] <= args.top_programs_per_domain].copy()

    domain_map = build_domain_mapping(
        full_table=full_table,
        top_table=top_table,
        coords=coords,
        domain_series=domain_series,
        manual_domain_map=args.manual_domain_map,
    )
    full_table, top_table = decorate_domain_program_tables(full_table=full_table, top_table=top_table, domain_map=domain_map)
    spatial_labels = build_spatial_label_table(coords=coords, domain_series=domain_series, domain_map=domain_map)
    workflow_meta = build_workflow_meta(
        args=args,
        adata=adata,
        score_source=score_source,
        program_meta=program_meta,
        domain_map=domain_map,
    )

    structural_map = domain_map[
        [
            "domain",
            "domain_numeric",
            "domain_display_id",
            "domain_order",
            "structural_group",
            "structural_group_order",
            "domain_rank_within_group",
            "n_spots",
            "spot_fraction",
            "domain_color",
            "structural_color",
            "x",
            "y",
            "top_program_display_id",
            "top_program_label_short",
        ]
    ].copy()

    write_tsv(workflow_meta, result_file("fig4a_crc_workflow_meta.tsv"))
    write_tsv(domain_map, result_file("fig4b_domain_mapping_full.tsv"))
    write_tsv(structural_map, result_file("fig4b_domain_mapping_structural.tsv"))
    write_tsv(top_table, result_file("fig4c_domain_program_top_table.tsv"))
    write_tsv(full_table, result_file("fig4c_domain_program_full_matrix.tsv"))
    write_tsv(spatial_labels, result_file("fig4def_spatial_labels.tsv"))

    write_tsv(program_meta, data_file("fig4_program_metadata.tsv"))
    write_manifest(args=args, score_source=score_source)


if __name__ == "__main__":
    main()
