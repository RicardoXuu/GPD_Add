#!/usr/bin/env python3
# Environment:
# - Run from repository root: `Fig_Plot`
# - Python >= 3.10
# - Packages: pandas, openpyxl
# Inputs:
# - `data/Human.GPD.xlsx`
# - `data/census_human/Pannetwork.modules.txt`
# - `data/census_human/Pannetwork.programs.txt`
# - `data/census_human/gep.gene.annotation.txt`
# Outputs:
# - `data/Add_26/Fig_6/browser_db/catalog/*`
# - `data/Add_26/Fig_6/browser_db/payload/browser_payload.json`
# - `data/Add_26/Fig_6/browser_db/annotations/*`
# - `reports/Add_26/Fig_6/program_browser/*`
# - `reports/Add_26/Fig_6/program_browser_bundle/*`

from __future__ import annotations

import json
import re
import shutil
from datetime import datetime
from pathlib import Path

import pandas as pd

from f6_annotation_common import (
    ANNOTATION_SCHEMA_VERSION,
    PROVIDER_CATALOG,
    load_annotation_store,
    write_provider_catalog,
)


ROOT = Path(__file__).resolve().parents[3]

PATHS = {
    "program_book": ROOT / "data" / "Human.GPD.xlsx",
    "module_map": ROOT / "data" / "census_human" / "Pannetwork.modules.txt",
    "program_members": ROOT / "data" / "census_human" / "Pannetwork.programs.txt",
    "module_members": ROOT / "data" / "census_human" / "gep.gene.annotation.txt",
    "data_dir": ROOT / "data" / "Add_26" / "Fig_6",
    "browser_db_dir": ROOT / "data" / "Add_26" / "Fig_6" / "browser_db",
    "catalog_dir": ROOT / "data" / "Add_26" / "Fig_6" / "browser_db" / "catalog",
    "payload_dir": ROOT / "data" / "Add_26" / "Fig_6" / "browser_db" / "payload",
    "payload_program_detail_dir": ROOT / "data" / "Add_26" / "Fig_6" / "browser_db" / "payload" / "program_details",
    "annotation_dir": ROOT / "data" / "Add_26" / "Fig_6" / "browser_db" / "annotations",
    "result_dir": ROOT / "results" / "Add_26" / "Fig_6",
    "figure_dir": ROOT / "figures" / "Add_26" / "Fig_6",
    "report_dir": ROOT / "reports" / "Add_26" / "Fig_6",
    "ui_src_dir": ROOT / "src" / "Add_26" / "Fig_6" / "browser",
    "ui_out_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser",
    "ui_assets_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser" / "assets",
    "ui_program_detail_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser" / "assets" / "program_details",
    "bundle_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser_bundle",
    "bundle_site_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser_bundle" / "site",
    "bundle_site_assets_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser_bundle" / "site" / "assets",
    "bundle_site_program_detail_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser_bundle" / "site" / "assets" / "program_details",
    "bundle_server_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "program_browser_bundle" / "server",
}

TOP_PROGRAM_GENES = 12
TOP_MODULE_GENES = 8
TOP_TISSUES = 10
ANNOTATION_BATCH_LIMIT = 100

ORGAN_COLORS = {
    "brain": "#2c6aa8",
    "eye": "#2aa0b8",
    "skin": "#cf7a34",
    "heart": "#af4e3f",
    "thymus": "#9884c0",
    "breast": "#d86d88",
    "liver": "#7d61a8",
    "lung": "#63a86a",
    "kidney": "#4c8f4c",
    "spleen": "#d88f84",
    "gut": "#8a634d",
    "pancreas": "#d48c2a",
    "reproduction": "#cf8199",
    "lymph node": "#94a33b",
    "adipose": "#d6a86a",
    "muscle": "#88a9cf",
    "blood": "#b54444",
    "bone marrow": "#b88f7b",
    "other": "#b7b8b3",
    "mix": "#9d9f98",
    "unknown": "#b7b8b3",
}


def ensure_dirs() -> None:
    for key in (
        "data_dir",
        "browser_db_dir",
        "catalog_dir",
        "payload_dir",
        "payload_program_detail_dir",
        "annotation_dir",
        "result_dir",
        "figure_dir",
        "report_dir",
        "ui_out_dir",
        "ui_assets_dir",
        "ui_program_detail_dir",
        "bundle_dir",
        "bundle_site_dir",
        "bundle_site_assets_dir",
        "bundle_site_program_detail_dir",
        "bundle_server_dir",
    ):
        Path(PATHS[key]).mkdir(parents=True, exist_ok=True)


