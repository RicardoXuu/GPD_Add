const GPD_SITE_CONFIG = {
  browserManifestUrl: "assets/data/browser/browser_manifest.json",
  browserDetailBaseUrl: "assets/data/browser/program_details",
  apiBase: null,
  preferredApiBase: window.GPD_API_BASE || window.localStorage.getItem("gpd_api_base") || null
};

const GPD_BROWSER_MANIFEST = window.GPD_BROWSER_MANIFEST || null;
const GPD_DISEASE_REFERENCE = window.GPD_DISEASE_REFERENCE || null;
const GPD_EXPRESSION_DEMO = window.GPD_EXPRESSION_DEMO || null;

const GPD_DISEASE_DATA_REQUIREMENTS = [
  {
    field: "Program-trait long table",
    detail: "One cleaned long table derived from Fig5 enrichment outputs, one row per program-trait association."
  },
  {
    field: "Required columns",
    detail: "program_id, trait, disease_group or system, cell_type, effect_ratio or enrichment score, p_value, q_value, and n_overlap."
  },
  {
    field: "Recommended columns",
    detail: "program_label, odds_ratio, n_prog_genes, mapped_genes, source_panel, and a short note for interpretation."
  },
  {
    field: "Trait metadata table",
    detail: "A second table for trait grouping, display labels, and system-level ordering."
  },
  {
    field: "Program metadata join",
    detail: "program_id should join back to the existing GPD program annotation and cell-group metadata."
  }
];

function normalizeApiBase(base) {
  if (!base) {
    return null;
  }
  return String(base).trim().replace(/\/+$/, "");
}

function buildApiBaseCandidates() {
  const candidates = [];
  const pushCandidate = (value) => {
    const normalized = normalizeApiBase(value);
    if (normalized && !candidates.includes(normalized)) {
      candidates.push(normalized);
    }
  };

  pushCandidate(GPD_SITE_CONFIG.preferredApiBase);

  const origin = window.location.origin && window.location.origin !== "null"
    ? window.location.origin
    : null;

  if (origin) {
    pushCandidate(`${origin}/api`);
    pushCandidate("/api");
  }

  pushCandidate("http://127.0.0.1:8000/api");
  pushCandidate("http://localhost:8000/api");
  return candidates;
}

function getApiHealthUrl(apiBase = GPD_SITE_CONFIG.apiBase || GPD_SITE_CONFIG.preferredApiBase || "/api") {
  if (apiBase === "/api") {
    return "/api/health";
  }
  return `${apiBase}/health`;
}

function getApiUrl(path) {
  const apiBase = GPD_SITE_CONFIG.apiBase || GPD_SITE_CONFIG.preferredApiBase || "/api";
  if (apiBase === "/api") {
    return `/api${path.startsWith("/") ? path : `/${path}`}`;
  }
  return `${apiBase}${path.startsWith("/") ? path : `/${path}`}`;
}

const GPD_BROWSER_STATE = {
  manifest: null,
  manifestPromise: null,
  detailCache: new Map(),
  geneIndexUpper: null
};

function getPageName() {
  return document.body.dataset.page || "home";
}

function getParams() {
  return new URLSearchParams(window.location.search);
}

function markActiveNav(pageName) {
  document.querySelectorAll("[data-nav]").forEach((link) => {
    link.classList.toggle("is-active", link.dataset.nav === pageName);
  });
}

function makePill(label, accent = false) {
  const span = document.createElement("span");
  span.className = accent ? "mini-pill accent" : "mini-pill";
  span.textContent = label;
  return span;
}

function buildLinkRow(programId) {
  return [
    { href: `browser.html?program=${programId}`, label: "Display page" },
    { href: `expression.html?program=${programId}`, label: "Expression page" },
    { href: `gwas.html?program=${programId}`, label: "Disease page" }
  ]
    .map((item) => `<a class="mini-link" href="${item.href}">${item.label}</a>`)
    .join("");
}

function textOrFallback(value, fallback = "Not available") {
  if (value === null || value === undefined) {
    return fallback;
  }
  const text = String(value).trim();
  return text ? text : fallback;
}

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

function canonicalProgramId(query) {
  const match = String(query || "").trim().match(/^m?0*(\d+)$/i);
  if (!match) {
    return null;
  }
  return `M${match[1].padStart(4, "0")}`;
}

function updateUrl(page, programId) {
  const url = new URL(window.location.href);
  url.searchParams.set("program", programId);
  window.history.replaceState({}, "", url.toString());
}

async function fetchJson(url, options = {}) {
  const response = await fetch(url, options);
  const contentType = response.headers.get("content-type") || "";
  const isJson = contentType.includes("application/json");
  const payload = isJson ? await response.json() : await response.text();
  if (!response.ok) {
    const message = isJson ? payload.detail || payload.message || JSON.stringify(payload) : payload;
    throw new Error(message);
  }
  return payload;
}

function createInfoBlock(label, value) {
  const block = document.createElement("div");
  block.className = "info-line";
  block.innerHTML = `<strong>${label}</strong><span>${value}</span>`;
  return block;
}

function buildContextPills(programSummary) {
  return [
    makePill(`Program ${programSummary.program_id}`, true),
    makePill(textOrFallback(programSummary.annotation)),
    makePill(textOrFallback(programSummary.cell_type_group)),
    makePill(textOrFallback(programSummary.category))
  ];
}

function renderContextRibbon(targetId, programSummary) {
  const node = document.getElementById(targetId);
  if (!node || !programSummary) {
    return;
  }
  node.innerHTML = "";
  buildContextPills(programSummary).forEach((pill) => node.appendChild(pill));
}

async function loadBrowserManifest() {
  if (GPD_BROWSER_STATE.manifest) {
    return GPD_BROWSER_STATE.manifest;
  }
  if (GPD_BROWSER_MANIFEST) {
    GPD_BROWSER_STATE.manifest = GPD_BROWSER_MANIFEST;
    const upper = new Map();
    Object.entries(GPD_BROWSER_MANIFEST.gene_index || {}).forEach(([gene, programs]) => {
      upper.set(gene.toUpperCase(), programs);
    });
    GPD_BROWSER_STATE.geneIndexUpper = upper;
    return GPD_BROWSER_MANIFEST;
  }
  if (!GPD_BROWSER_STATE.manifestPromise) {
    GPD_BROWSER_STATE.manifestPromise = fetchJson(GPD_SITE_CONFIG.browserManifestUrl).then((manifest) => {
      GPD_BROWSER_STATE.manifest = manifest;
      const upper = new Map();
      Object.entries(manifest.gene_index || {}).forEach(([gene, programs]) => {
        upper.set(gene.toUpperCase(), programs);
      });
      GPD_BROWSER_STATE.geneIndexUpper = upper;
      return manifest;
    });
  }
  return GPD_BROWSER_STATE.manifestPromise;
}

