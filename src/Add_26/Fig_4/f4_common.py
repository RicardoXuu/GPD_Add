#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - Python 版本：建议 Python >= 3.10
# - 依赖包：numpy, pandas, scipy, matplotlib
# - 可选依赖：scanpy / anndata / pillow
# - 主要用途：
#   - Figure 4 共用路径、颜色、program 元数据和空间绘图 helper

from __future__ import annotations

import math
import re
from pathlib import Path
from typing import Iterable, Mapping, Sequence

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib import patheffects
from matplotlib.colors import LinearSegmentedColormap, to_hex, to_rgb
from scipy import sparse
from scipy.ndimage import gaussian_filter


ROOT = Path(__file__).resolve().parents[3]
DATA_DIR = ROOT / "data" / "Add_26" / "Fig_4"
RESULT_DIR = ROOT / "results" / "Add_26" / "Fig_4"
FIGURE_DIR = ROOT / "figures" / "Add_26" / "Fig_4"
REPORT_DIR = ROOT / "reports" / "Add_26" / "Fig_4"


PROGRAM_LABELS: dict[str, str] = {
    "M1": "EC - N1",
    "M2": "Cell cycle - G2M - N2",
    "M3": "BEST4+ epithelial - N3",
    "M4": "Myofibroblast - N4",
    "M5": "M2 macrophage - N5",
    "M6": "Smooth muscle cell - N6",
    "M7": "CD8 Trm - N7",
    "M8": "Pericytes - N8",
    "M9": "Plasma - N9",
    "M10": "Tumor (WNT signaling) - N10",
    "M11": "Type I interferon - N11",
    "M12": "S2-fibroblast - N12",
    "M13": "Intestinal stem cell - N13",
    "M14": "Glycolysis - N14",
    "M15": "Goblet - N15",
    "M16": "TREM2 macrophage - N16",
    "M17": "Myofibroblast - N17",
    "M18": "Adventitial fibroblast - N18",
    "M19": "Neuronal - N19",
    "M20": "Macrophage - N20",
    "M21": "Enteric neuron - N21",
    "M22": "Tumor (LCN2, SPINK1) - N22",
    "M23": "Lymphatic EC - N23",
    "M24": "Colonocyte - N24",
    "M25": "Epithelial - N25",
    "M26": "Epithelial - N26",
    "M27": "IEG / stress response - N27",
    "M28": "Neutrophil - N28",
    "M29": "EC arterial - N29",
    "M30": "Cytotoxic (NK cell / CD8-EM) - N30",
    "M31": "RNA processing - N31",
    "M32": "Tumor (CEACAM5/6, EPCAM) - N32",
    "M33": "Inflammatory response - N33",
    "M34": "Tumor (CDX2, GUCY2C) - N34",
    "M35": "Tumor (SP5, AXIN2) - N35",
    "M36": "Enteroendocrine - N36",
    "M37": "Tumor (MSLN, KLK6) - N37",
    "M38": "Translation - N38",
    "M39": "Mast - N39",
    "M40": "Tumor (LAMC2, PRSS3) - N40",
    "M41": "Tumor (TM4SF1, GPRC5A) - N41",
    "M42": "mRegDC - N42",
    "M43": "Tumor (SOX4, HOXA9) - N43",
    "M44": "tRNA aminoacylation - N44",
    "M45": "Tumor (AMACR, MACC1) - N45",
    "M46": "Stromal 4 (MMP1+) - N46",
    "M47": "B cell - N47",
    "M48": "Glycolysis - N48",
    "M49": "Cholesterol biosynthesis - N49",
    "M50": "PNS neuron - N50",
    "M51": "Cytoskeleton - N51",
    "M52": "NIK / NFkB signaling - N52",
    "M53": "TBD - N53",
    "M54": "Stromal 1 (CCL11+) - N54",
    "M55": "TBD - N55",
    "M56": "Tumor (NQO1, CHCHD2) - N56",
    "M57": "cDC1 - N57",
    "M58": "Tumor (FOXQ1) - N58",
    "M59": "Tuft - N59",
    "M60": "Fibroblast (MARCOL, HAND1) - N60",
    "M61": "Nuclear speckle - N61",
    "M62": "TBD - N62",
    "M63": "Mitochondrion - N63",
    "M64": "Pericyte - N64",
    "M65": "mRegDC - N65",
}


PROGRAM_FAMILY_ORDER = [
    "Tumor",
    "Immune",
    "Stromal / mesenchymal",
    "Vascular / mural",
    "Normal epithelium",
    "Neural",
    "Shared state",
    "Other / unresolved",
]