def clean_text(value: object) -> str:
    if pd.isna(value):
        return ""
    return re.sub(r"\s+", " ", str(value)).strip()


def display_program_id(program_id: str) -> str:
    match = re.search(r"(\d+)", str(program_id))
    if not match:
        return str(program_id)
    return f"M{int(match.group(1)):04d}"


def parse_ranked_hubs(value: object, limit: int = TOP_MODULE_GENES) -> list[str]:
    text = clean_text(value)
    if not text:
        return []

    hubs: list[str] = []
    for token in text.split():
        gene = re.sub(r"-\d+$", "", token).strip()
        if gene and gene != "-" and gene not in hubs:
            hubs.append(gene)
        if len(hubs) >= limit:
            break
    return hubs


def parse_gene_csv(value: object, limit: int = TOP_PROGRAM_GENES) -> list[str]:
    text = clean_text(value)
    if not text:
        return []

    genes: list[str] = []
    for token in text.split(","):
        gene = clean_text(token)
        if gene and gene != "-" and gene not in genes:
            genes.append(gene)
        if len(genes) >= limit:
            break
    return genes


def parse_tissue_counts(value: object, limit: int = TOP_TISSUES) -> list[dict[str, int | str]]:
    text = clean_text(value)
    if not text:
        return []

    tissues: list[dict[str, int | str]] = []
    for name, count in re.findall(r"([^()]+)\((\d+)\)", text):
        tissue = clean_text(name)
        if not tissue:
            continue
        tissues.append({"tissue": tissue, "count": int(count), "color": tissue_color(tissue)})
        if len(tissues) >= limit:
            break
    return tissues


def classify_cell_type(annotation: object, category: object) -> str:
    text = " ".join([clean_text(annotation), clean_text(category)]).lower()

    if not text:
        return "Other / unannotated"
    if re.search(r"b cell|plasma|plasmablast", text):
        return "B / plasma"
    if re.search(r"t cell|t/nk|cd4|cd8|nk|treg", text):
        return "T / NK"
    if re.search(r"microglia|myeloid|monocyte|macrophage|dendritic|dc\b|antigen", text):
        return "Myeloid / microglia"
    if re.search(r"endothelial|\bec\b", text):
        return "Endothelial"
    if re.search(r"epithelial|enterocyte|club|alveolar|secretory", text):
        return "Epithelial"
    if re.search(r"stromal|fibro|pericyte|smooth muscle|mesench|mural|vlmc", text):
        return "Stromal"
    if re.search(r"eryth|megakaryo|platelet", text):
        return "Erythroid / megakaryocyte"
    if re.search(r"astro|oligodend|opc|glia", text):
        return "Glia"
    if re.search(r"neuron", text):
        return "Neuron"
    if re.search(r"translation|ribosome|cell cycle|interferon|ifn|stress|ieg", text):
        return "Shared / state"
    return "Other / unannotated"


def list_unique_symbols(values: pd.Series, limit: int | None = None) -> list[str]:
    seen: list[str] = []
    for value in values:
        gene = clean_text(value)
        if not gene or gene == "-" or gene == "nan":
            continue
        if gene not in seen:
            seen.append(gene)
        if limit is not None and len(seen) >= limit:
            break
    return seen


def tissue_color(tissue: str) -> str:
    label = clean_text(tissue).lower()
    return ORGAN_COLORS.get(label, ORGAN_COLORS["other"])


def load_program_summary() -> pd.DataFrame:
    summary = pd.read_excel(PATHS["program_book"], sheet_name="Pannetwork.programs.summary")
    summary = summary.loc[:, [
        "Program",
        "Annotation_final",
        "Category_final",
        "Rare",
        "Note",
        "ModuleCount",
        "NetworkCount",
        "Size",
        "Hubs",
        "Genes",
        "Tissues(>1)",
    ]].copy()

    summary.columns = [
        "program_id",
        "annotation",
        "category",
        "rare",
        "note",
        "module_count",
        "network_count",
        "program_size",
        "hubs_raw",
        "genes_raw",
        "tissues_raw",
    ]

    summary["program_id"] = summary["program_id"].astype(str)
    summary["display_program_id"] = summary["program_id"].map(display_program_id)
    summary["annotation"] = summary["annotation"].map(clean_text)
    summary["category"] = summary["category"].map(clean_text).replace("", "Unassigned")
    summary["note"] = summary["note"].map(clean_text)
    summary["rare"] = summary["rare"].fillna("").astype(str).str.strip().ne("")
    summary["module_count"] = pd.to_numeric(summary["module_count"], errors="coerce").fillna(0).astype(int)
    summary["network_count"] = pd.to_numeric(summary["network_count"], errors="coerce").fillna(0).astype(int)
    summary["program_size"] = pd.to_numeric(summary["program_size"], errors="coerce").fillna(0).astype(int)
    summary["top_hubs"] = summary["hubs_raw"].map(parse_ranked_hubs)
    summary["fallback_genes"] = summary["genes_raw"].map(parse_gene_csv)
    summary["top_tissues"] = summary["tissues_raw"].map(parse_tissue_counts)
    summary["cell_type_group"] = summary.apply(
        lambda row: classify_cell_type(row["annotation"], row["category"]),
        axis=1,
    )
    return summary