async function loadProgramDetail(programId) {
  if (GPD_BROWSER_STATE.detailCache.has(programId)) {
    return GPD_BROWSER_STATE.detailCache.get(programId);
  }
  const detail = await fetchJson(`${GPD_SITE_CONFIG.browserDetailBaseUrl}/${programId}.json`);
  GPD_BROWSER_STATE.detailCache.set(programId, detail);
  return detail;
}

function findProgramSummary(programs, programId) {
  return programs.find((program) => program.program_id === programId) || programs[0] || null;
}

function resolveGenePrograms(query) {
  if (!GPD_BROWSER_STATE.geneIndexUpper) {
    return [];
  }
  return GPD_BROWSER_STATE.geneIndexUpper.get(String(query || "").trim().toUpperCase()) || [];
}

function filterPrograms(programs, mode, query) {
  const trimmed = String(query || "").trim();
  if (!trimmed) {
    return {
      results: programs.slice(0, 25),
      message: `Showing the first 25 programs from the current GPD reference export (${programs.length} total).`
    };
  }

  if (mode === "program") {
    const canonical = canonicalProgramId(trimmed);
    const results = canonical
      ? programs.filter((program) => program.program_id === canonical)
      : programs.filter((program) => program.program_id.toLowerCase().includes(trimmed.toLowerCase()));
    return {
      results,
      message: canonical
        ? `Program search normalized "${trimmed}" to "${canonical}".`
        : `Program search matched ${results.length} program(s).`
    };
  }

  if (mode === "gene") {
    const programIds = resolveGenePrograms(trimmed);
    const resultMap = new Map(programs.map((program) => [program.program_id, program]));
    const results = programIds.map((programId) => resultMap.get(programId)).filter(Boolean);
    return {
      results,
      message: results.length
        ? `Gene search uses exact matching on gene symbols and returns programs already ranked by gene rank.`
        : `No exact program match was found for gene "${trimmed}".`
    };
  }

  const lower = trimmed.toLowerCase();
  const results = programs.filter((program) => {
    const tissues = (program.top_tissues || []).map((item) => item.tissue || "");
    const haystack = [
      program.annotation,
      program.category,
      program.cell_type_group,
      program.note,
      ...tissues
    ]
      .join(" ")
      .toLowerCase();
    return haystack.includes(lower);
  });
  return {
    results,
    message: `Context search matched ${results.length} program(s) across annotation, category, cell group, note, and tissue fields.`
  };
}

function renderBrowserSearchFeedback(message) {
  const node = document.getElementById("browser-search-feedback");
  if (node) {
    node.textContent = message;
  }
}

function renderBrowserResultCards(programs, selectedProgramId, onSelect) {
  const resultsNode = document.getElementById("browser-results");
  resultsNode.innerHTML = "";

  if (!programs.length) {
    resultsNode.appendChild(createInfoBlock("No results", "Adjust the query or switch search mode."));
    return;
  }

  programs.forEach((program) => {
    const card = document.createElement("button");
    card.type = "button";
    card.className = "result-card";
    if (program.program_id === selectedProgramId) {
      card.classList.add("is-selected");
    }
    card.innerHTML = `
      <h3>${program.display_program_id} · ${textOrFallback(program.annotation)}</h3>
      <p>${textOrFallback(program.annotation_summary?.dominant_implication, "Structured annotation summary will appear after loading the program detail asset.")}</p>
      <div class="meta-line">
        <span class="mini-pill">${textOrFallback(program.cell_type_group)}</span>
        <span class="mini-pill">${textOrFallback(program.category)}</span>
        <span class="mini-pill">${program.module_count.toLocaleString()} modules</span>
      </div>
    `;
    card.addEventListener("click", () => onSelect(program.program_id));
    resultsNode.appendChild(card);
  });
}

function renderAnnotationPanel(detail) {
  const node = document.getElementById("browser-program-annotation");
  node.innerHTML = "";

  const record = detail.annotation_record;
  if (!record) {
    node.innerHTML = `
      <strong>No stored interpretation</strong>
      <p>This program does not yet have a stored structured annotation in the migrated site reference.</p>
    `;
    return;
  }

  const summary = record.structured?.summary || {};
  const title = textOrFallback(summary.verdict_title, detail.program.annotation);
  const verdict = textOrFallback(summary.verdict, "Stored interpretation exists but has no short verdict text.");
  const meta = [
    textOrFallback(record.provider_label || record.provider),
    textOrFallback(record.model),
    textOrFallback(record.generated_at)
  ].join(" · ");

  node.innerHTML = `
    <strong>${title}</strong>
    <p>${verdict}</p>
    <small>${meta}</small>
  `;
}

function renderTissueStrip(tissues) {
  const node = document.getElementById("browser-tissue-strip");
  node.innerHTML = "";
  if (!tissues.length) {
    node.appendChild(createInfoBlock("Tissue coverage", "No tissue distribution is available for this program."));
    return;
  }

  tissues.slice(0, 10).forEach((item) => {
    const card = document.createElement("div");
    card.className = "tissue-card";
    card.innerHTML = `
      <strong>${textOrFallback(item.tissue)}</strong>
      <span>${Number(item.count || 0).toLocaleString()} linked modules${item.fraction ? ` · ${(item.fraction * 100).toFixed(1)}%` : ""}</span>
    `;
    node.appendChild(card);
  });
}

