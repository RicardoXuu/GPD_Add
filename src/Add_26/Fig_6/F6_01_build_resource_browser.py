#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - Python 版本：建议 Python >= 3.10
# - 依赖包：pandas, openpyxl
# - 主要输入：
#   - `data/Human.GPD.xlsx`
#   - `data/census_human/Pannetwork.modules.txt`
#   - `data/census_human/Pannetwork.programs.txt`
#   - `data/census_human/gep.gene.annotation.txt`
# - 主要输出：
#   - `data/Add_26/Fig_6/fig6_*.tsv`
#   - `data/Add_26/Fig_6/fig6_browser_payload.json`
#   - `reports/Add_26/Fig_6/ui_draft/*`

from __future__ import annotations

import json
import re
import shutil
from collections import defaultdict
from datetime import datetime
from pathlib import Path

import pandas as pd


ROOT = Path(__file__).resolve().parents[3]

PATHS = {
    "program_book": ROOT / "data" / "Human.GPD.xlsx",
    "module_map": ROOT / "data" / "census_human" / "Pannetwork.modules.txt",
    "program_members": ROOT / "data" / "census_human" / "Pannetwork.programs.txt",
    "module_members": ROOT / "data" / "census_human" / "gep.gene.annotation.txt",
    "data_dir": ROOT / "data" / "Add_26" / "Fig_6",
    "result_dir": ROOT / "results" / "Add_26" / "Fig_6",
    "figure_dir": ROOT / "figures" / "Add_26" / "Fig_6",
    "report_dir": ROOT / "reports" / "Add_26" / "Fig_6",
    "ui_src_dir": ROOT / "src" / "Add_26" / "Fig_6" / "browser",
    "ui_out_dir": ROOT / "reports" / "Add_26" / "Fig_6" / "ui_draft",
}

TOP_PROGRAM_GENES = 12
TOP_MODULE_GENES = 8
TOP_TISSUES = 8


def ensure_dirs() -> None:
    for key in ("data_dir", "result_dir", "figure_dir", "report_dir", "ui_out_dir"):
        Path(PATHS[key]).mkdir(parents=True, exist_ok=True)


def display_program_id(program_id: str) -> str:
    match = re.search(r"(\d+)", str(program_id))
    if not match:
        return str(program_id)
    return f"M{int(match.group(1)):03d}"


def clean_text(value: object) -> str:
    if pd.isna(value):
        return ""
    return re.sub(r"\s+", " ", str(value)).strip()


def parse_ranked_hubs(value: object, limit: int = TOP_MODULE_GENES) -> list[str]:
    text = clean_text(value)
    if not text:
        return []

    hubs: list[str] = []
    for token in text.split():
        gene = re.sub(r"-\d+$", "", token).strip()
        if gene and gene not in hubs:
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
        tissues.append({"tissue": tissue, "count": int(count)})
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


def list_unique_symbols(values: pd.Series, limit: int) -> list[str]:
    seen: list[str] = []
    for value in values:
        gene = clean_text(value)
        if not gene or gene == "-" or gene == "nan":
            continue
        if gene not in seen:
            seen.append(gene)
        if len(seen) >= limit:
            break
    return seen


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
    summary["annotation"] = summary["annotation"].map(clean_text)
    summary["category"] = summary["category"].map(clean_text).replace("", "Unassigned")
    summary["note"] = summary["note"].map(clean_text)
    summary["display_program_id"] = summary["program_id"].map(display_program_id)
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


def load_program_gene_members() -> tuple[pd.DataFrame, pd.DataFrame]:
    program_gene = pd.read_csv(
        PATHS["program_members"],
        sep="\t",
        usecols=["Group", "Symbol", "Rank"],
        dtype={"Group": str, "Symbol": str},
    ).rename(columns={"Group": "program_id", "Symbol": "symbol", "Rank": "rank"})

    program_gene["program_id"] = program_gene["program_id"].astype(str)
    program_gene["symbol"] = program_gene["symbol"].map(clean_text)
    program_gene["rank"] = pd.to_numeric(program_gene["rank"], errors="coerce")
    program_gene = program_gene.loc[
        program_gene["symbol"].ne("") & program_gene["symbol"].ne("-") & program_gene["rank"].notna(),
        :
    ].copy()
    program_gene.sort_values(["program_id", "rank", "symbol"], inplace=True)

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

    return top_genes, gene_index


def load_module_catalog() -> pd.DataFrame:
    filtered_chunks: list[pd.DataFrame] = []
    usecols = ["Dataset", "ModuleID", "Symbol", "Size", "Rank"]

    for chunk in pd.read_csv(
        PATHS["module_members"],
        sep="\t",
        usecols=usecols,
        dtype={"Dataset": str, "ModuleID": str, "Symbol": str},
        chunksize=500_000,
    ):
        chunk["Rank"] = pd.to_numeric(chunk["Rank"], errors="coerce")
        chunk = chunk.loc[chunk["Rank"].notna() & (chunk["Rank"] <= TOP_MODULE_GENES), :].copy()
        if chunk.empty:
            continue
        filtered_chunks.append(chunk)

    module_top = pd.concat(filtered_chunks, ignore_index=True)
    module_top = module_top.rename(
        columns={
            "Dataset": "dataset_key",
            "ModuleID": "module_id",
            "Symbol": "symbol",
            "Size": "module_size",
            "Rank": "rank",
        }
    )
    module_top["symbol"] = module_top["symbol"].map(clean_text)
    module_top["module_size"] = pd.to_numeric(module_top["module_size"], errors="coerce").fillna(0).astype(int)
    module_top.sort_values(["module_id", "rank"], inplace=True)

    module_catalog = (
        module_top.groupby(["module_id", "dataset_key", "module_size"], sort=False)["symbol"]
        .apply(lambda values: list_unique_symbols(values, TOP_MODULE_GENES))
        .reset_index(name="top_genes")
    )

    return module_catalog