def load_dataset_meta() -> pd.DataFrame:
    dataset_meta = pd.read_excel(PATHS["program_book"], sheet_name="summary_samples")
    dataset_meta = dataset_meta.loc[:, [
        "order",
        "dataset_id",
        "tissue_taq",
        "disease",
        "metadata_title",
        "metadata_collection",
        "Publication",
    ]].copy()

    dataset_meta.columns = [
        "dataset_key",
        "cxg_dataset_id",
        "tissue",
        "disease",
        "dataset_title",
        "collection_url",
        "publication",
    ]

    dataset_meta["dataset_key"] = dataset_meta["dataset_key"].astype(str)
    for col in ("tissue", "disease", "dataset_title", "collection_url", "publication", "cxg_dataset_id"):
        dataset_meta[col] = dataset_meta[col].map(clean_text)

    return dataset_meta.drop_duplicates("dataset_key")


def load_module_map() -> pd.DataFrame:
    module_map = pd.read_csv(
        PATHS["module_map"],
        sep="\t",
        header=None,
        names=["module_id", "program_id"],
        dtype=str,
    )
    module_map["dataset_key"] = module_map["module_id"].str.split("_").str[0]
    return module_map.drop_duplicates()


def load_program_gene_members() -> tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    program_gene = pd.read_csv(
        PATHS["program_members"],
        sep="\t",
        usecols=["Group", "Symbol", "Rank", "SampleNum", "Degree"],
        dtype={"Group": str, "Symbol": str},
    ).rename(
        columns={
            "Group": "program_id",
            "Symbol": "symbol",
            "Rank": "rank",
            "SampleNum": "sample_num",
            "Degree": "degree",
        }
    )

    program_gene["program_id"] = program_gene["program_id"].astype(str)
    program_gene["symbol"] = program_gene["symbol"].map(clean_text)
    for column in ("rank", "sample_num", "degree"):
        program_gene[column] = pd.to_numeric(program_gene[column], errors="coerce")

    program_gene = program_gene.loc[
        program_gene["symbol"].ne("")
        & program_gene["symbol"].ne("-")
        & program_gene["rank"].notna(),
        :
    ].copy()
    program_gene.sort_values(
        ["program_id", "rank", "sample_num", "degree", "symbol"],
        ascending=[True, True, False, False, True],
        inplace=True,
    )

    program_gene["sample_num"] = program_gene["sample_num"].fillna(0).astype(int)
    program_gene["degree"] = program_gene["degree"].fillna(0).astype(int)
    sample_max = program_gene.groupby("program_id")["sample_num"].transform("max").replace(0, pd.NA)
    degree_max = program_gene.groupby("program_id")["degree"].transform("max").replace(0, pd.NA)
    program_gene["sample_weight_norm"] = (
        program_gene["sample_num"].astype(float).div(sample_max).fillna(0.0).round(4)
    )
    program_gene["degree_weight_norm"] = (
        program_gene["degree"].astype(float).div(degree_max).fillna(0.0).round(4)
    )
    program_gene["combined_weight"] = (
        (0.75 * program_gene["sample_weight_norm"]) + (0.25 * program_gene["degree_weight_norm"])
    ).round(4)

    top_genes = (
        program_gene.loc[program_gene["rank"] <= TOP_PROGRAM_GENES, :]
        .groupby("program_id", sort=False)["symbol"]
        .apply(lambda values: list_unique_symbols(values, TOP_PROGRAM_GENES))
        .reset_index(name="top_program_genes")
    )

    gene_index = (
        program_gene.loc[:, ["symbol", "program_id", "rank"]]
        .sort_values(["symbol", "rank", "program_id"])
        .drop_duplicates(["symbol", "program_id"])
        .groupby("symbol", sort=True)["program_id"]
        .apply(list)
        .reset_index(name="program_ids")
    )
    gene_index["program_count"] = gene_index["program_ids"].map(len)

    full_profile = (
        program_gene.loc[:, [
            "program_id",
            "symbol",
            "rank",
            "sample_num",
            "degree",
        ]]
        .sort_values(["program_id", "rank", "sample_num", "degree"], ascending=[True, True, False, False])
        .groupby("program_id", sort=False)
        .apply(
            lambda frame: [
                {
                    "symbol": row.symbol,
                    "rank": int(row.rank),
                    "sample_num": int(row.sample_num),
                    "degree": int(row.degree),
                }
                for row in frame.itertuples(index=False)
            ]
        )
        .reset_index(name="gene_frequency_profile")
    )

    gene_weights_export = program_gene.loc[:, [
        "program_id",
        "symbol",
        "rank",
        "sample_num",
        "degree",
        "sample_weight_norm",
        "degree_weight_norm",
        "combined_weight",
    ]].copy()
    gene_weights_export["sample_weight_norm"] = gene_weights_export["sample_weight_norm"].round(4)
    gene_weights_export["degree_weight_norm"] = gene_weights_export["degree_weight_norm"].round(4)
    gene_weights_export["combined_weight"] = gene_weights_export["combined_weight"].round(4)

    return top_genes, gene_index, full_profile, gene_weights_export