function renderModuleList(modules) {
  const node = document.getElementById("browser-module-list");
  node.innerHTML = "";

  if (!modules.length) {
    node.appendChild(createInfoBlock("Modules", "No representative module summary is available for this program."));
    return;
  }

  modules.forEach((module) => {
    const card = document.createElement("div");
    card.className = "module-card";
    const genes = (module.top_genes || []).slice(0, 8).join(", ");
    card.innerHTML = `
      <strong>${module.module_id}</strong>
      <span>${textOrFallback(module.dataset_title, module.dataset_key)} · ${textOrFallback(module.tissue)} · ${textOrFallback(module.disease)}</span>
      <div class="meta-line">
        <span class="mini-pill">${Number(module.module_size || 0).toLocaleString()} genes</span>
        <span class="mini-pill">${textOrFallback(module.cell_type_group)}</span>
      </div>
      <span>${textOrFallback(genes, "No top genes exported.")}</span>
    `;
    node.appendChild(card);
  });
}

async function renderBrowserProgram(programId, manifest) {
  const detail = await loadProgramDetail(programId);
  const program = detail.program;
  const summary = program.annotation_summary || detail.annotation_record?.structured?.summary || {};
  const title = textOrFallback(summary.verdict_title, program.annotation);

  document.getElementById("browser-program-title").textContent = `${program.display_program_id} · ${title}`;

  const tagNode = document.getElementById("browser-program-tags");
  tagNode.innerHTML = "";
  if (detail.annotation_record?.program_mode) {
    tagNode.appendChild(makePill(detail.annotation_record.program_mode, true));
  }
  if (detail.annotation_record?.confidence_level) {
    tagNode.appendChild(makePill(`Confidence ${detail.annotation_record.confidence_level}`));
  }
  tagNode.appendChild(makePill(textOrFallback(program.category)));

  const snapshotNode = document.getElementById("browser-program-snapshot");
  snapshotNode.innerHTML = "";
  [
    ["Annotation", textOrFallback(program.annotation)],
    ["Cell group", textOrFallback(program.cell_type_group)],
    ["Program size", `${Number(program.program_size || 0).toLocaleString()} genes`],
    ["Linked modules", `${Number(program.module_count || 0).toLocaleString()} modules`],
    ["Representative tissues", (program.top_tissues || []).slice(0, 4).map((item) => item.tissue).join(", ") || "Not available"],
    ["Note", textOrFallback(program.note, "No additional note")]
  ].forEach(([label, value]) => snapshotNode.appendChild(createInfoBlock(label, value)));

  renderAnnotationPanel(detail);
  document.getElementById("browser-cross-links").innerHTML = buildLinkRow(program.program_id);

  const geneNode = document.getElementById("browser-gene-strip");
  geneNode.innerHTML = "";
  (program.gene_frequency_profile || []).slice(0, 20).forEach((gene) => {
    const pill = document.createElement("div");
    pill.className = "gene-pill";
    pill.innerHTML = `
      <strong>${gene.symbol}</strong>
      <span>F ${Number(gene.sample_num || 0).toLocaleString()} · D ${Number(gene.degree || 0).toLocaleString()}</span>
    `;
    geneNode.appendChild(pill);
  });

  renderTissueStrip(program.tissue_distribution || []);
  renderModuleList(detail.representative_modules || []);
  renderContextRibbon("context-ribbon", program);
  updateUrl("browser", program.program_id);
}

async function renderBrowserPage() {
  const params = getParams();
  const manifest = await loadBrowserManifest();
  const programs = manifest.programs || [];
  const modeRow = document.getElementById("browser-mode-row");
  const searchInput = document.getElementById("browser-search-input");
  let currentMode = params.get("mode") || "program";
  let currentProgramId = canonicalProgramId(params.get("program")) || programs[0]?.program_id || "M0001";

  ["program", "gene", "context"].forEach((mode) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "mode-chip";
    button.textContent = mode;
    button.addEventListener("click", () => {
      currentMode = mode;
      updateModeButtons();
      renderResults();
    });
    modeRow.appendChild(button);
  });

  function updateModeButtons() {
    modeRow.querySelectorAll(".mode-chip").forEach((button) => {
      button.classList.toggle("is-active", button.textContent === currentMode);
    });
  }

  function selectProgram(programId) {
    currentProgramId = programId;
    renderResults();
    renderBrowserProgram(programId, manifest);
  }

  function renderResults() {
    const filtered = filterPrograms(programs, currentMode, searchInput.value);
    renderBrowserSearchFeedback(filtered.message);

    if (!filtered.results.some((program) => program.program_id === currentProgramId) && filtered.results.length) {
      currentProgramId = filtered.results[0].program_id;
      renderBrowserProgram(currentProgramId, manifest);
    }

    renderBrowserResultCards(filtered.results, currentProgramId, selectProgram);
  }

  searchInput.addEventListener("input", renderResults);

  updateModeButtons();
  renderResults();
  await renderBrowserProgram(currentProgramId, manifest);
}

function buildScoreSvg(plotPayload, programId) {
  const size = 920;
  const headerHeight = 12;
  const plotFrameSize = 840;
  const plotFrameX = (size - plotFrameSize) / 2;
  const plotFrameY = headerHeight + 16;
  const plotPadding = 22;
  const points = plotPayload.points || [];

  if (!points.length) {
    return `<div class="detail-note compact-note">No plot points were returned for ${programId}.</div>`;
  }

  const xs = points.map((point) => Number(point.x));
  const ys = points.map((point) => Number(point.y));
  const scoreMin = Number(plotPayload.score_min);
  const scoreMax = Number(plotPayload.score_max);
  const xMin = Math.min(...xs);
  const xMax = Math.max(...xs);
  const yMin = Math.min(...ys);
  const yMax = Math.max(...ys);
  const xRange = Math.max(xMax - xMin, 0);
  const yRange = Math.max(yMax - yMin, 0);
  // Keep x/y on the same scale so the plot preserves the true aspect ratio.
  // The shorter axis is centered and padded inside the square viewport.
  const sharedRange = Math.max(xRange, yRange, 1);
  const plotInnerSize = plotFrameSize - plotPadding * 2;
  const sharedScale = plotInnerSize / sharedRange;
  const scaledWidth = xRange * sharedScale;
  const scaledHeight = yRange * sharedScale;
  const xOffset = plotFrameX + plotPadding + (plotInnerSize - scaledWidth) / 2;
  const yOffset = plotFrameY + plotPadding + (plotInnerSize - scaledHeight) / 2;
  const radius = points.length > 12000 ? 1.9 : points.length > 6000 ? 2.3 : 3.05;

  function scaleX(value) {
    if (xRange === 0) {
      return plotFrameX + plotFrameSize / 2;
    }
    return xOffset + (value - xMin) * sharedScale;
  }

  function scaleY(value) {
    if (yRange === 0) {
      return plotFrameY + plotFrameSize / 2;
    }
    return yOffset + (yMax - value) * sharedScale;
  }

  function colorForScore(value) {
    const normalized = scoreMax === scoreMin ? 0.5 : (value - scoreMin) / (scoreMax - scoreMin);
    const hue = 207 - normalized * 54;
    const saturation = 58 + normalized * 10;
    const light = 82 - normalized * 42;
    return `hsl(${hue}, ${saturation}%, ${light}%)`;
  }

  const circles = points
    .map((point) => {
      const x = scaleX(Number(point.x)).toFixed(2);
      const y = scaleY(Number(point.y)).toFixed(2);
      const score = Number(point.score);
      const annotation = point.annotation ? String(point.annotation).trim() : "";
      const annotationAttr = annotation ? ` data-annotation="${escapeHtml(annotation)}"` : "";
      const pointClass = annotation ? "plot-point has-annotation" : "plot-point";
      return `<circle class="${pointClass}" cx="${x}" cy="${y}" r="${radius}" fill="${colorForScore(score)}" opacity="0.92"${annotationAttr} />`;
    })
    .join("");

  return `
    <div class="expression-plot-frame">
      <svg class="plot-svg" viewBox="0 0 ${size} ${size}" role="img" aria-label="${programId} expression plot">
        <rect x="${plotFrameX}" y="${plotFrameY}" width="${plotFrameSize}" height="${plotFrameSize}" rx="28" fill="rgba(241,248,251,0.96)" stroke="rgba(20,33,41,0.05)" />
        ${circles}
      </svg>
      <div class="expression-plot-tooltip" hidden></div>
    </div>
  `;
}

