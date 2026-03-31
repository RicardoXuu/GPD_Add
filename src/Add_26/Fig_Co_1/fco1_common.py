#!/usr/bin/env python3
# 环境说明：
# - 运行目录：仓库根目录 `Fig_Plot`
# - Python 版本：建议 Python >= 3.10
# - 依赖包：numpy, pandas, scipy, matplotlib, anndata, scikit-learn, umap-learn
# - 主要用途：
#   - Figure Co 1 共用路径、分类清洗、颜色、统计和绘图 helper

from __future__ import annotations

import math
import os
import re
import tempfile
from collections import Counter
from pathlib import Path
from typing import Iterable, Mapping, Sequence


_CACHE_ROOT = Path(os.environ.get("FCO1_CACHE_DIR", Path(tempfile.gettempdir()) / "fig_co_1_cache"))
(_CACHE_ROOT / "mpl").mkdir(parents=True, exist_ok=True)
(_CACHE_ROOT / "numba").mkdir(parents=True, exist_ok=True)
os.environ.setdefault("MPLCONFIGDIR", str(_CACHE_ROOT / "mpl"))
os.environ.setdefault("NUMBA_CACHE_DIR", str(_CACHE_ROOT / "numba"))

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib import patheffects
from matplotlib.colors import to_hex, to_rgb


ROOT = Path(__file__).resolve().parents[3]
SOURCE_DIR = ROOT / "data" / "human.GPD.umap"
DATA_DIR = ROOT / "data" / "Add_26" / "Fig_Co_1"
RESULT_DIR = ROOT / "results" / "Add_26" / "Fig_Co_1"
FIGURE_DIR = ROOT / "figures" / "Add_26" / "Fig_Co_1"
REPORT_DIR = ROOT / "reports" / "Add_26" / "Fig_Co_1"


TOP100_PROGRAMS = {f"M{i:04d}" for i in range(1, 101)}

IMMUNE_CATEGORIES = {
    "B",
    "T/NK",
    "dc",
    "hematopoietic",
    "macrophage",
    "monocyte",
    "myeloid",
    "platelet",
}
STROMAL_VASCULAR_CATEGORIES = {
    "adipose",
    "endothelial",
    "fibroblast",
    "mural",
    "muscle",
    "stromal",
    "tendon cell",
}
NEURAL_CATEGORIES = {
    "astrocyte",
    "glial",
    "neuron",
    "neuron-eye",
    "oligodendrocyte",
    "pigment cell",
}
PARENCHYMAL_CATEGORIES = {
    "ciliated",
    "endocrine",
    "epithelial",
    "exocrine",
    "germ",
    "hepatocyte",
    "supporting",
    "tuft",
    "urothelial",
}

BROAD_CATEGORY_ORDER = [
    "Shared",
    "Immune / hematopoietic",
    "Stromal / vascular",
    "Neural / glial",
    "Epithelial / parenchymal",
    "Tumor",
    "Shared state / translation",
    "Unresolved",
    "Unassigned / excluded",
]

BROAD_CATEGORY_COLORS: dict[str, str] = {
    "Shared": "#52c9e6",
    "Immune / hematopoietic": "#e45756",
    "Stromal / vascular": "#4f7cac",
    "Neural / glial": "#9c89b8",
    "Epithelial / parenchymal": "#f4a259",
    "Tumor": "#a4243b",
    "Shared state / translation": "#7a7a7a",
    "Unresolved": "#bfbfbf",
    "Unassigned / excluded": "#d9d9d9",
}

HIGHLIGHT_COLORS = [
    "#1f77b4",
    "#ff7f0e",
    "#2ca02c",
    "#d62728",
    "#9467bd",
    "#8c564b",
    "#e377c2",
    "#7f7f7f",
    "#bcbd22",
    "#17becf",
    "#393b79",
    "#637939",
    "#8c6d31",
    "#843c39",
    "#7b4173",
]


def ensure_dirs() -> None:
    for path in (DATA_DIR, RESULT_DIR, FIGURE_DIR, REPORT_DIR):
        path.mkdir(parents=True, exist_ok=True)


def source_file(name: str) -> Path:
    return SOURCE_DIR / name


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


def save_figure(fig: plt.Figure, stem: str, dpi: int = 300) -> None:
    ensure_dirs()
    png = figure_file(f"{stem}.png")
    pdf = figure_file(f"{stem}.pdf")
    fig.savefig(png, dpi=dpi, bbox_inches="tight")
    fig.savefig(pdf, bbox_inches="tight")