def build_payload(
    program_catalog: pd.DataFrame,
    module_catalog: pd.DataFrame,
    dataset_meta: pd.DataFrame,
    gene_index: pd.DataFrame,
    celltype_summary: pd.DataFrame,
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

    stats = {
        "programs": int(program_catalog["program_id"].nunique()),
        "modules": int(module_catalog["module_id"].nunique()),
        "searchable_genes": int(gene_index["symbol"].nunique()),
        "datasets": int(dataset_meta["dataset_key"].nunique()),
        "tissues": int(dataset_meta["tissue"].replace("", pd.NA).dropna().nunique()),
    }

    return {
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M"),
        "stats": stats,
        "celltype_summary": celltype_summary.to_dict(orient="records"),
        "datasets": dataset_records,
        "programs": program_records,
        "modules": module_records,
        "gene_index": gene_index_map,
    }


def write_tsv(df: pd.DataFrame, path: Path) -> None:
    df.to_csv(path, sep="\t", index=False)


def write_summary_report(
    payload: dict,
    program_catalog: pd.DataFrame,
    module_catalog: pd.DataFrame,
    gene_index: pd.DataFrame,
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
        "# Fig6 Data Summary",
        "",
        f"- Generated at: `{payload['generated_at']}`",
        f"- Programs: `{payload['stats']['programs']}`",
        f"- Modules: `{payload['stats']['modules']}`",
        f"- Searchable genes: `{payload['stats']['searchable_genes']}`",
        f"- Datasets: `{payload['stats']['datasets']}`",
        f"- Tissues: `{payload['stats']['tissues']}`",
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
        "- Fig 6 starts from a blank baseline: there was no prior Add_26 Fig 6 output to review.",
        "- Gene search index is built from `Pannetwork.programs.txt` program-level memberships.",
        "- Module detail view uses `gep.gene.annotation.txt` top-ranked genes plus `summary_samples` dataset metadata.",
    ])

    (PATHS["report_dir"] / "fig6_data_summary.md").write_text(
        "\n".join(report_lines) + "\n",
        encoding="utf-8",
    )


def copy_ui_assets() -> None:
    for filename in ("index.html", "app.css", "app.js"):
        shutil.copy2(PATHS["ui_src_dir"] / filename, PATHS["ui_out_dir"] / filename)

    readme_lines = [
        "# Fig6 UI Draft",
        "",
        "- Open `index.html` directly in a browser.",
        "- The page reads `data.js` via a normal script tag, so no local server is required for the draft.",
        "- Canonical data tables live under `data/Add_26/Fig_6/`.",
    ]
    (PATHS["ui_out_dir"] / "README.md").write_text("\n".join(readme_lines) + "\n", encoding="utf-8")


def main() -> None:
    ensure_dirs()

    program_summary = load_program_summary()
    dataset_meta = load_dataset_meta()
    module_map = load_module_map()
    top_program_genes, gene_index = load_program_gene_members()
    module_catalog = load_module_catalog()

    program_catalog = program_summary.merge(top_program_genes, on="program_id", how="left")
    program_catalog["top_program_genes"] = program_catalog["top_program_genes"].apply(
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

    program_catalog["top_hubs_str"] = program_catalog["top_hubs"].map(lambda values: ", ".join(values))
    program_catalog["top_genes_str"] = program_catalog["top_program_genes"].map(lambda values: ", ".join(values))
    program_catalog["top_tissues_str"] = program_catalog["top_tissues"].map(
        lambda values: "; ".join(f"{item['tissue']}({item['count']})" for item in values)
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
        ]],
        PATHS["data_dir"] / "fig6_program_catalog.tsv",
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
        PATHS["data_dir"] / "fig6_module_catalog.tsv",
    )
    write_tsv(
        gene_index.loc[:, ["symbol", "program_count", "program_ids_str"]],
        PATHS["data_dir"] / "fig6_gene_program_index.tsv",
    )
    write_tsv(
        celltype_summary,
        PATHS["data_dir"] / "fig6_celltype_summary.tsv",
    )

    payload = build_payload(program_catalog, module_catalog, dataset_meta, gene_index, celltype_summary)
    payload_json = json.dumps(payload, ensure_ascii=True, separators=(",", ":"))
    (PATHS["data_dir"] / "fig6_browser_payload.json").write_text(payload_json, encoding="utf-8")
    (PATHS["ui_out_dir"] / "data.js").write_text(
        f"window.FIG6_DATA = {payload_json};\n",
        encoding="utf-8",
    )

    copy_ui_assets()
    write_summary_report(payload, program_catalog, module_catalog, gene_index)

    print("Fig6 resource browser artifacts generated:")
    print(f"- {PATHS['data_dir'] / 'fig6_program_catalog.tsv'}")
    print(f"- {PATHS['data_dir'] / 'fig6_module_catalog.tsv'}")
    print(f"- {PATHS['data_dir'] / 'fig6_gene_program_index.tsv'}")
    print(f"- {PATHS['data_dir'] / 'fig6_browser_payload.json'}")
    print(f"- {PATHS['ui_out_dir'] / 'index.html'}")


if __name__ == "__main__":
    main()