def load_module_catalog(module_ids: set[str]) -> pd.DataFrame:
    filtered_chunks: list[pd.DataFrame] = []
    usecols = ["Dataset", "ModuleID", "Symbol", "Size", "Rank"]

    for chunk in pd.read_csv(
        PATHS["module_members"],
        sep="\t",
        usecols=usecols,
        dtype={"Dataset": str, "ModuleID": str, "Symbol": str},
        chunksize=500_000,
    ):
        chunk = chunk.loc[chunk["ModuleID"].isin(module_ids), :].copy()
        if chunk.empty:
            continue
        chunk["Rank"] = pd.to_numeric(chunk["Rank"], errors="coerce")
        chunk = chunk.loc[chunk["Rank"].notna(), :].copy()
        if chunk.empty:
            continue
        filtered_chunks.append(chunk)

    module_members = pd.concat(filtered_chunks, ignore_index=True)
    module_members = module_members.rename(
        columns={
            "Dataset": "dataset_key",
            "ModuleID": "module_id",
            "Symbol": "symbol",
            "Size": "module_size",
            "Rank": "rank",
        }
    )
    module_members["symbol"] = module_members["symbol"].map(clean_text)
    module_members["module_size"] = pd.to_numeric(module_members["module_size"], errors="coerce").fillna(0).astype(int)
    module_members.sort_values(["module_id", "rank", "symbol"], inplace=True)

    module_catalog = (
        module_members.groupby(["module_id", "dataset_key", "module_size"], sort=False)["symbol"]
        .apply(list_unique_symbols)
        .reset_index(name="all_genes")
    )
    module_catalog["top_genes"] = module_catalog["all_genes"].map(lambda values: values[:TOP_MODULE_GENES])
    return module_catalog


def build_tissue_distribution(module_catalog: pd.DataFrame) -> pd.DataFrame:
    distribution = (
        module_catalog.loc[:, ["program_id", "tissue", "module_id"]]
        .copy()
        .assign(tissue=lambda df: df["tissue"].map(clean_text).replace("", "Unknown"))
        .groupby(["program_id", "tissue"], sort=False)
        .agg(module_count=("module_id", "nunique"))
        .reset_index()
    )
    total_modules = distribution.groupby("program_id")["module_count"].transform("sum").replace(0, pd.NA)
    distribution["fraction"] = distribution["module_count"].astype(float).div(total_modules).fillna(0.0).round(4)
    distribution["color"] = distribution["tissue"].map(tissue_color)
    distribution.sort_values(
        ["program_id", "module_count", "tissue"],
        ascending=[True, False, True],
        inplace=True,
    )

    return (
        distribution.groupby("program_id", sort=False)
        .apply(
            lambda frame: [
                {
                    "tissue": row.tissue,
                    "count": int(row.module_count),
                    "fraction": float(row.fraction),
                    "color": row.color,
                }
                for row in frame.head(TOP_TISSUES).itertuples(index=False)
            ]
        )
        .reset_index(name="tissue_distribution")
    )