function initExpressionPlotInteractions() {
  const plotNode = document.getElementById("expression-plot");
  if (!plotNode) {
    return;
  }
  const tooltip = plotNode.querySelector(".expression-plot-tooltip");
  const points = plotNode.querySelectorAll(".plot-point.has-annotation");
  if (!tooltip || !points.length) {
    if (tooltip) {
      tooltip.hidden = true;
    }
    return;
  }

  let activePoint = null;

  function clearActivePoint() {
    if (activePoint) {
      activePoint.classList.remove("is-hovered");
      activePoint = null;
    }
  }

  function positionTooltip(event) {
    const bounds = plotNode.getBoundingClientRect();
    const tooltipBounds = tooltip.getBoundingClientRect();
    const offset = 16;
    const maxLeft = Math.max(12, bounds.width - tooltipBounds.width - 12);
    const maxTop = Math.max(12, bounds.height - tooltipBounds.height - 12);
    const left = Math.min(Math.max(12, event.clientX - bounds.left + offset), maxLeft);
    const top = Math.min(Math.max(12, event.clientY - bounds.top + offset), maxTop);
    tooltip.style.left = `${left}px`;
    tooltip.style.top = `${top}px`;
  }

  function showTooltip(event) {
    const annotation = event.currentTarget.dataset.annotation;
    if (!annotation) {
      return;
    }
    clearActivePoint();
    activePoint = event.currentTarget;
    activePoint.classList.add("is-hovered");
    tooltip.innerHTML = `<strong>Annotation</strong><span>${escapeHtml(annotation)}</span>`;
    tooltip.hidden = false;
    positionTooltip(event);
  }

  function hideTooltip() {
    clearActivePoint();
    tooltip.hidden = true;
  }

  points.forEach((point) => {
    point.addEventListener("mouseenter", showTooltip);
    point.addEventListener("mousemove", positionTooltip);
    point.addEventListener("mouseleave", hideTooltip);
  });
}

function syncExpressionColumnHeights() {
  const rail = document.querySelector(".expression-rail");
  const plotCard = document.querySelector(".expression-plot-card");
  const programCard = document.querySelector(".expression-program-card");
  const groupCard = document.querySelector(".expression-group-card");
  const geneCard = document.querySelector(".expression-gene-card");

  if (!rail || !plotCard || !programCard || !groupCard || !geneCard) {
    return;
  }

  if (window.innerWidth <= 1180) {
    rail.style.height = "";
    [programCard, groupCard, geneCard].forEach((node) => {
      node.style.height = "";
      node.style.minHeight = "";
    });
    return;
  }

  [programCard, groupCard, geneCard].forEach((node) => {
    node.style.height = "";
    node.style.minHeight = "";
  });

  const railStyle = window.getComputedStyle(rail);
  const gap = Number.parseFloat(railStyle.rowGap || railStyle.gap || "0") || 0;
  const targetHeight = Math.round(plotCard.getBoundingClientRect().height);
  if (!targetHeight) {
    return;
  }

  rail.style.height = `${targetHeight}px`;

  const programBody = Math.ceil(programCard.scrollHeight);
  const minProgramHeight = Math.max(108, Math.min(148, programBody + 6));
  const remaining = Math.max(240, targetHeight - gap * 2 - minProgramHeight);
  const half = Math.floor(remaining / 2);
  const otherHalf = remaining - half;

  programCard.style.height = `${minProgramHeight}px`;
  programCard.style.minHeight = `${minProgramHeight}px`;
  groupCard.style.height = `${half}px`;
  groupCard.style.minHeight = `${half}px`;
  geneCard.style.height = `${otherHalf}px`;
  geneCard.style.minHeight = `${otherHalf}px`;
}

function scheduleExpressionColumnSync() {
  requestAnimationFrame(() => {
    requestAnimationFrame(() => {
      syncExpressionColumnHeights();
    });
  });
}

function buildExpressionMetric(label, value, detail = "") {
  return `
    <div class="expression-metric">
      <span class="expression-metric-label">${label}</span>
      <strong>${value}</strong>
      ${detail ? `<small>${detail}</small>` : ""}
    </div>
  `;
}

function buildExpressionHeroTile(label, value) {
  return `
    <div class="expression-hero-tile">
      <span>${label}</span>
      <strong>${value}</strong>
    </div>
  `;
}

function setExpressionInlineMessage(node, content = "", tone = "info", allowHtml = false) {
  if (!node) {
    return;
  }
  if (!content) {
    node.hidden = true;
    node.removeAttribute("data-tone");
    node.textContent = "";
    return;
  }
  node.hidden = false;
  node.dataset.tone = tone;
  if (allowHtml) {
    node.innerHTML = content;
  } else {
    node.textContent = content;
  }
}