PROGRAM_FAMILY_COLORS: dict[str, str] = {
    "Tumor": "#9e2f2f",
    "Immune": "#2f7f78",
    "Stromal / mesenchymal": "#6f8f3e",
    "Vascular / mural": "#3d6f9e",
    "Normal epithelium": "#c48a2c",
    "Neural": "#735f9f",
    "Shared state": "#6e6e73",
    "Other / unresolved": "#9a9a9a",
}

STRUCTURAL_GROUP_ORDER = [
    "Tumor core",
    "Tumor epithelial",
    "Tumor invasive edge",
    "Immune niche",
    "Stromal barrier",
    "Vascular niche",
    "Normal epithelium",
    "Neural niche",
    "Stress / cycling",
]

STRUCTURAL_GROUP_COLORS: dict[str, str] = {
    "Tumor core": "#8f2731",
    "Tumor epithelial": "#be5a4a",
    "Tumor invasive edge": "#d98762",
    "Immune niche": "#2d8577",
    "Stromal barrier": "#6e8f40",
    "Vascular niche": "#4472a6",
    "Normal epithelium": "#bd8d28",
    "Neural niche": "#6e629e",
    "Stress / cycling": "#7a7a7d",
}

PANEL_GROUP_DEFAULTS: dict[str, dict[str, list[str] | int | str]] = {
    "D": {
        "panel_name": "Tumor domains",
        "focus_groups": ["Tumor core", "Tumor epithelial", "Tumor invasive edge"],
        "context_groups": ["Immune niche", "Stromal barrier", "Vascular niche"],
        "select_n": 4,
    },
    "E": {
        "panel_name": "Tumor-adjacent immune niche",
        "focus_groups": ["Immune niche"],
        "context_groups": ["Tumor invasive edge", "Tumor epithelial", "Tumor core"],
        "select_n": 3,
    },
    "F": {
        "panel_name": "Stromal and vascular TME",
        "focus_groups": ["Stromal barrier", "Vascular niche"],
        "context_groups": ["Tumor invasive edge", "Tumor epithelial", "Immune niche"],
        "select_n": 4,
    },
}


def ensure_dirs() -> None:
    for path in (DATA_DIR, RESULT_DIR, FIGURE_DIR, REPORT_DIR):
        path.mkdir(parents=True, exist_ok=True)


def data_file(name: str) -> Path:
    ensure_dirs()
    return DATA_DIR / name


def result_file(name: str) -> Path:
    ensure_dirs()
    return RESULT_DIR / name


def figure_file(name: str) -> Path:
    ensure_dirs()
    return FIGURE_DIR / name


def report_file(name: str) -> Path:
    ensure_dirs()
    return REPORT_DIR / name


