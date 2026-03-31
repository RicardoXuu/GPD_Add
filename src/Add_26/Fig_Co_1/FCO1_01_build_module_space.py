#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - 运行方式：`python src/Add_26/Fig_Co_1/FCO1_01_build_module_space.py`
# - 依赖包：anndata, numpy, pandas, scipy
# - 主要输入：
#   - `data/human.GPD.umap/networks/*.modules.txt`
#   - `data/human.GPD.umap/Pannetwork.modules.txt`
#   - `data/human.GPD.umap/Pannetwork.programs.categories.txt`
#   - `data/human.GPD.umap/tissue.origins.txt`
#   - `data/human.GPD.umap/sample.origins.txt`
# - 主要输出：
#   - `results/Add_26/Fig_Co_1/fco1_module_space.h5ad`
#   - `results/Add_26/Fig_Co_1/fco1_module_space_obs.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_program_summary.tsv`
#   - `results/Add_26/Fig_Co_1/fco1_build_manifest.tsv`
#   - `reports/Add_26/Fig_Co_1/FCO1_build_manifest.md`

from __future__ import annotations

import argparse
from pathlib import Path

import anndata as ad
import numpy as np
import pandas as pd
from scipy import sparse

from fco1_common import (
    TOP100_PROGRAMS,
    broad_category_from_clean,
    build_summary_markdown,
    canonical_program_id,
    first_nonempty,
    normalize_category,
    parse_dominant_origin,
    program_short_id,
    report_file,
    result_file,
    source_file,
    write_tsv,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build the module-by-gene reference AnnData for Add_26 Figure Co 1.")
    parser.add_argument("--network-dir", default="data/human.GPD.umap/networks", help="Directory containing per-network module tables.")
    parser.add_argument("--assignment-table", default="data/human.GPD.umap/Pannetwork.modules.txt", help="Module -> program table.")
    parser.add_argument("--category-table", default="data/human.GPD.umap/Pannetwork.programs.categories.txt", help="Program category table.")
    parser.add_argument("--tissue-table", default="data/human.GPD.umap/tissue.origins.txt", help="Network -> tissue table.")
    parser.add_argument("--sample-table", default="data/human.GPD.umap/sample.origins.txt", help="Network -> dataset / collection / sample table.")
    parser.add_argument("--keep-top-rank", type=int, default=50, help="Keep only genes with rank <= this threshold per module.")
    parser.add_argument("--min-genes", type=int, default=15, help="Drop modules with fewer than this many kept genes.")
    return parser.parse_args()


def load_metadata(
    assignment_path: Path,
    category_path: Path,
    tissue_path: Path,
    sample_path: Path,
) -> tuple[dict[str, str], pd.DataFrame, dict[str, str], pd.DataFrame]:
    assignments = pd.read_csv(assignment_path, sep="\t", header=None, names=["cell_id", "program_id"])
    assignments["program_id"] = assignments["program_id"].map(canonical_program_id)
    assignment_map = dict(zip(assignments["cell_id"], assignments["program_id"]))

    categories = pd.read_csv(category_path, sep="\t")
    categories = categories.rename(columns=lambda col: col.strip())
    categories["program_id"] = categories["program_id"].map(canonical_program_id)
    categories["category_raw"] = categories["category"]
    categories["category_clean"] = categories["category_raw"].map(normalize_category)
    dominant_origin = categories["program_tissue_origin"].map(parse_dominant_origin)
    categories["dominant_program_tissue"] = dominant_origin.map(lambda item: item[0])
    categories["dominant_program_tissue_count"] = dominant_origin.map(lambda item: item[1])
    categories = categories.drop_duplicates(subset=["program_id"]).reset_index(drop=True)

    tissue_map = pd.read_csv(tissue_path, sep="\t", header=None, names=["network", "tissue"])
    tissue_lookup = dict(zip(tissue_map["network"], tissue_map["tissue"]))

    sample_df = pd.read_csv(sample_path, sep="\t")
    sample_df = sample_df.drop_duplicates(subset=["network"]).reset_index(drop=True)
    return assignment_map, categories, tissue_lookup, sample_df


def log_progress(stage: str, index: int, total: int, name: str, interval: int = 100) -> None:
    if index == 1 or index == total or index % interval == 0:
        print(f"[{stage}] {index}/{total} {name}")


def scan_kept_modules(network_dir: Path, keep_top_rank: int, min_genes: int) -> tuple[pd.DataFrame, list[Path], list[str], dict[str, int]]:
    files = sorted(network_dir.glob("*.modules.txt"))
    if not files:
        raise FileNotFoundError(f"No module tables found in {network_dir}")

    all_genes: set[str] = set()
    records: list[dict[str, object]] = []
    manifest = {
        "network_files": len(files),
        "modules_before_filter": 0,
        "modules_after_filter": 0,
        "modules_dropped_small": 0,
        "modules_dropped_empty_after_rank_cap": 0,
    }

    for file_index, path in enumerate(files, start=1):
        log_progress("scan", file_index, len(files), path.name)
        frame = pd.read_csv(path, sep="\t", usecols=["Gene", "Module", "Degree", "Rank"])
        frame["Gene"] = frame["Gene"].astype(str)
        frame["Module"] = frame["Module"].astype(str)
        full_counts = frame.groupby("Module")["Gene"].size().to_dict()
        manifest["modules_before_filter"] += len(full_counts)

        capped = frame.loc[frame["Rank"] <= keep_top_rank].copy() if keep_top_rank else frame.copy()
        grouped = {module_name: sub for module_name, sub in capped.groupby("Module", sort=False)}
        stem = path.name.split(".")[0]

        for module_name, full_gene_count in full_counts.items():
            subset = grouped.get(module_name)
            if subset is None or subset.empty:
                manifest["modules_dropped_empty_after_rank_cap"] += 1
                continue

            kept_gene_count = int(subset["Gene"].nunique())
            if kept_gene_count < min_genes:
                manifest["modules_dropped_small"] += 1
                continue

            cell_id = f"{stem}_{module_name}"
            all_genes.update(subset["Gene"].tolist())
            records.append(
                {
                    "cell_id": cell_id,
                    "input_file": path.name,
                    "network": stem,
                    "module": module_name,
                    "module_gene_count_full": int(full_gene_count),
                    "module_gene_count_used": kept_gene_count,
                }
            )

    manifest["modules_after_filter"] = len(records)
    module_obs = pd.DataFrame(records).sort_values(["network", "module"]).reset_index(drop=True)
    return module_obs, files, sorted(all_genes), manifest


def build_sparse_layers(
    module_obs: pd.DataFrame,
    files: list[Path],
    all_genes: list[str],
    keep_top_rank: int,
) -> tuple[sparse.csr_matrix, sparse.csr_matrix, sparse.csr_matrix]:
    row_lookup = {cell_id: idx for idx, cell_id in enumerate(module_obs["cell_id"])}
    gene_lookup = {gene: idx for idx, gene in enumerate(all_genes)}

    binary_rows: list[int] = []
    binary_cols: list[int] = []
    binary_vals: list[float] = []
    degree_rows: list[int] = []
    degree_cols: list[int] = []
    degree_vals: list[float] = []
    rank_rows: list[int] = []
    rank_cols: list[int] = []
    rank_vals: list[int] = []

    for file_index, path in enumerate(files, start=1):
        log_progress("matrix", file_index, len(files), path.name)
        frame = pd.read_csv(path, sep="\t", usecols=["Gene", "Module", "Degree", "Rank"])
        frame["Gene"] = frame["Gene"].astype(str)
        frame["Module"] = frame["Module"].astype(str)
        if keep_top_rank:
            frame = frame.loc[frame["Rank"] <= keep_top_rank].copy()
        stem = path.name.split(".")[0]

        for module_name, subset in frame.groupby("Module", sort=False):
            cell_id = f"{stem}_{module_name}"
            row_id = row_lookup.get(cell_id)
            if row_id is None:
                continue

            genes = subset["Gene"].tolist()
            cols = [gene_lookup[gene] for gene in genes]
            weights = subset["Degree"].astype(float).to_numpy()
            max_weight = float(np.max(weights)) if weights.size else 1.0
            scaled_weights = weights / max(max_weight, 1.0)
            ranks = subset["Rank"].astype(int).to_numpy()

            binary_rows.extend([row_id] * len(cols))
            binary_cols.extend(cols)
            binary_vals.extend([1.0] * len(cols))

            degree_rows.extend([row_id] * len(cols))
            degree_cols.extend(cols)
            degree_vals.extend(scaled_weights.tolist())

            rank_rows.extend([row_id] * len(cols))
            rank_cols.extend(cols)
            rank_vals.extend(ranks.tolist())

    shape = (len(module_obs), len(all_genes))
    binary = sparse.coo_matrix((binary_vals, (binary_rows, binary_cols)), shape=shape, dtype=np.float32).tocsr()
    degree = sparse.coo_matrix((degree_vals, (degree_rows, degree_cols)), shape=shape, dtype=np.float32).tocsr()
    rank = sparse.coo_matrix((rank_vals, (rank_rows, rank_cols)), shape=shape, dtype=np.int32).tocsr()
    return binary, degree, rank


def build_obs_table(
    module_obs: pd.DataFrame,
    assignment_map: dict[str, str],
    categories: pd.DataFrame,
    tissue_lookup: dict[str, str],
    sample_df: pd.DataFrame,
) -> pd.DataFrame:
    obs = module_obs.copy()
    obs["program_id"] = obs["cell_id"].map(assignment_map)
    obs["has_program_assignment"] = obs["program_id"].notna()
    obs["program_short_id"] = obs["program_id"].map(program_short_id)
    obs["is_top100_program"] = obs["program_id"].isin(TOP100_PROGRAMS)

    category_cols = [
        "program_id",
        "category_raw",
        "category_clean",
        "program_tissue_origin",
        "dominant_program_tissue",
        "dominant_program_tissue_count",
    ]
    obs = obs.merge(categories[category_cols], on="program_id", how="left")
    obs["category_clean"] = obs["category_clean"].fillna("Unresolved")
    obs["broad_category"] = [
        broad_category_from_clean(clean, has_assignment)
        for clean, has_assignment in zip(obs["category_clean"], obs["has_program_assignment"], strict=False)
    ]
    obs["assignment_status"] = np.where(obs["has_program_assignment"], "Assigned", "Unassigned / excluded")
    obs["tissue"] = obs["network"].map(tissue_lookup)
    obs["dataset"] = obs["network"].map(dict(zip(sample_df["network"], sample_df["dataset"])))
    obs["collection"] = obs["network"].map(dict(zip(sample_df["network"], sample_df["collection"])))
    obs["sample_id"] = obs["network"].map(dict(zip(sample_df["network"], sample_df["sample_id"])))
    obs["cell_id"] = obs["cell_id"].astype(str)
    obs = obs.set_index("cell_id", drop=False)

    assigned = obs.loc[obs["has_program_assignment"]].copy()
    program_module_count = assigned["program_id"].value_counts().to_dict()
    obs["program_module_count"] = obs["program_id"].map(program_module_count).fillna(0).astype(int)
    return obs


def build_program_summary(obs: pd.DataFrame) -> pd.DataFrame:
    assigned = obs.loc[obs["has_program_assignment"]].copy()
    summary = (
        assigned.groupby("program_id", as_index=False)
        .agg(
            program_short_id=("program_short_id", lambda values: first_nonempty(values, "NA")),
            category_clean=("category_clean", lambda values: first_nonempty(values, "Unresolved")),
            broad_category=("broad_category", lambda values: first_nonempty(values, "Unresolved")),
            dominant_program_tissue=("dominant_program_tissue", lambda values: first_nonempty(values, "")),
            dominant_program_tissue_count=("dominant_program_tissue_count", "max"),
            n_modules=("program_id", "size"),
            n_networks=("network", "nunique"),
            n_collections=("collection", "nunique"),
            n_tissues=("tissue", "nunique"),
        )
        .sort_values(["n_modules", "program_id"], ascending=[False, True])
        .reset_index(drop=True)
    )
    summary["is_top100_program"] = summary["program_id"].isin(TOP100_PROGRAMS)
    return summary


def build_manifest_frame(obs: pd.DataFrame, manifest: dict[str, int], all_genes: list[str]) -> pd.DataFrame:
    records = [
        {"metric": "network_files", "value": manifest["network_files"]},
        {"metric": "modules_before_filter", "value": manifest["modules_before_filter"]},
        {"metric": "modules_after_filter", "value": manifest["modules_after_filter"]},
        {"metric": "modules_dropped_small", "value": manifest["modules_dropped_small"]},
        {"metric": "modules_dropped_empty_after_rank_cap", "value": manifest["modules_dropped_empty_after_rank_cap"]},
        {"metric": "genes_after_rank_cap", "value": len(all_genes)},
        {"metric": "assigned_modules", "value": int(obs["has_program_assignment"].sum())},
        {"metric": "unassigned_modules", "value": int((~obs["has_program_assignment"]).sum())},
        {"metric": "assigned_programs", "value": int(obs.loc[obs["has_program_assignment"], "program_id"].nunique())},
        {"metric": "top100_assigned_modules", "value": int(obs["is_top100_program"].sum())},
        {"metric": "endothelial_modules", "value": int((obs["category_clean"] == "endothelial").sum())},
        {"metric": "gut_modules", "value": int((obs["tissue"] == "gut").sum())},
    ]
    return pd.DataFrame(records)


def main() -> None:
    args = parse_args()
    network_dir = Path(args.network_dir)
    assignment_path = Path(args.assignment_table)
    category_path = Path(args.category_table)
    tissue_path = Path(args.tissue_table)
    sample_path = Path(args.sample_table)

    assignment_map, categories, tissue_lookup, sample_df = load_metadata(
        assignment_path=assignment_path,
        category_path=category_path,
        tissue_path=tissue_path,
        sample_path=sample_path,
    )

    module_obs, files, all_genes, manifest = scan_kept_modules(
        network_dir=network_dir,
        keep_top_rank=args.keep_top_rank,
        min_genes=args.min_genes,
    )
    binary, degree, rank = build_sparse_layers(module_obs, files, all_genes, args.keep_top_rank)

    obs = build_obs_table(module_obs, assignment_map, categories, tissue_lookup, sample_df)
    var = pd.DataFrame(index=all_genes)
    var["gene_id"] = var.index
    var["module_count"] = np.asarray(binary.sum(axis=0)).ravel().astype(int)

    adata = ad.AnnData(X=binary, obs=obs, var=var)
    adata.layers["degree"] = degree
    adata.layers["rank"] = rank
    adata.uns["fco1_build_params"] = {
        "keep_top_rank": int(args.keep_top_rank),
        "min_genes": int(args.min_genes),
        "representation": "binary_top_rank_genes",
        "degree_layer": "scaled_within_module_degree",
    }

    manifest_frame = build_manifest_frame(obs, manifest, all_genes)
    program_summary = build_program_summary(obs)

    h5ad_path = result_file("fco1_module_space.h5ad")
    obs_path = result_file("fco1_module_space_obs.tsv")
    program_summary_path = result_file("fco1_program_summary.tsv")
    manifest_path = result_file("fco1_build_manifest.tsv")

    print(f"[write] {h5ad_path}")
    adata.write_h5ad(h5ad_path)
    write_tsv(obs.reset_index(drop=True), obs_path)
    write_tsv(program_summary, program_summary_path)
    write_tsv(manifest_frame, manifest_path)

    report_lines = [
        "- Built a retained module-by-gene reference object from `data/human.GPD.umap/networks/*.modules.txt`.",
        f"- Rank cap used for downstream structure analysis: `Rank <= {args.keep_top_rank}`.",
        f"- Module minimum gene threshold after rank cap: `{args.min_genes}`.",
        f"- Kept modules: `{manifest['modules_after_filter']}` / `{manifest['modules_before_filter']}`.",
        f"- Assigned modules: `{int(obs['has_program_assignment'].sum())}`.",
        f"- Unassigned retained modules: `{int((~obs['has_program_assignment']).sum())}`.",
        f"- Unique genes after rank cap: `{len(all_genes)}`.",
        f"- Top100 assigned modules: `{int(obs['is_top100_program'].sum())}`.",
        f"- Endothelial modules: `{int((obs['category_clean'] == 'endothelial').sum())}`.",
        f"- Gut modules: `{int((obs['tissue'] == 'gut').sum())}`.",
        "",
        "Outputs:",
        f"- `{h5ad_path.relative_to(h5ad_path.parents[3])}`",
        f"- `{obs_path.relative_to(obs_path.parents[3])}`",
        f"- `{program_summary_path.relative_to(program_summary_path.parents[3])}`",
        f"- `{manifest_path.relative_to(manifest_path.parents[3])}`",
    ]
    report_path = report_file("FCO1_build_manifest.md")
    report_path.write_text(build_summary_markdown("FCO1 Build Manifest", report_lines), encoding="utf-8")
    print(f"[done] wrote {report_path}")


if __name__ == "__main__":
    main()
