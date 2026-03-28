const GPD_SITE_CONFIG = {
  browserManifestUrl: "assets/data/browser/browser_manifest.json",
  browserDetailBaseUrl: "assets/data/browser/program_details",
  apiBase: window.GPD_API_BASE || window.localStorage.getItem("gpd_api_base") || "/api"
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

function getApiHealthUrl() {
  if (GPD_SITE_CONFIG.apiBase === "/api") {
    return "/api/health";
  }
  return `${GPD_SITE_CONFIG.apiBase}/health`;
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
  const width = 920;
  const height = 540;
  const padding = 54;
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
  const radius = points.length > 12000 ? 1.7 : points.length > 6000 ? 2.1 : 2.7;

  function scaleX(value) {
    if (xMax === xMin) {
      return width / 2;
    }
    return padding + ((value - xMin) / (xMax - xMin)) * (width - padding * 2);
  }

  function scaleY(value) {
    if (yMax === yMin) {
      return height / 2;
    }
    return height - padding - ((value - yMin) / (yMax - yMin)) * (height - padding * 2);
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
      return `<circle class="plot-point" cx="${x}" cy="${y}" r="${radius}" fill="${colorForScore(score)}" opacity="0.86" />`;
    })
    .join("");

  return `
    <svg viewBox="0 0 ${width} ${height}" role="img" aria-label="${programId} expression plot">
      <defs>
        <linearGradient id="expression-score-gradient" x1="0%" y1="0%" x2="100%" y2="0%">
          <stop offset="0%" stop-color="hsl(207, 48%, 82%)" />
          <stop offset="50%" stop-color="hsl(184, 62%, 70%)" />
          <stop offset="100%" stop-color="hsl(153, 70%, 48%)" />
        </linearGradient>
      </defs>
      <rect x="18" y="18" width="${width - 36}" height="${height - 36}" rx="30" fill="rgba(255,255,255,0.62)" stroke="rgba(20,33,41,0.08)" />
      <rect x="34" y="34" width="${width - 68}" height="${height - 68}" rx="24" fill="rgba(241,248,251,0.84)" stroke="rgba(20,33,41,0.06)" />
      <text class="plot-title" x="52" y="66">${programId} projection · ${plotPayload.coordinate_key} · ${points.length.toLocaleString()} plotted points</text>
      <rect x="${width - 226}" y="58" width="120" height="10" rx="999" fill="url(#expression-score-gradient)" opacity="0.96" />
      <text class="plot-legend-label" x="${width - 258}" y="67">low</text>
      <text class="plot-legend-label" x="${width - 96}" y="67">high</text>
      ${circles}
    </svg>
  `;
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

function renderExpressionHeroState(program, datasetSummary = null, scorePayload = null) {
  const node = document.getElementById("expression-hero-strip");
  if (!node) {
    return;
  }

  const tiles = [
    ["Program", `${program.display_program_id} · ${textOrFallback(program.annotation)}`],
    ["Mode", textOrFallback(program.annotation_summary?.program_mode, program.category)],
    ["Cells", datasetSummary ? Number(datasetSummary.n_obs || 0).toLocaleString() : "Bundled demo"],
    [
      "Annotation",
      datasetSummary?.annotation
        ? `${datasetSummary.annotation.category_count} groups`
        : textOrFallback(program.cell_type_group),
    ],
  ];

  if (scorePayload?.gene_match) {
    tiles.push([
      "Matched genes",
      `${scorePayload.gene_match.matched_gene_count}/${scorePayload.gene_match.candidate_gene_count}`,
    ]);
  }

  node.innerHTML = tiles.map(([label, value]) => buildExpressionHeroTile(label, value)).join("");
}

function renderExpressionDemoNote(text, tone = "info") {
  const node = document.getElementById("expression-demo-note");
  if (!node) {
    return;
  }
  node.className = `expression-note-card ${tone}`;
  node.innerHTML = `<strong>${tone === "live" ? "Live dataset" : "Bundled demo"}</strong><span>${text}</span>`;
}

function renderExpressionPlotMeta(scorePayload, program) {
  const node = document.getElementById("expression-plot-meta");
  if (!node) {
    return;
  }

  if (!scorePayload) {
    node.innerHTML = `
      <div class="expression-plot-meta-row">
        ${buildExpressionMetric("Program", program.display_program_id, textOrFallback(program.annotation_summary?.dominant_implication, program.annotation))}
        ${buildExpressionMetric("View", "Ready", "Choose a dataset or keep the bundled PBMC projection.")}
      </div>
    `;
    return;
  }

  const scoreSummary = scorePayload.score_summary || {};
  node.innerHTML = `
    <div class="expression-plot-meta-row">
      ${buildExpressionMetric("Range", `${Number(scoreSummary.min_score || 0).toFixed(2)} to ${Number(scoreSummary.max_score || 0).toFixed(2)}`, `${scorePayload.plot_payload.point_count.toLocaleString()} plotted cells`)}
      ${buildExpressionMetric("Coordinate", textOrFallback(scorePayload.plot_payload.coordinate_key), scorePayload.dataset_summary?.matrix_source === "raw" ? "Scored on raw counts" : "Scored on X matrix")}
      ${buildExpressionMetric("Top group", textOrFallback(scorePayload.annotation_score_summary?.[0]?.annotation, "Not available"), scorePayload.annotation_score_summary?.length ? `${Number(scorePayload.annotation_score_summary[0].mean_score).toFixed(3)} mean score` : "No group summary")}
    </div>
  `;
}

function renderExpressionDatasetInfo(payload) {
  const node = document.getElementById("expression-dataset-info");
  node.innerHTML = "";
  const rows = [
    ["Filename", textOrFallback(payload.filename)],
    ["Cells / spots", Number(payload.n_obs || 0).toLocaleString()],
    ["Genes", Number(payload.n_vars || 0).toLocaleString()],
    ["Score matrix", `${textOrFallback(payload.matrix_source, "X")} · ${Number(payload.score_gene_universe || 0).toLocaleString()} genes`],
    ["Coordinates", (payload.available_coordinates || []).join(", ") || "Not found"],
    ["Selected coordinate", textOrFallback(payload.selected_coordinate)],
    ["Annotation column", payload.annotation ? `annotation (${payload.annotation.category_count} categories)` : "Not available"]
  ];
  if (payload.annotation_note) {
    rows.push(["Annotation note", payload.annotation_note]);
  }
  rows.forEach(([label, value]) => node.appendChild(createInfoBlock(label, value)));
}

function renderExpressionScoreSummary(scorePayload) {
  const summaryNode = document.getElementById("expression-summary");
  const scoreSummary = scorePayload.score_summary || {};
  const geneMatch = scorePayload.gene_match || {};
  summaryNode.innerHTML = `
    ${buildExpressionMetric("Mean score", Number(scoreSummary.mean_score || 0).toFixed(3), "Across all plotted cells")}
    ${buildExpressionMetric("Median score", Number(scoreSummary.median_score || 0).toFixed(3), "Robust center of the score distribution")}
    ${buildExpressionMetric("Score range", `${Number(scoreSummary.min_score || 0).toFixed(2)} to ${Number(scoreSummary.max_score || 0).toFixed(2)}`, "Minimum to maximum observed score")}
    ${buildExpressionMetric("Matched genes", `${geneMatch.matched_gene_count || 0}/${geneMatch.candidate_gene_count || 0}`, `${geneMatch.exact_matches || 0} exact · ${geneMatch.uppercase_matches || 0} uppercase fallback`)}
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
  try {
    await fetchJson(getApiHealthUrl());
    return true;
  } catch (error) {
    return false;
  }
}

function getBundledExpressionUpload(uploadId) {
  if (!GPD_EXPRESSION_DEMO?.uploads || !uploadId) {
    return null;
  }
  return GPD_EXPRESSION_DEMO.uploads[uploadId] || null;
}

function getBundledExpressionDemo(programId) {
  if (!GPD_EXPRESSION_DEMO?.uploads) {
    return null;
  }

  const orderedUploadIds = [];
  if (GPD_EXPRESSION_DEMO.default_upload_id && GPD_EXPRESSION_DEMO.uploads[GPD_EXPRESSION_DEMO.default_upload_id]) {
    orderedUploadIds.push(GPD_EXPRESSION_DEMO.default_upload_id);
  }
  Object.keys(GPD_EXPRESSION_DEMO.uploads).forEach((uploadId) => {
    if (!orderedUploadIds.includes(uploadId)) {
      orderedUploadIds.push(uploadId);
    }
  });

  for (const uploadId of orderedUploadIds) {
    const uploadRecord = GPD_EXPRESSION_DEMO.uploads[uploadId];
    if (uploadRecord?.programs?.[programId]) {
      return {
        upload_id: uploadId,
        inspect: uploadRecord.inspect,
        payload: uploadRecord.programs[programId],
      };
    }
  }
  return null;
}

function renderBundledExpressionDemo(program) {
  const demo = getBundledExpressionDemo(program.program_id);
  if (!demo) {
    return false;
  }

  renderExpressionHeroState(program, demo.payload.dataset_summary, demo.payload);
  renderExpressionDemoNote(
    demo.payload.dataset_summary?.annotation_note
      || `Bundled run loaded from ${textOrFallback(demo.inspect?.filename, demo.payload.dataset_summary?.filename)}.`,
    "info"
  );
  renderExpressionDatasetInfo(demo.payload.dataset_summary);
  renderExpressionScoreSummary(demo.payload);
  renderExpressionGroupSummary(demo.payload);
  renderExpressionGeneMatch(demo.payload);
  renderExpressionPlotMeta(demo.payload, program);
  document.getElementById("expression-plot").innerHTML = buildScoreSvg(demo.payload.plot_payload, program.program_id);
  document.getElementById("expression-upload-status").innerHTML =
    `Bundled sample run loaded from <code>${textOrFallback(demo.inspect?.filename, demo.payload.dataset_summary?.filename)}</code>. This reference PBMC demo can be replaced by uploading a different <code>.h5ad</code>.`;
  document.getElementById("expression-run-status").textContent =
    `${program.program_id} is showing a bundled sample projection on ${demo.payload.plot_payload.coordinate_key}.`;
  return true;
}

function renderExpressionIdlePanels(program = null) {
  document.getElementById("expression-plot").innerHTML = `
    <div class="plot-placeholder">
      <strong>Program map will appear here</strong>
      <span>Inspect one <code>.h5ad</code> file, then run a program score.</span>
    </div>
  `;
  document.getElementById("expression-plot-meta").innerHTML = program
    ? `
      <div class="expression-plot-meta-row">
        ${buildExpressionMetric("Program", program.display_program_id, textOrFallback(program.annotation))}
        ${buildExpressionMetric("View", "Idle", "Inspect a dataset or keep the bundled demo projection.")}
      </div>
    `
    : "";
  document.getElementById("expression-dataset-info").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Waiting for file inspection</strong>
      <span>Filename, matrix source, coordinate keys, and annotation detection will appear after inspection.</span>
    </div>
  `;
  document.getElementById("expression-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Waiting for score output</strong>
      <span>Mean score, matched genes, and score range will appear after one program run.</span>
    </div>
  `;
  document.getElementById("expression-group-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Optional group summary</strong>
      <span>If <code>annotation</code> exists and is categorical, group-level program scores will appear here.</span>
    </div>
  `;
  document.getElementById("expression-gene-match").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>Waiting for score output</strong>
      <span>Matched genes from the selected program will appear here after one score run.</span>
    </div>
  `;
  if (program) {
    renderExpressionHeroState(program, null, null);
  }
  renderExpressionDemoNote(
    "The default state is a labeled PBMC projection. Upload a different h5ad only when you want to replace that reference view.",
    "info"
  );
}

function renderExpressionScoreFailure(program, message) {
  document.getElementById("expression-plot").innerHTML = `
    <div class="plot-placeholder">
      <strong>${program.program_id} could not be projected</strong>
      <span>${message}</span>
    </div>
  `;
  document.getElementById("expression-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>No score output</strong>
      <span>The backend did not return a valid score payload for this program.</span>
    </div>
  `;
  document.getElementById("expression-group-summary").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>No group summary</strong>
      <span>Annotation-level program scores could not be computed for this request.</span>
    </div>
  `;
  document.getElementById("expression-gene-match").innerHTML = `
    <div class="info-line placeholder-line">
      <strong>No matched genes</strong>
      <span>Program genes did not produce a valid score payload for the current dataset.</span>
    </div>
  `;
  renderExpressionPlotMeta(null, program);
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
  const defaultBundledUploadId = GPD_EXPRESSION_DEMO?.default_upload_id || null;

  const programSelect = document.getElementById("expression-program-select");
  const coordinateSelect = document.getElementById("expression-coordinate-select");
  const fileInput = document.getElementById("expression-file-input");
  const inspectButton = document.getElementById("expression-inspect-button");
  const scoreButton = document.getElementById("expression-score-button");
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
    const pills = document.getElementById("expression-meta-pills");
    pills.innerHTML = "";
    pills.append(
      makePill(textOrFallback(program.annotation_summary?.program_mode, program.category), true),
      makePill(textOrFallback(program.cell_type_group)),
      makePill(`${Number(program.module_count || 0).toLocaleString()} modules`)
    );
    document.getElementById("expression-cross-links").innerHTML = buildLinkRow(program.program_id);
    renderContextRibbon("expression-context-ribbon", program);
    renderExpressionHeroState(program, currentDatasetSummary, currentScorePayload);
    renderExpressionPlotMeta(currentScorePayload, program);
    updateUrl("expression", program.program_id);
  }

  async function runProgramScore({ auto = false } = {}) {
    if (!currentUploadId) {
      runStatus.textContent = "Inspect the h5ad file first to obtain an upload ID.";
      return false;
    }
    scoreButton.disabled = true;
    runStatus.textContent = auto
      ? `Computing ${currentProgram.program_id} score automatically...`
      : `Computing ${currentProgram.program_id} score...`;
    try {
      const coordinatePreference = coordinateSelect.value === "auto" ? null : coordinateSelect.value;
      const response = await fetchJson(`${GPD_SITE_CONFIG.apiBase}/expression/score`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          upload_id: currentUploadId,
          program_id: currentProgram.program_id,
          coordinate_preference: coordinatePreference
        })
      });
      const payload = response.payload;
      currentDatasetSummary = payload.dataset_summary;
      currentScorePayload = payload;
      renderExpressionHeroState(currentProgram, currentDatasetSummary, currentScorePayload);
      renderExpressionDemoNote(
        currentDatasetSummary.annotation_note
          || `Projection computed for ${currentProgram.program_id} on ${currentDatasetSummary.filename}.`,
        currentFile ? "live" : "info"
      );
      renderExpressionPlotMeta(payload, currentProgram);
      document.getElementById("expression-plot").innerHTML = buildScoreSvg(payload.plot_payload, currentProgram.program_id);
      renderExpressionDatasetInfo(payload.dataset_summary);
      renderExpressionScoreSummary(payload);
      renderExpressionGroupSummary(payload);
      renderExpressionGeneMatch(payload);
      uploadStatus.innerHTML = currentFile
        ? `Live dataset <code>${currentDatasetSummary.filename}</code> is active. Program changes now recompute automatically.`
        : `Bundled demo dataset <code>${currentDatasetSummary.filename}</code> is active. Program changes now recompute automatically.`;
      runStatus.textContent = `${currentProgram.program_id} score computed on ${payload.dataset_summary.selected_coordinate}. ${payload.plot_payload.downsampled ? "Plot points were downsampled for UI rendering." : "All returned points are displayed."}`;
      return true;
    } catch (error) {
      currentScorePayload = null;
      renderExpressionScoreFailure(currentProgram, error.message);
      runStatus.textContent = `Program score failed: ${error.message}`;
      return false;
    } finally {
      scoreButton.disabled = !apiAvailable || !currentUploadId;
    }
  }

  async function renderDefaultExpressionState(program) {
    const defaultUpload = getBundledExpressionUpload(defaultBundledUploadId);
    if (apiAvailable && defaultBundledUploadId && defaultUpload?.inspect) {
      currentUploadId = defaultBundledUploadId;
      currentDatasetSummary = defaultUpload.inspect;
      currentScorePayload = null;
      renderExpressionHeroState(program, currentDatasetSummary, null);
      renderExpressionDemoNote(
        defaultUpload.inspect.annotation_note
          || `Bundled demo dataset ${defaultUpload.inspect.filename} is attached and ready for automatic scoring.`,
        "info"
      );
      renderExpressionDatasetInfo(defaultUpload.inspect);
      renderExpressionPlotMeta(null, program);
      renderExpressionGroupSummary({ annotation_score_summary: [] });
      renderExpressionGeneMatch({ gene_match: { matched_genes: [] } });
      uploadStatus.innerHTML = `Bundled demo dataset <code>${textOrFallback(defaultUpload.inspect.filename)}</code> is attached. Switching programs will trigger a fresh backend score.`;
      await runProgramScore({ auto: true });
      return;
    }

    const renderedDemo = renderBundledExpressionDemo(program);
    if (renderedDemo) {
      const demo = getBundledExpressionDemo(program.program_id);
      currentUploadId = demo?.upload_id || null;
      currentDatasetSummary = demo?.payload?.dataset_summary || null;
      currentScorePayload = demo?.payload || null;
      if (!apiAvailable) {
        inspectButton.disabled = true;
        scoreButton.disabled = true;
      }
      return;
    }

    currentUploadId = null;
    currentDatasetSummary = null;
    currentScorePayload = null;
    renderExpressionIdlePanels(program);
    if (!apiAvailable) {
      uploadStatus.textContent = "Backend is not reachable. Start the local API to inspect and score your own h5ad file.";
      runStatus.textContent = "No bundled sample is attached for this program. Start the backend or provide a demo dataset.";
    }
  }

  async function inspectCurrentFile() {
    if (!currentFile) {
      uploadStatus.textContent = "Choose one .h5ad file before running inspection.";
      return;
    }
    inspectButton.disabled = true;
    uploadStatus.textContent = "Inspecting uploaded h5ad file...";
    try {
      const form = new FormData();
      form.append("file", currentFile);
      const response = await fetchJson(`${GPD_SITE_CONFIG.apiBase}/expression/inspect`, {
        method: "POST",
        body: form
      });
      currentUploadId = response.payload.upload_id;
      currentDatasetSummary = response.payload;
      currentScorePayload = null;
      scoreButton.disabled = false;
      renderExpressionHeroState(currentProgram, currentDatasetSummary, null);
      renderExpressionDemoNote(
        response.payload.annotation_note
          || `Live dataset ${response.payload.filename} passed inspection and is ready for scoring.`,
        "live"
      );
      renderExpressionPlotMeta(null, currentProgram);
      renderExpressionDatasetInfo(response.payload);
      renderExpressionGroupSummary({ annotation_score_summary: [] });
      renderExpressionGeneMatch({ gene_match: { matched_genes: [] } });
      uploadStatus.textContent = `Inspection complete for ${response.payload.filename}. Program changes now recompute automatically on this upload.`;
      runStatus.textContent = "Inspection is ready. Running the selected program score automatically...";
      await runProgramScore({ auto: true });
    } catch (error) {
      scoreButton.disabled = true;
      uploadStatus.textContent = `Inspection failed: ${error.message}`;
    } finally {
      inspectButton.disabled = false;
    }
  }

  fileInput.addEventListener("change", (event) => {
    currentFile = event.target.files?.[0] || null;
    currentUploadId = currentFile ? null : defaultBundledUploadId;
    currentDatasetSummary = null;
    currentScorePayload = null;
    inspectButton.disabled = !apiAvailable;
    scoreButton.disabled = true;
    renderExpressionIdlePanels(currentProgram);
    uploadStatus.textContent = currentFile
      ? `${currentFile.name} selected. Run inspection to validate coordinates and annotation fields.`
      : apiAvailable
        ? "Select one .h5ad file, inspect it, and then compute one program score."
        : "Backend is not reachable. Start the local API to inspect and score your own h5ad file.";
    if (currentFile) {
      renderExpressionDemoNote(
        `Selected file: ${currentFile.name}. Inspect it first to validate coordinates and annotation fields before scoring.`,
        "live"
      );
    }
    if (!currentFile) {
      renderDefaultExpressionState(currentProgram);
    }
  });

  inspectButton.addEventListener("click", inspectCurrentFile);
  scoreButton.addEventListener("click", () => runProgramScore({ auto: false }));
  programSelect.addEventListener("change", async (event) => {
    const selected = findProgramSummary(manifest.programs, event.target.value);
    renderProgramMeta(selected);
    if (currentUploadId) {
      runStatus.textContent = `Program changed to ${selected.program_id}. Recomputing projection automatically...`;
      await runProgramScore({ auto: true });
    } else if (!currentFile) {
      await renderDefaultExpressionState(selected);
    }
  });

  apiAvailable = await checkExpressionApiAvailable();
  inspectButton.disabled = !apiAvailable;
  renderProgramMeta(currentProgram);
  await renderDefaultExpressionState(currentProgram);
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