function renderExpressionHeroState(program, datasetSummary = null, scorePayload = null) {
  const node = document.getElementById("expression-hero-strip");
  if (!node) {
    return;
  }
  void program;
  void datasetSummary;
  void scorePayload;
  node.innerHTML = "";
}

function renderExpressionDemoNote(text, tone = "info") {
  const node = document.getElementById("expression-demo-note");
  if (!node) {
    return;
  }
  void text;
  void tone;
  node.innerHTML = "";
}

function renderExpressionPlotMeta(scorePayload, program) {
  void scorePayload;
  void program;
}

function renderExpressionDatasetInfo(payload) {
  const node = document.getElementById("expression-dataset-info");
  node.innerHTML = "";
  node.innerHTML = `
    <div class="expression-dataset-stat">
      <span>Name</span>
      <strong>${escapeHtml(textOrFallback(payload.filename))}</strong>
    </div>
    <div class="expression-dataset-stat">
      <span>Cells / spots</span>
      <strong>${Number(payload.n_obs || 0).toLocaleString()}</strong>
    </div>
    <div class="expression-dataset-stat">
      <span>Coordinates</span>
      <strong>${escapeHtml((payload.available_coordinates || []).join(", ") || "Not found")}</strong>
    </div>
    <div class="expression-dataset-stat">
      <span>Annotation</span>
      <strong>${escapeHtml(payload.annotation ? `${payload.annotation.category_count} groups` : "Not available")}</strong>
    </div>
  `;
}

function renderExpressionPlotLegend(scorePayload = null) {
  const node = document.getElementById("expression-plot-legend");
  if (!node) {
    return;
  }
  if (!scorePayload) {
    node.hidden = true;
    node.innerHTML = "";
    return;
  }
  const scoreSummary = scorePayload.score_summary || {};
  node.hidden = false;
  node.innerHTML = `
    <span class="expression-plot-legend-label">Score</span>
    <div class="expression-plot-legend-bar"></div>
    <div class="expression-plot-legend-range">
      <span>${Number(scoreSummary.min_score || 0).toFixed(2)}</span>
      <span>${Number(scoreSummary.max_score || 0).toFixed(2)}</span>
    </div>
  `;
}

function renderExpressionScoreSummary(scorePayload) {
  const summaryNode = document.getElementById("expression-summary");
  const scoreSummary = scorePayload.score_summary || {};
  const geneMatch = scorePayload.gene_match || {};
  summaryNode.innerHTML = `
    ${buildExpressionMetric("Mean", Number(scoreSummary.mean_score || 0).toFixed(3))}
    ${buildExpressionMetric("Range", `${Number(scoreSummary.min_score || 0).toFixed(2)} to ${Number(scoreSummary.max_score || 0).toFixed(2)}`)}
    ${buildExpressionMetric("Matched genes", `${geneMatch.matched_gene_count || 0}/${geneMatch.candidate_gene_count || 0}`)}
  `;
}

function renderExpressionGroupSummary(scorePayload) {
  const node = document.getElementById("expression-group-summary");
  node.innerHTML = "";

  if (!scorePayload.annotation_score_summary.length) {
    node.appendChild(createInfoBlock("Annotation groups", "No categorical `annotation` column was detected in this dataset."));
    return;
  }

  const rows = scorePayload.annotation_score_summary.slice(0, 8);
  const means = rows.map((row) => Number(row.mean_score));
  const minMean = Math.min(...means);
  const maxMean = Math.max(...means);

  node.innerHTML = rows
    .map((row) => {
      const mean = Number(row.mean_score);
      const width = maxMean === minMean ? 100 : 12 + (((mean - minMean) / (maxMean - minMean)) * 88);
      return `
        <div class="expression-group-row ${mean >= 0 ? "is-positive" : "is-negative"}">
          <div class="expression-group-head">
            <strong>${row.annotation}</strong>
            <span>${Number(row.n_obs).toLocaleString()} cells</span>
          </div>
          <div class="expression-group-track"><span style="width:${width.toFixed(1)}%"></span></div>
          <div class="expression-group-meta">mean ${mean.toFixed(3)} · median ${Number(row.median_score).toFixed(3)}</div>
        </div>
      `;
    })
    .join("");
}

function renderExpressionGeneMatch(scorePayload) {
  const node = document.getElementById("expression-gene-match");
  node.innerHTML = "";

  const matchedGenes = scorePayload.gene_match?.matched_genes || [];
  if (!matchedGenes.length) {
    node.appendChild(createInfoBlock("Matched genes", "No program genes matched the current score matrix."));
    return;
  }

  node.innerHTML = matchedGenes
    .slice(0, 16)
    .map(
      (row) => `
        <div class="expression-gene-chip">
          <strong>${row.symbol}</strong>
          <span>Rank ${row.rank} · F ${Number(row.sample_num).toLocaleString()} · D ${Number(row.degree).toLocaleString()}</span>
        </div>
      `
    )
    .join("");
}

async function checkExpressionApiAvailable() {
  if (GPD_SITE_CONFIG.apiBase) {
    try {
      await fetchJson(getApiHealthUrl(GPD_SITE_CONFIG.apiBase));
      return true;
    } catch (error) {
      GPD_SITE_CONFIG.apiBase = null;
    }
  }

  for (const candidate of buildApiBaseCandidates()) {
    try {
      await fetchJson(getApiHealthUrl(candidate));
      GPD_SITE_CONFIG.apiBase = candidate;
      try {
        window.localStorage.setItem("gpd_api_base", candidate);
      } catch (storageError) {
        // Ignore localStorage failures in restrictive browser contexts.
      }
      return true;
    } catch (error) {
      // Try the next candidate.
    }
  }

  return false;
}

function getBundledExpressionUpload(uploadId) {
  if (!GPD_EXPRESSION_DEMO?.uploads || !uploadId) {
    return null;
  }
  return GPD_EXPRESSION_DEMO.uploads[uploadId] || null;
}