def build_annotation_targets(program_catalog: pd.DataFrame, annotation_store: dict) -> pd.DataFrame:
    annotated_ids = {
        record.get("program_id")
        for record in annotation_store.get("records", [])
        if record.get("program_id")
    }
    targets = (
        program_catalog.loc[:, ["program_id", "display_program_id", "annotation", "category", "cell_type_group"]]
        .drop_duplicates()
        .sort_values("program_id")
        .head(ANNOTATION_BATCH_LIMIT)
        .copy()
    )
    targets["status"] = targets["program_id"].map(
        lambda value: "annotated" if value in annotated_ids else "pending"
    )
    return targets.loc[:, [
        "program_id",
        "display_program_id",
        "status",
        "annotation",
        "category",
        "cell_type_group",
    ]]


def build_payload(
    program_catalog: pd.DataFrame,
    module_catalog: pd.DataFrame,
    dataset_meta: pd.DataFrame,
    gene_index: pd.DataFrame,
    celltype_summary: pd.DataFrame,
    annotation_store: dict,
    annotation_targets: pd.DataFrame,
) -> dict:
    dataset_records = [
        {
            "dataset_key": row.dataset_key,
            "cxg_dataset_id": row.cxg_dataset_id,
            "tissue": row.tissue,
            "disease": row.disease,
            "dataset_title": row.dataset_title,
            "collection_url": row.collection_url,
            "publication": row.publication,
        }
        for row in dataset_meta.itertuples(index=False)
    ]

    program_records = []
    for row in program_catalog.itertuples(index=False):
        program_records.append(
            {
                "program_id": row.program_id,
                "display_program_id": row.display_program_id,
                "annotation": row.annotation,
                "category": row.category,
                "cell_type_group": row.cell_type_group,
                "note": row.note,
                "rare": bool(row.rare),
                "module_count": int(row.module_count),
                "network_count": int(row.network_count),
                "program_size": int(row.program_size),
                "top_hubs": list(row.top_hubs),
                "top_genes": list(row.top_program_genes),
                "top_tissues": list(row.top_tissues),
                "gene_frequency_profile": list(row.gene_frequency_profile),
                "tissue_distribution": list(row.tissue_distribution),
            }
        )

    module_records = []
    for row in module_catalog.itertuples(index=False):
        module_records.append(
            {
                "module_id": row.module_id,
                "program_id": row.program_id,
                "dataset_key": row.dataset_key,
                "module_size": int(row.module_size),
                "top_genes": list(row.top_genes),
                "tissue": row.tissue,
                "disease": row.disease,
                "cell_type_group": row.cell_type_group,
            }
        )

    gene_index_map = {
        row.symbol: row.program_ids
        for row in gene_index.itertuples(index=False)
    }

    safe_annotations = {}
    for record in annotation_store.get("records", []):
        program_id = record.get("program_id")
        if not program_id:
            continue
        safe_annotations[program_id] = {
            "program_id": program_id,
            "provider": record.get("provider", ""),
            "provider_label": record.get("provider_label", ""),
            "model": record.get("model", ""),
            "generated_at": record.get("generated_at", ""),
            "confidence_level": record.get("confidence_level", ""),
            "quality_score": int(record.get("quality_score", 0) or 0),
            "quality_band": record.get("quality_band", ""),
            "program_mode": record.get("program_mode", ""),
            "pipeline_trace": record.get("pipeline_trace", {}),
            "structured": record.get("structured", {}),
            "markdown": record.get("markdown", ""),
        }

    stats = {
        "programs": int(program_catalog["program_id"].nunique()),
        "modules": int(module_catalog["module_id"].nunique()),
        "searchable_genes": int(gene_index["symbol"].nunique()),
        "datasets": int(dataset_meta["dataset_key"].nunique()),
        "tissues": int(dataset_meta["tissue"].replace("", pd.NA).dropna().nunique()),
        "stored_annotations": int(len(safe_annotations)),
    }

    provider_runtime = {
        "schema_version": ANNOTATION_SCHEMA_VERSION,
        "live_api_path": "/api/annotate",
        "default_provider": "openai",
        "providers": PROVIDER_CATALOG,
        "pipeline_version": ANNOTATION_SCHEMA_VERSION,
        "annotation_batch_target_count": int(annotation_targets["program_id"].nunique()),
    }

    return {
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "program_detail_asset_dir": "assets/program_details",
        "stats": stats,
        "celltype_summary": celltype_summary.to_dict(orient="records"),
        "datasets": dataset_records,
        "programs": program_records,
        "modules": module_records,
        "gene_index": gene_index_map,
        "annotations": safe_annotations,
        "annotation_batch": annotation_targets.to_dict(orient="records"),
        "annotation_runtime": provider_runtime,
    }