def write_tsv(frame: pd.DataFrame, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    frame.to_csv(path, sep="\t", index=False)


def canonical_program_id(value: object) -> str:
    text = str(value)
    match = re.search(r"(\d+)", text)
    if not match:
        return text
    return f"M{int(match.group(1))}"


def program_display_id(program_id: object) -> str:
    match = re.search(r"(\d+)", str(program_id))
    if not match:
        return str(program_id)
    return f"N{int(match.group(1))}"


def clean_text(value: object) -> str:
    if pd.isna(value):
        return ""
    return re.sub(r"\s+", " ", str(value)).strip()


def shorten_program_label(label: str, width: int = 26) -> str:
    text = clean_text(label)
    text = re.sub(r"\s*-\s*N\d+$", "", text)
    tumor_match = re.search(r"Tumor \(([^)]+)\)", text, flags=re.IGNORECASE)
    if tumor_match:
        text = tumor_match.group(1)
    if len(text) <= width:
        return text
    return text[: width - 1].rstrip() + "..."


def infer_program_family(label: str) -> str:
    text = clean_text(label).lower()
    if "tumor" in text:
        return "Tumor"
    if any(token in text for token in ["macrophage", "neutrophil", "mast", "b cell", "plasma", "cd8", "nk", "interferon", "cregdc", "mregdc", "cdc1", "inflammatory"]):
        return "Immune"
    if any(token in text for token in ["fibro", "stromal", "smooth muscle", "myofibroblast", "pericyte"]):
        return "Stromal / mesenchymal"
    if any(token in text for token in ["lymphatic ec", "ec arterial", "ec -", "endothelial"]):
        return "Vascular / mural"
    if any(token in text for token in ["epithelial", "colonocyte", "goblet", "intestinal stem", "enteroendocrine", "tuft"]):
        return "Normal epithelium"
    if any(token in text for token in ["neuron", "neuronal", "pns"]):
        return "Neural"
    if any(token in text for token in ["cell cycle", "glycolysis", "translation", "stress", "rna processing", "cytoskeleton", "cholesterol", "trna", "speckle", "mitochondr"]):
        return "Shared state"
    return "Other / unresolved"


def infer_annotation_status(label: str) -> str:
    text = clean_text(label).lower()
    if not text or "tbd" in text:
        return "Novel / unresolved"
    return "Annotated"


def build_program_metadata(program_ids: Sequence[str], metadata_path: Path | None = None) -> pd.DataFrame:
    records: list[dict[str, object]] = []
    external = None
    if metadata_path and metadata_path.exists():
        if metadata_path.suffix.lower() in {".xlsx", ".xls"}:
            external = pd.read_excel(metadata_path)
        else:
            external = pd.read_csv(metadata_path, sep="\t")
        external = external.rename(columns={col: col.strip().lower() for col in external.columns})
        if "program_id" not in external.columns:
            raise ValueError("Program metadata table must contain a `program_id` column.")
        external["program_id"] = external["program_id"].map(canonical_program_id)
    for program_id in program_ids:
        canonical_id = canonical_program_id(program_id)
        label = PROGRAM_LABELS.get(canonical_id, canonical_id)
        family = infer_program_family(label)
        status = infer_annotation_status(label)
        if external is not None:
            hit = external.loc[external["program_id"] == canonical_id]
            if not hit.empty:
                row = hit.iloc[0]
                label = clean_text(row.get("program_label", row.get("label", label))) or label
                family = clean_text(row.get("program_family", family)) or family
                status = clean_text(row.get("annotation_status", status)) or status
        records.append(
            {
                "program_id": canonical_id,
                "program_display_id": program_display_id(canonical_id),
                "program_label": label,
                "program_label_short": shorten_program_label(label),
                "program_family": family,
                "family_order": PROGRAM_FAMILY_ORDER.index(family) if family in PROGRAM_FAMILY_ORDER else len(PROGRAM_FAMILY_ORDER),
                "annotation_status": status,
                "family_color": PROGRAM_FAMILY_COLORS.get(family, "#9a9a9a"),
            }
        )
    metadata = pd.DataFrame(records).drop_duplicates("program_id")
    return metadata.sort_values(["family_order", "program_id"]).reset_index(drop=True)


def detect_program_score_columns(
    obs_columns: Iterable[str],
    suffix_priority: Sequence[str] = ("_exp", "_weighted_mean", "_score"),
) -> dict[str, str]:
    columns = [str(col) for col in obs_columns]
    hits: dict[str, str] = {}
    for suffix in suffix_priority:
        for column in columns:
            if not column.endswith(suffix):
                continue
            raw_program = column[: -len(suffix)]
            if not re.search(r"\d+", raw_program):
                continue
            canonical_id = canonical_program_id(raw_program)
            hits.setdefault(canonical_id, column)
    return dict(sorted(hits.items(), key=lambda item: int(re.search(r"(\d+)", item[0]).group(1))))


def extract_program_score_table(adata, score_columns: Mapping[str, str]) -> pd.DataFrame:
    data: dict[str, np.ndarray] = {}
    for program_id, column in score_columns.items():
        values = pd.to_numeric(adata.obs[column], errors="coerce").astype(float).to_numpy()
        data[program_id] = values
    return pd.DataFrame(data, index=adata.obs_names)


def build_gene_alias_lookup(adata) -> dict[str, str]:
    lookup = {str(idx): str(idx) for idx in adata.var_names}
    for key in ("gene_ids", "gene_id", "Symbol", "symbol", "gene_symbol", "gene_symbols", "feature_name", "gene_name"):
        if key not in adata.var.columns:
            continue
        for idx, alias in zip(adata.var_names, adata.var[key].astype(str), strict=False):
            alias_clean = clean_text(alias)
            if alias_clean:
                lookup.setdefault(alias_clean, str(idx))
    return lookup


def compute_weighted_program_scores(
    adata,
    gene_programs: pd.DataFrame,
    *,
    group_col: str = "Group",
    gene_col: str = "Gene",
    weight_col: str = "SampleNum",
    top_n: int = 30,
) -> pd.DataFrame:
    if group_col not in gene_programs.columns or gene_col not in gene_programs.columns:
        raise ValueError("Gene-program table must contain the configured group and gene columns.")
    if weight_col not in gene_programs.columns:
        gene_programs = gene_programs.copy()
        gene_programs[weight_col] = 1.0

    gene_programs = gene_programs.copy()
    gene_programs["program_id"] = gene_programs[group_col].map(canonical_program_id)
    gene_programs = gene_programs.groupby("program_id", group_keys=False).head(top_n)

    alias_lookup = build_gene_alias_lookup(adata)
    score_dict: dict[str, np.ndarray] = {}

    for program_id, frame in gene_programs.groupby("program_id", sort=True):
        selected_vars: list[str] = []
        weights: list[float] = []
        for _, row in frame.iterrows():
            gene = clean_text(row[gene_col])
            if gene not in alias_lookup:
                continue
            selected_vars.append(alias_lookup[gene])
            weights.append(float(row[weight_col]))
        if not selected_vars:
            score_dict[program_id] = np.full(adata.n_obs, np.nan)
            continue
        weights_array = np.asarray(weights, dtype=float)
        weights_array = weights_array / np.maximum(weights_array.sum(), 1e-12)
        matrix = adata[:, selected_vars].X
        if sparse.issparse(matrix):
            values = np.asarray(matrix.dot(weights_array)).ravel()
        else:
            values = np.asarray(matrix @ weights_array).ravel()
        score_dict[program_id] = values

    return pd.DataFrame(score_dict, index=adata.obs_names)


def robust_zscore_frame(frame: pd.DataFrame) -> pd.DataFrame:
    median = frame.median(axis=0)
    mad = (frame - median).abs().median(axis=0).replace(0, np.nan)
    scaled = (frame - median) / (1.4826 * mad)
    return scaled.replace([np.inf, -np.inf], np.nan).fillna(0.0)


def scale01(values: pd.Series | np.ndarray) -> np.ndarray:
    arr = np.asarray(values, dtype=float)
    finite = np.isfinite(arr)
    if not finite.any():
        return np.zeros_like(arr)
    lo = arr[finite].min()
    hi = arr[finite].max()
    if math.isclose(lo, hi):
        out = np.zeros_like(arr)
        out[finite] = 1.0
        return out
    out = np.zeros_like(arr)
    out[finite] = (arr[finite] - lo) / (hi - lo)
    return out


def blend_with_white(color: str, amount: float) -> str:
    rgb = np.asarray(to_rgb(color))
    blended = rgb * (1.0 - amount) + amount
    return to_hex(np.clip(blended, 0, 1))


def build_domain_palette(domain_map: pd.DataFrame) -> dict[str, str]:
    palette: dict[str, str] = {}
    grouped = domain_map.sort_values(["structural_group_order", "domain_rank_within_group", "domain_numeric"])
    for structural_group, frame in grouped.groupby("structural_group", sort=False):
        base = STRUCTURAL_GROUP_COLORS.get(structural_group, "#888888")
        n_items = max(len(frame), 1)
        for idx, row in enumerate(frame.itertuples(index=False), start=1):
            blend = 0.06 + 0.48 * (idx - 1) / max(n_items - 1, 1)
            palette[str(row.domain)] = blend_with_white(base, blend)
    return palette


def make_expression_cmap() -> LinearSegmentedColormap:
    colors = ["#f7f3ef", "#f0d8c6", "#d8a56a", "#a95d3f", "#7e2330"]
    return LinearSegmentedColormap.from_list("fig4_expression", colors)


def make_fraction_cmap() -> LinearSegmentedColormap:
    colors = ["#ffffff", "#dbe9ef", "#9cc6d4", "#568ea4", "#245a73"]
    return LinearSegmentedColormap.from_list("fig4_fraction", colors)


def extract_spatial_coords(adata, x_key: str = "spatial_x", y_key: str = "spatial_y") -> pd.DataFrame:
    if "spatial" in getattr(adata, "obsm_keys", lambda: [])():
        coords = np.asarray(adata.obsm["spatial"])
        if coords.ndim != 2 or coords.shape[1] < 2:
            raise ValueError("`adata.obsm['spatial']` must have shape (n_obs, 2).")
        return pd.DataFrame({"x": coords[:, 0], "y": coords[:, 1]}, index=adata.obs_names)
    if x_key in adata.obs.columns and y_key in adata.obs.columns:
        return pd.DataFrame(
            {
                "x": pd.to_numeric(adata.obs[x_key], errors="coerce"),
                "y": pd.to_numeric(adata.obs[y_key], errors="coerce"),
            },
            index=adata.obs_names,
        )
    raise ValueError("No spatial coordinates found in `adata.obsm['spatial']` or obs fallback columns.")


def estimate_pixels_per_um(adata, bin_size_um: float = 16.0) -> float:
    spatial_uns = adata.uns.get("spatial", {})
    if not spatial_uns:
        return 1.0
    library_key = next(iter(spatial_uns))
    scalefactors = spatial_uns.get(library_key, {}).get("scalefactors", {})
    spot_diameter = scalefactors.get("spot_diameter_fullres")
    if spot_diameter:
        return float(spot_diameter) / float(bin_size_um)
    return 1.0


def get_tissue_image(adata) -> np.ndarray | None:
    spatial_uns = adata.uns.get("spatial", {})
    if not spatial_uns:
        return None
    library_key = next(iter(spatial_uns))
    images = spatial_uns.get(library_key, {}).get("images", {})
    for key in ("hires", "fullres", "lowres"):
        if key in images:
            image = np.asarray(images[key])
            if image.dtype.kind in {"u", "i"}:
                image = image.astype(float) / 255.0
            if image.ndim == 2:
                image = np.repeat(image[:, :, None], 3, axis=2)
            return image
    return None


def draw_spatial_background(
    ax,
    adata,
    coords: pd.DataFrame,
    *,
    tissue_alpha: float = 0.9,
    fallback_color: str = "#e6e2dc",
    fallback_size: float = 3.0,
) -> None:
    image = get_tissue_image(adata)
    if image is not None:
        gray = image[..., :3].mean(axis=2)
        ax.imshow(
            gray,
            cmap="Greys_r",
            alpha=tissue_alpha,
            extent=[0, gray.shape[1], gray.shape[0], 0],
            interpolation="antialiased",
        )
    else:
        ax.scatter(coords["x"], coords["y"], s=fallback_size, c=fallback_color, linewidths=0, alpha=0.9, rasterized=True)
    ax.set_axis_off()


def draw_scale_bar(
    ax,
    *,
    pixels_per_um: float,
    length_um: float = 500.0,
    pad_frac_x: float = 0.07,
    pad_frac_y: float = 0.06,
    line_width: float = 3.2,
    text_size: float = 8.5,
    color: str = "#2b2b2d",
) -> None:
    x0, x1 = ax.get_xlim()
    y0, y1 = ax.get_ylim()
    bar_length = length_um * pixels_per_um
    x_start = x0 + (x1 - x0) * (1 - pad_frac_x) - bar_length
    x_end = x_start + bar_length
    y_pos = y0 + (y1 - y0) * pad_frac_y
    ax.plot([x_start, x_end], [y_pos, y_pos], color=color, lw=line_width, solid_capstyle="butt")
    ax.text(
        (x_start + x_end) / 2.0,
        y_pos - (y1 - y0) * 0.025,
        f"{int(length_um)} um",
        ha="center",
        va="top",
        fontsize=text_size,
        color=color,
    )


def draw_density_outline(
    ax,
    points: np.ndarray,
    *,
    color: str,
    bins: int = 160,
    sigma: float = 2.4,
    quantile: float = 0.78,
    linewidth: float = 1.7,
    alpha: float = 1.0,
) -> None:
    if points.shape[0] < 12:
        return
    x = points[:, 0]
    y = points[:, 1]
    hist, x_edges, y_edges = np.histogram2d(x, y, bins=bins)
    smoothed = gaussian_filter(hist, sigma=sigma)
    positive = smoothed[smoothed > 0]
    if positive.size == 0:
        return
    level = np.quantile(positive, quantile)
    x_mid = (x_edges[:-1] + x_edges[1:]) / 2.0
    y_mid = (y_edges[:-1] + y_edges[1:]) / 2.0
    ax.contour(
        x_mid,
        y_mid,
        smoothed.T,
        levels=[level],
        colors=[color],
        linewidths=linewidth,
        alpha=alpha,
    )


def add_text_label(
    ax,
    x: float,
    y: float,
    text: str,
    *,
    fontsize: float = 8.5,
    color: str = "#212124",
    ha: str = "center",
    va: str = "center",
    weight: str = "semibold",
) -> None:
    txt = ax.text(x, y, text, ha=ha, va=va, fontsize=fontsize, color=color, fontweight=weight)
    txt.set_path_effects([patheffects.withStroke(linewidth=3.2, foreground="white", alpha=0.92)])


def clip_view_to_bbox(ax, bbox: tuple[float, float, float, float]) -> None:
    x_min, x_max, y_min, y_max = bbox
    ax.set_xlim(x_min, x_max)
    ax.set_ylim(y_max, y_min)


def save_figure(fig, stem: Path, dpi: int = 360) -> None:
    stem.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(stem.with_suffix(".pdf"), bbox_inches="tight", facecolor="white")
    fig.savefig(stem.with_suffix(".png"), dpi=dpi, bbox_inches="tight", facecolor="white")