function renderExpressionIdlePanels(program = null) {
  document.getElementById("expression-plot").innerHTML = `
    <div class="plot-placeholder">
      <strong>Program map will appear here</strong>
      <span>Load one <code>.h5ad</code> file, then browse any program from the same dataset.</span>
    </div>
  `;
  document.getElementById("expression-dataset-info").innerHTML = `
    <div class="expression-dataset-stat expression-dataset-stat-placeholder">
      <strong>Waiting for dataset</strong>
      <span>Name, coordinates, size, and annotation details will appear here.</span>
    </div>
  `;
  document.getElementById("expression-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Waiting for program view</strong>
      <span>Mean score, matched genes, and score range will appear here.</span>
    </div>
  `;
  document.getElementById("expression-group-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Optional group summary</strong>
      <span>Shown when a categorical <code>annotation</code> column is available.</span>
    </div>
  `;
  document.getElementById("expression-gene-match").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Waiting for program view</strong>
      <span>Matched genes from the selected program will appear here.</span>
    </div>
  `;
  if (program) {
    renderExpressionHeroState(program, null, null);
  }
  renderExpressionDemoNote("", "info");
  renderExpressionPlotLegend(null);
  scheduleExpressionColumnSync();
}

function renderExpressionScoreFailure(program, message) {
  document.getElementById("expression-plot").innerHTML = `
    <div class="plot-placeholder">
      <strong>${program.program_id} could not be displayed</strong>
      <span>${message}</span>
    </div>
  `;
  document.getElementById("expression-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>No program view</strong>
      <span>The backend did not return a valid view for this program.</span>
    </div>
  `;
  document.getElementById("expression-group-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>No group summary</strong>
      <span>Annotation-level program scores could not be read for this request.</span>
    </div>
  `;
  document.getElementById("expression-gene-match").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>No matched genes</strong>
      <span>Matched-gene metadata could not be loaded for the current dataset.</span>
    </div>
  `;
  renderExpressionPlotMeta(null, program);
  renderExpressionPlotLegend(null);
}

async function renderExpressionPage() {
  const manifest = await loadBrowserManifest();
  const params = getParams();
  let currentProgram = findProgramSummary(manifest.programs, canonicalProgramId(params.get("program")) || "M0011");
  let currentUploadId = null;
  let currentFile = null;
  let apiAvailable = false;
  let currentDatasetSummary = null;
  let currentScorePayload = null;
  let currentPrepareSummary = null;
  const defaultBundledUploadId = GPD_EXPRESSION_DEMO?.default_upload_id || null;

  const programSelect = document.getElementById("expression-program-select");
  const fileInput = document.getElementById("expression-file-input");
  const inspectButton = document.getElementById("expression-inspect-button");
  const uploadStatus = document.getElementById("expression-upload-status");
  const runStatus = document.getElementById("expression-run-status");

  manifest.programs.forEach((program) => {
    const option = document.createElement("option");
    option.value = program.program_id;
    option.textContent = `${program.display_program_id} · ${textOrFallback(program.annotation)}`;
    if (program.program_id === currentProgram.program_id) {
      option.selected = true;
    }
    programSelect.appendChild(option);
  });

  function renderProgramMeta(program) {
    currentProgram = program;
    document.getElementById("expression-program-title").textContent = `${program.display_program_id} · ${textOrFallback(program.annotation)}`;
    renderExpressionHeroState(program, currentDatasetSummary, currentScorePayload);
    renderExpressionPlotMeta(currentScorePayload, program);
    updateUrl("expression", program.program_id);
  }

  async function prepareProgramCache({ force = false } = {}) {
    if (!currentUploadId) {
      setExpressionInlineMessage(runStatus, "Load one dataset first.", "info");
      return false;
    }
    inspectButton.disabled = true;
    setExpressionInlineMessage(
      runStatus,
      force
      ? "Refreshing program scores for the active dataset..."
      : "Preparing program scores for the active dataset...",
      "info"
    );
    try {
      const response = await fetchJson(getApiUrl("/expression/prepare"), {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          upload_id: currentUploadId,
          force
        })
      });
      currentPrepareSummary = response.payload;
      currentDatasetSummary = response.payload.dataset_summary;
      currentScorePayload = null;
      renderExpressionHeroState(currentProgram, currentDatasetSummary, null);
      renderExpressionDemoNote(
        currentDatasetSummary.annotation_note
          || `Dataset ${currentDatasetSummary.filename} is ready for program browsing.`,
        currentFile ? "live" : "info"
      );
      renderExpressionPlotMeta(null, currentProgram);
      renderExpressionPlotLegend(null);
      renderExpressionDatasetInfo(currentDatasetSummary);
      renderExpressionGroupSummary({ annotation_score_summary: [] });
      renderExpressionGeneMatch({ gene_match: { matched_genes: [] } });
      scheduleExpressionColumnSync();
      setExpressionInlineMessage(uploadStatus, "", "info");
      setExpressionInlineMessage(
        runStatus,
        `Prepared ${response.payload.ready_program_count}/${response.payload.program_count} programs. Loading ${currentProgram.program_id}...`,
        "info"
      );
      return true;
    } catch (error) {
      currentPrepareSummary = null;
      renderExpressionScoreFailure(currentProgram, error.message);
      setExpressionInlineMessage(runStatus, `Program preparation failed: ${error.message}`, "error");
      return false;
    } finally {
      inspectButton.disabled = !apiAvailable;
    }
  }

  async function loadPreparedProgram() {
    if (!currentUploadId) {
      setExpressionInlineMessage(runStatus, "Load one dataset before selecting a program.", "info");
      return false;
    }
    setExpressionInlineMessage(runStatus, `Loading ${currentProgram.program_id}...`, "info");
    try {
      const response = await fetchJson(
        `${getApiUrl(`/expression/program/${encodeURIComponent(currentUploadId)}/${encodeURIComponent(currentProgram.program_id)}`)}`
      );
      const payload = response.payload;
      currentDatasetSummary = payload.dataset_summary;
      currentScorePayload = payload;
      renderExpressionHeroState(currentProgram, currentDatasetSummary, currentScorePayload);
      renderExpressionDemoNote(
        currentDatasetSummary.annotation_note
          || `Dataset ${currentDatasetSummary.filename} is ready for program browsing.`,
        currentFile ? "live" : "info"
      );
      renderExpressionPlotMeta(payload, currentProgram);
      renderExpressionPlotLegend(payload);
      document.getElementById("expression-plot").innerHTML = buildScoreSvg(payload.plot_payload, currentProgram.program_id);
      initExpressionPlotInteractions();
      renderExpressionDatasetInfo(payload.dataset_summary);
      renderExpressionScoreSummary(payload);
      renderExpressionGroupSummary(payload);
      renderExpressionGeneMatch(payload);
      scheduleExpressionColumnSync();
      if (payload.cache_status === "ready") {
        setExpressionInlineMessage(uploadStatus, "", "info");
        setExpressionInlineMessage(runStatus, "", "info");
      } else if (payload.cache_status === "empty_match") {
        setExpressionInlineMessage(uploadStatus, "", "info");
        setExpressionInlineMessage(runStatus, `${currentProgram.program_id} has no matched genes in this dataset.`, "warning");
      } else {
        setExpressionInlineMessage(uploadStatus, "", "info");
        setExpressionInlineMessage(runStatus, `${currentProgram.program_id} has limited matched-gene support in this dataset.`, "warning");
      }
      return true;
    } catch (error) {
      currentScorePayload = null;
      renderExpressionScoreFailure(currentProgram, error.message);
      setExpressionInlineMessage(runStatus, `Program view failed: ${error.message}`, "error");
      return false;
    }
  }

  async function attachBundledDataset(program) {
    const defaultUpload = getBundledExpressionUpload(defaultBundledUploadId);
    currentUploadId = defaultBundledUploadId;
    currentDatasetSummary = defaultUpload?.inspect || null;
    currentPrepareSummary = defaultUpload?.prepare || null;
    currentScorePayload = null;
    renderExpressionHeroState(program, currentDatasetSummary, null);
    if (currentDatasetSummary) {
      renderExpressionDatasetInfo(currentDatasetSummary);
      renderExpressionDemoNote(
        currentDatasetSummary.annotation_note
          || `Dataset ${currentDatasetSummary.filename} is ready to browse.`,
        "info"
      );
      setExpressionInlineMessage(uploadStatus, "", "info");
    } else {
      renderExpressionIdlePanels(program);
    }
    if (!apiAvailable) {
      setExpressionInlineMessage(runStatus, "The local API is required to load datasets and draw program views.", "warning");
      setExpressionInlineMessage(uploadStatus, "Start the local API to enable uploads and program views.", "info");
      return;
    }
    const prepared = await prepareProgramCache({ force: false });
    if (prepared) {
      await loadPreparedProgram();
    }
  }

  async function inspectCurrentFile() {
    if (!currentFile) {
      setExpressionInlineMessage(uploadStatus, "Choose one .h5ad file first.", "warning");
      return;
    }
    inspectButton.disabled = true;
    setExpressionInlineMessage(uploadStatus, `Reading ${currentFile.name}...`, "info");
    try {
      const form = new FormData();
      form.append("file", currentFile);
      const response = await fetchJson(getApiUrl("/expression/inspect"), {
        method: "POST",
        body: form
      });
      currentUploadId = response.payload.upload_id;
      currentDatasetSummary = response.payload;
      currentPrepareSummary = null;
      currentScorePayload = null;
      renderExpressionHeroState(currentProgram, currentDatasetSummary, null);
      renderExpressionDemoNote(
        response.payload.annotation_note
          || `Dataset ${response.payload.filename} is ready.`,
        "live"
      );
      renderExpressionPlotMeta(null, currentProgram);
      renderExpressionPlotLegend(null);
      renderExpressionDatasetInfo(response.payload);
      renderExpressionGroupSummary({ annotation_score_summary: [] });
      renderExpressionGeneMatch({ gene_match: { matched_genes: [] } });
      scheduleExpressionColumnSync();
      setExpressionInlineMessage(uploadStatus, `Loaded ${response.payload.filename}. Preparing program views...`, "info");
      const prepared = await prepareProgramCache({ force: true });
      if (prepared) {
        await loadPreparedProgram();
      }
    } catch (error) {
      currentPrepareSummary = null;
      currentScorePayload = null;
      setExpressionInlineMessage(uploadStatus, `Could not load dataset: ${error.message}`, "error");
      setExpressionInlineMessage(runStatus, "No dataset is active.", "warning");
    } finally {
      inspectButton.disabled = !apiAvailable;
    }
  }

  fileInput.addEventListener("change", (event) => {
    currentFile = event.target.files?.[0] || null;
    currentUploadId = currentFile ? null : defaultBundledUploadId;
    currentDatasetSummary = null;
    currentPrepareSummary = null;
    currentScorePayload = null;
    inspectButton.disabled = !apiAvailable;
    renderExpressionIdlePanels(currentProgram);
    setExpressionInlineMessage(uploadStatus, currentFile
      ? `${currentFile.name} selected. Click Load dataset to continue.`
      : apiAvailable
        ? "Open one dataset to begin."
        : "Start the local API to load datasets.", "info");
    if (currentFile) {
      renderExpressionDemoNote(
        `Selected file: ${currentFile.name}. Click Load dataset to begin.`,
        "live"
      );
    }
    if (!currentFile) {
      attachBundledDataset(currentProgram);
    }
  });

  inspectButton.addEventListener("click", inspectCurrentFile);
  programSelect.addEventListener("change", async (event) => {
    const selected = findProgramSummary(manifest.programs, event.target.value);
    renderProgramMeta(selected);
    if (currentUploadId) {
      setExpressionInlineMessage(runStatus, `Loading ${selected.program_id}...`, "info");
      await loadPreparedProgram();
    } else if (!currentFile) {
      await attachBundledDataset(selected);
    }
  });

  apiAvailable = await checkExpressionApiAvailable();
  inspectButton.disabled = !apiAvailable;
  renderProgramMeta(currentProgram);
  renderExpressionIdlePanels(currentProgram);
  window.addEventListener("resize", syncExpressionColumnHeights);
  if (defaultBundledUploadId) {
    await attachBundledDataset(currentProgram);
  } else if (!apiAvailable) {
    setExpressionInlineMessage(uploadStatus, "Start the local API to load datasets and open program views.", "info");
    setExpressionInlineMessage(runStatus, "No dataset is loaded.", "warning");
  }
}