def write_tsv(df: pd.DataFrame, path: Path) -> None:
    df.to_csv(path, sep="\t", index=False)


def write_summary_report(
    payload: dict,
    program_catalog: pd.DataFrame,
    module_catalog: pd.DataFrame,
    annotation_targets: pd.DataFrame,
) -> None:
    top_celltypes = (
        program_catalog.groupby("cell_type_group")
        .agg(programs=("program_id", "nunique"), modules=("module_count", "sum"))
        .sort_values(["programs", "modules"], ascending=[False, False])
        .head(8)
        .reset_index()
    )

    top_tissues = (
        module_catalog.groupby("tissue")
        .agg(modules=("module_id", "nunique"))
        .sort_values("modules", ascending=False)
        .head(8)
        .reset_index()
    )

    report_lines = [
        "# Program Browser Data Summary",
        "",
        f"- Generated at: `{payload['generated_at']}`",
        f"- Programs: `{payload['stats']['programs']}`",
        f"- Modules: `{payload['stats']['modules']}`",
        f"- Searchable genes: `{payload['stats']['searchable_genes']}`",
        f"- Datasets: `{payload['stats']['datasets']}`",
        f"- Tissues: `{payload['stats']['tissues']}`",
        f"- Stored annotations: `{payload['stats']['stored_annotations']}`",
        f"- Batch annotation targets prepared: `{annotation_targets['program_id'].nunique()}` (`M0001` to `M0100` if present)",
        "",
        "## Top cell-type groups",
        "",
    ]

    for row in top_celltypes.itertuples(index=False):
        report_lines.append(
            f"- `{row.cell_type_group}`: programs=`{int(row.programs)}`, modules=`{int(row.modules)}`"
        )

    report_lines.extend(["", "## Top tissues by module count", ""])

    for row in top_tissues.itertuples(index=False):
        tissue_label = row.tissue if clean_text(row.tissue) else "Unknown"
        report_lines.append(f"- `{tissue_label}`: modules=`{int(row.modules)}`")

    report_lines.extend([
        "",
        "## Notes",
        "",
        "- The browser now uses the dedicated `data/Add_26/Fig_6/browser_db/` directory rather than mixing generated browser tables into the figure root.",
        "- Program search is designed around canonical four-digit IDs such as `M0001`.",
        "- Program-level visualization data now includes weighted top genes and module tissue distributions for browser-side SVG rendering.",
        "- Stored annotations are optional overlays; live interpretation now returns both structured JSON and markdown generated from the same multi-stage pipeline.",
    ])

    (PATHS["report_dir"] / "fig6_data_summary.md").write_text(
        "\n".join(report_lines) + "\n",
        encoding="utf-8",
    )


def copy_ui_assets() -> None:
    output_pairs = [
        (PATHS["ui_out_dir"], PATHS["ui_assets_dir"]),
        (PATHS["bundle_site_dir"], PATHS["bundle_site_assets_dir"]),
    ]

    for site_dir, assets_dir in output_pairs:
        site_dir.mkdir(parents=True, exist_ok=True)
        assets_dir.mkdir(parents=True, exist_ok=True)
        for filename in ("index.html", "app.css", "app.js"):
            shutil.copy2(PATHS["ui_src_dir"] / filename, site_dir / filename)

    for script_name in ("F6_02_generate_program_annotations.py", "F6_03_annotation_service.py", "f6_annotation_common.py"):
        source_path = ROOT / "src" / "Add_26" / "Fig_6" / script_name
        if source_path.exists():
            shutil.copy2(source_path, PATHS["bundle_server_dir"] / script_name)

    readme_lines = [
        "# Program Browser Bundle",
        "",
        "## Static site",
        "",
        "- Open `site/index.html` directly for the packaged browser preview.",
        "- `site/assets/data.js` contains the bundled payload generated from `data/Add_26/Fig_6/browser_db/`.",
        "",
        "## Live annotation backend",
        "",
        "- `server/F6_03_annotation_service.py` exposes `/api/annotate` for user-supplied API keys.",
        "- Responses include a structured interpretation object and a synchronized markdown rendering.",
        "- Stored annotation records live under `data/Add_26/Fig_6/browser_db/annotations/`.",
    ]
    (PATHS["bundle_dir"] / "README.md").write_text("\n".join(readme_lines) + "\n", encoding="utf-8")
    (PATHS["ui_out_dir"] / "README.md").write_text(
        "\n".join(
            [
                "# Program Browser",
                "",
                "- Open `index.html` directly in a browser for the static preview.",
                "- Live API-based annotations require the local backend in `src/Add_26/Fig_6/F6_03_annotation_service.py`.",
                "- Stored and live interpretations expose structured verdict, evidence, validation, and raw markdown sections.",
                "- Generated browser data is staged under `data/Add_26/Fig_6/browser_db/`.",
            ]
        )
        + "\n",
        encoding="utf-8",
    )