def canonical_program_id(value: object) -> str | None:
    if value is None or pd.isna(value):
        return None
    text = str(value).strip()
    if not text:
        return None
    match = re.search(r"(\d+)", text)
    if not match:
        return text
    return f"M{int(match.group(1)):04d}"


def program_short_id(value: object) -> str:
    canonical = canonical_program_id(value)
    if canonical is None:
        return "NA"
    return f"M{int(canonical[1:])}"


def display_tissue(value: object) -> str:
    if value is None or pd.isna(value):
        return ""
    text = str(value).strip().replace("_", " ")
    return re.sub(r"\s+", " ", text)


def normalize_category(value: object) -> str:
    if value is None or pd.isna(value):
        return "Unresolved"
    text = str(value).strip()
    if not text:
        return "Unresolved"
    lowered = text.lower()
    if lowered in {"na", "nan", "none", "tbd"}:
        return "Unresolved"
    if lowered == "shared":
        return "Shared"
    return text


def broad_category_from_clean(clean_category: str, has_program_assignment: bool) -> str:
    if not has_program_assignment:
        return "Unassigned / excluded"
    if clean_category == "Shared":
        return "Shared"
    if clean_category in IMMUNE_CATEGORIES:
        return "Immune / hematopoietic"
    if clean_category in STROMAL_VASCULAR_CATEGORIES:
        return "Stromal / vascular"
    if clean_category in NEURAL_CATEGORIES:
        return "Neural / glial"
    if clean_category in PARENCHYMAL_CATEGORIES:
        return "Epithelial / parenchymal"
    if clean_category == "tumor":
        return "Tumor"
    if clean_category == "translation":
        return "Shared state / translation"
    return "Unresolved"


def first_nonempty(values: Iterable[object], default: str = "") -> str:
    for value in values:
        if value is None or pd.isna(value):
            continue
        text = str(value).strip()
        if text:
            return text
    return default


def parse_dominant_origin(origin_text: object) -> tuple[str, int]:
    if origin_text is None or pd.isna(origin_text):
        return "", 0
    text = str(origin_text)
    if not text.strip():
        return "", 0
    first_term = text.split()[0]
    match = re.match(r"(.+?)\((\d+)\)", first_term)
    if not match:
        return display_tissue(text), 0
    return display_tissue(match.group(1)), int(match.group(2))


def normalized_entropy(labels: Sequence[object]) -> float:
    filtered = [str(item) for item in labels if item is not None and not pd.isna(item) and str(item) != ""]
    if len(filtered) <= 1:
        return 0.0
    counts = np.asarray(list(Counter(filtered).values()), dtype=float)
    probs = counts / counts.sum()
    entropy = float(-(probs * np.log2(probs)).sum())
    max_entropy = math.log2(len(counts))
    if max_entropy <= 0:
        return 0.0
    return entropy / max_entropy


def make_program_palette(program_ids: Sequence[str]) -> dict[str, str]:
    palette: dict[str, str] = {}
    for index, program_id in enumerate(program_ids):
        color = HIGHLIGHT_COLORS[index % len(HIGHLIGHT_COLORS)]
        if index >= len(HIGHLIGHT_COLORS):
            rgb = np.clip(np.array(to_rgb(color)) * (0.92 ** (index // len(HIGHLIGHT_COLORS))), 0, 1)
            color = to_hex(rgb)
        palette[program_id] = color
    return palette


def centroid_frame(frame: pd.DataFrame, group_col: str, x_col: str = "umap1", y_col: str = "umap2") -> pd.DataFrame:
    grouped = frame.groupby(group_col, as_index=False).agg(
        **{
            x_col: (x_col, "median"),
            y_col: (y_col, "median"),
        }
    )
    return grouped


def annotate_points(
    ax: plt.Axes,
    frame: pd.DataFrame,
    label_col: str,
    x_col: str = "umap1",
    y_col: str = "umap2",
    fontsize: int = 10,
    color: str = "#111111",
) -> None:
    for _, row in frame.iterrows():
        text = str(row[label_col])
        if not text:
            continue
        label = ax.text(
            float(row[x_col]),
            float(row[y_col]),
            text,
            fontsize=fontsize,
            color=color,
            ha="center",
            va="center",
            zorder=8,
        )
        label.set_path_effects([patheffects.withStroke(linewidth=3.2, foreground="white")])


def build_summary_markdown(title: str, lines: Sequence[str]) -> str:
    body = [f"# {title}", ""]
    body.extend(lines)
    body.append("")
    return "\n".join(body)