async function renderGwasPage() {
  const manifest = await loadBrowserManifest();
  const params = getParams();
  const requestedProgramId = canonicalProgramId(params.get("program"));
  const firstAssociatedProgramId =
    Object.entries(GPD_DISEASE_REFERENCE?.by_program || {}).find(([, rows]) => Array.isArray(rows) && rows.length)?.[0]
    || "M0001";
  let currentProgram = findProgramSummary(manifest.programs, requestedProgramId || firstAssociatedProgramId);
  let currentSystem = "all";
  let selectedTrait = null;

  renderContextRibbon("gwas-context-ribbon", currentProgram);

  const programSelect = document.getElementById("gwas-program-select");
  const systemSelect = document.getElementById("gwas-system-select");

  manifest.programs.forEach((program) => {
    const option = document.createElement("option");
    option.value = program.program_id;
    option.textContent = `${program.display_program_id} · ${textOrFallback(program.annotation)}`;
    if (program.program_id === currentProgram.program_id) {
      option.selected = true;
    }
    programSelect.appendChild(option);
  });

  if (GPD_DISEASE_REFERENCE?.systems?.length) {
    GPD_DISEASE_REFERENCE.systems.forEach((row) => {
      const option = document.createElement("option");
      option.value = row.system;
      option.textContent = row.system_label;
      systemSelect.appendChild(option);
    });
  }

  function renderRequirements(program) {
    const list = document.getElementById("gwas-trait-list");
    const detailNode = document.getElementById("gwas-detail");
    list.innerHTML = "";
    GPD_DISEASE_DATA_REQUIREMENTS.forEach((item) => {
      const card = document.createElement("div");
      card.className = "result-card gwas-requirement-card";
      card.innerHTML = `
        <h3>${item.field}</h3>
        <p>${item.detail}</p>
      `;
      list.appendChild(card);
    });

    detailNode.innerHTML = `
      <strong>${program.display_program_id} is selected, but no disease association runtime table is attached yet.</strong>
      <p>The production disease page should read a cleaned Fig5-derived enrichment long table plus trait metadata.</p>
      <p><strong>Minimum usable fields:</strong> program_id, trait, disease_group or system, cell_type, effect_ratio or enrichment score, p_value, q_value, and n_overlap.</p>
      <p><strong>Recommended next step:</strong> provide the exported Fig5 long table and trait metadata table so this page can replace the current contract panel with a real browse + detail view.</p>
    `;
  }

  function updateTraitDetail(trait) {
    selectedTrait = trait;
    const detailNode = document.getElementById("gwas-detail");
    if (!trait) {
      detailNode.innerHTML = "<strong>No matching associations</strong><p>Adjust the system filter or select a different program.</p>";
      return;
    }
    detailNode.innerHTML = `
      <strong>${trait.trait}</strong>
      <p><strong>System:</strong> ${textOrFallback(trait.system_label)}</p>
      <p><strong>Trait category:</strong> ${textOrFallback(trait.trait_category)}</p>
      <p><strong>Program:</strong> ${textOrFallback(trait.program_label, trait.display_program_id)}</p>
      <p><strong>Cell context:</strong> ${textOrFallback(trait.cell_type)}</p>
      <p><strong>FDR:</strong> ${trait.q_value.toExponential(3)} · <strong>-log10(FDR):</strong> ${trait.log10_q.toFixed(2)}</p>
      <p><strong>Effect ratio:</strong> ${trait.effect_ratio.toFixed(2)} · <strong>Odds ratio:</strong> ${trait.odds_ratio.toFixed(2)}</p>
      <p><strong>Overlap:</strong> ${trait.n_overlap}/${trait.n_prog_genes} program genes · <strong>Panel:</strong> ${textOrFallback(trait.panel)}</p>
      <p><strong>Representative tissues:</strong> ${textOrFallback(trait.tissues)}</p>
    `;
  }

  function renderRealDiseaseData(program) {
    const list = document.getElementById("gwas-trait-list");
    const rows = (GPD_DISEASE_REFERENCE.by_program?.[program.program_id] || [])
      .filter((row) => currentSystem === "all" || row.system === currentSystem);

    list.innerHTML = "";
    document.getElementById("gwas-program-title").textContent =
      `${program.display_program_id} · ${rows.length.toLocaleString()} trait associations`;

    if (!rows.length) {
      updateTraitDetail(null);
      list.appendChild(createInfoBlock("No associations", "No disease associations matched the current program and system filter."));
      return;
    }

    if (!selectedTrait || !rows.some((row) => row.trait === selectedTrait.trait && row.system === selectedTrait.system)) {
      selectedTrait = rows[0];
    }

    rows.slice(0, 80).forEach((trait) => {
      const row = document.createElement("button");
      row.type = "button";
      row.className = "trait-row";
      if (selectedTrait && trait.trait === selectedTrait.trait && trait.system === selectedTrait.system) {
        row.classList.add("is-selected");
      }
      row.innerHTML = `
        <h3>${trait.trait}</h3>
        <p>${textOrFallback(trait.system_label)} · ${textOrFallback(trait.trait_category)} · FDR ${trait.q_value.toExponential(2)}</p>
        <span class="trait-bar"><span style="width:${Math.min(100, Math.max(6, Math.round((trait.log10_q_capped / 10) * 100)))}%"></span></span>
      `;
      row.addEventListener("click", () => {
        updateTraitDetail(trait);
        renderRealDiseaseData(program);
      });
      list.appendChild(row);
    });

    updateTraitDetail(selectedTrait);
  }

  function renderProgram(program) {
    currentProgram = program;
    document.getElementById("gwas-cross-links").innerHTML = buildLinkRow(program.program_id);
    renderContextRibbon("gwas-context-ribbon", program);
    updateUrl("gwas", program.program_id);
    if (GPD_DISEASE_REFERENCE?.by_program) {
      renderRealDiseaseData(program);
    } else {
      document.getElementById("gwas-program-title").textContent = `${program.display_program_id} · data contract pending`;
      renderRequirements(program);
    }
  }

  programSelect.addEventListener("change", (event) => renderProgram(findProgramSummary(manifest.programs, event.target.value)));
  systemSelect.addEventListener("change", (event) => {
    currentSystem = event.target.value;
    renderProgram(currentProgram);
  });
  renderProgram(currentProgram);
}

document.addEventListener("DOMContentLoaded", async () => {
  const pageName = getPageName();
  markActiveNav(pageName);

  if (pageName === "browser") {
    await renderBrowserPage();
  } else if (pageName === "expression") {
    await renderExpressionPage();
  } else if (pageName === "gwas") {
    await renderGwasPage();
  }
});