def write_program_detail_assets(program_catalog: pd.DataFrame, module_catalog: pd.DataFrame) -> None:
    modules_by_program: dict[str, dict[str, dict[str, list[dict[str, int | str]]]]] = {}

    for row in module_catalog.loc[:, ["program_id", "module_id", "all_genes"]].itertuples(index=False):
        module_genes = [
            {
                "symbol": gene,
                "rank": index + 1,
            }
            for index, gene in enumerate(row.all_genes)
        ]
        modules_by_program.setdefault(row.program_id, {})[row.module_id] = {
            "genes": module_genes,
        }

    for program_id in program_catalog["program_id"].astype(str).tolist():
        detail_payload = {
            "program_id": program_id,
            "modules": modules_by_program.get(program_id, {}),
        }
        detail_json = json.dumps(detail_payload, ensure_ascii=True, separators=(",", ":"))

        (PATHS["payload_program_detail_dir"] / f"{program_id}.json").write_text(
            detail_json,
            encoding="utf-8",
        )

        detail_js = (
            "window.GPD_BROWSER_PROGRAM_DETAILS = window.GPD_BROWSER_PROGRAM_DETAILS || {};\n"
            f'window.GPD_BROWSER_PROGRAM_DETAILS["{program_id}"] = {detail_json};\n'
        )

        (PATHS["ui_program_detail_dir"] / f"{program_id}.js").write_text(detail_js, encoding="utf-8")
        (PATHS["bundle_site_program_detail_dir"] / f"{program_id}.js").write_text(detail_js, encoding="utf-8")


def main() -> None:
    ensure_dirs()

    program_summary = load_program_summary()
    dataset_meta = load_dataset_meta()
    module_map = load_module_map()
    top_program_genes, gene_index, visual_profile, gene_weights_export = load_program_gene_members()
    module_catalog = load_module_catalog(set(module_map["module_id"].astype(str)))

    program_catalog = (
        program_summary.merge(top_program_genes, on="program_id", how="left")
        .merge(visual_profile, on="program_id", how="left")
    )
    program_catalog["top_program_genes"] = program_catalog["top_program_genes"].apply(
        lambda value: value if isinstance(value, list) and value else []
    )
    program_catalog["gene_frequency_profile"] = program_catalog["gene_frequency_profile"].apply(
        lambda value: value if isinstance(value, list) and value else []
    )
    fallback_mask = program_catalog["top_program_genes"].map(len).eq(0)
    program_catalog.loc[fallback_mask, "top_program_genes"] = program_catalog.loc[fallback_mask, "fallback_genes"]

    module_catalog = (
        module_catalog.merge(module_map.loc[:, ["module_id", "program_id"]], on="module_id", how="left")
        .loc[lambda df: df["program_id"].notna(), :]
        .merge(dataset_meta, on="dataset_key", how="left")
        .merge(
            program_catalog.loc[:, [
                "program_id",
                "display_program_id",
                "annotation",
                "category",
                "cell_type_group",
            ]],
            on="program_id",
            how="left",
        )
    )
    module_catalog["tissue"] = module_catalog["tissue"].fillna("").map(clean_text)
    module_catalog["disease"] = module_catalog["disease"].fillna("").map(clean_text)
    module_catalog.sort_values(
        ["program_id", "tissue", "module_size", "module_id"],
        ascending=[True, True, False, True],
        inplace=True,
    )

    tissue_distribution = build_tissue_distribution(module_catalog)
    program_catalog = program_catalog.merge(tissue_distribution, on="program_id", how="left")
    program_catalog["tissue_distribution"] = program_catalog["tissue_distribution"].apply(
        lambda value: value if isinstance(value, list) and value else []
    )

    celltype_summary = (
        module_catalog.groupby("cell_type_group")
        .agg(
            programs=("program_id", "nunique"),
            modules=("module_id", "nunique"),
            datasets=("dataset_key", "nunique"),
        )
        .reset_index()
        .sort_values(["programs", "modules"], ascending=[False, False])
    )

    annotation_store = load_annotation_store()
    annotation_targets = build_annotation_targets(program_catalog, annotation_store)

    program_catalog["top_hubs_str"] = program_catalog["top_hubs"].map(lambda values: ", ".join(values))
    program_catalog["top_genes_str"] = program_catalog["top_program_genes"].map(lambda values: ", ".join(values))
    program_catalog["top_tissues_str"] = program_catalog["top_tissues"].map(
        lambda values: "; ".join(f"{item['tissue']}({item['count']})" for item in values)
    )
    program_catalog["tissue_distribution_str"] = program_catalog["tissue_distribution"].map(
        lambda values: "; ".join(f"{item['tissue']}({item['count']})" for item in values)
    )
    program_catalog["gene_frequency_profile_str"] = program_catalog["gene_frequency_profile"].map(
        lambda values: "; ".join(
            f"{item['symbol']}|frequency={item['sample_num']}|degree={item['degree']}|rank={item['rank']}"
            for item in values
        )
    )
    module_catalog["top_genes_str"] = module_catalog["top_genes"].map(lambda values: ", ".join(values))
    gene_index["program_ids_str"] = gene_index["program_ids"].map(lambda values: "|".join(values))

    write_tsv(
        program_catalog.loc[:, [
            "program_id",
            "display_program_id",
            "annotation",
            "category",
            "cell_type_group",
            "note",
            "rare",
            "module_count",
            "network_count",
            "program_size",
            "top_hubs_str",
            "top_genes_str",
            "top_tissues_str",
            "tissue_distribution_str",
            "gene_frequency_profile_str",
        ]],
        PATHS["catalog_dir"] / "program_catalog.tsv",
    )
    write_tsv(
        module_catalog.loc[:, [
            "module_id",
            "program_id",
            "display_program_id",
            "dataset_key",
            "tissue",
            "disease",
            "module_size",
            "cell_type_group",
            "top_genes_str",
        ]],
        PATHS["catalog_dir"] / "module_catalog.tsv",
    )
    write_tsv(
        gene_index.loc[:, ["symbol", "program_count", "program_ids_str"]],
        PATHS["catalog_dir"] / "gene_program_index.tsv",
    )
    write_tsv(
        celltype_summary,
        PATHS["catalog_dir"] / "celltype_summary.tsv",
    )
    write_tsv(
        gene_weights_export,
        PATHS["catalog_dir"] / "program_gene_weights.tsv",
    )
    write_tsv(
        annotation_targets,
        PATHS["annotation_dir"] / "annotation_targets_m0001_m0100.tsv",
    )

    if not (PATHS["annotation_dir"] / "program_annotations.json").exists():
        (PATHS["annotation_dir"] / "program_annotations.json").write_text(
            json.dumps(
                {
                    "schema_version": ANNOTATION_SCHEMA_VERSION,
                    "generated_at": "",
                    "records": [],
                },
                ensure_ascii=False,
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )

    write_provider_catalog()

    payload = build_payload(
        program_catalog=program_catalog,
        module_catalog=module_catalog,
        dataset_meta=dataset_meta,
        gene_index=gene_index,
        celltype_summary=celltype_summary,
        annotation_store=annotation_store,
        annotation_targets=annotation_targets,
    )
    payload_json = json.dumps(payload, ensure_ascii=True, separators=(",", ":"))
    (PATHS["payload_dir"] / "browser_payload.json").write_text(payload_json, encoding="utf-8")
    (PATHS["ui_assets_dir"] / "data.js").write_text(
        f"window.GPD_BROWSER_DATA = {payload_json};\n",
        encoding="utf-8",
    )
    (PATHS["bundle_site_assets_dir"] / "data.js").write_text(
        f"window.GPD_BROWSER_DATA = {payload_json};\n",
        encoding="utf-8",
    )

    write_program_detail_assets(program_catalog, module_catalog)
    copy_ui_assets()
    write_summary_report(payload, program_catalog, module_catalog, annotation_targets)

    print("Program browser artifacts generated:")
    print(f"- {PATHS['catalog_dir'] / 'program_catalog.tsv'}")
    print(f"- {PATHS['catalog_dir'] / 'module_catalog.tsv'}")
    print(f"- {PATHS['catalog_dir'] / 'gene_program_index.tsv'}")
    print(f"- {PATHS['catalog_dir'] / 'program_gene_weights.tsv'}")
    print(f"- {PATHS['payload_dir'] / 'browser_payload.json'}")
    print(f"- {PATHS['ui_out_dir'] / 'index.html'}")
    print(f"- {PATHS['bundle_dir'] / 'README.md'}")


if __name__ == "__main__":
    main()
