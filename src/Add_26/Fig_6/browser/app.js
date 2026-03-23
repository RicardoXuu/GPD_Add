const data = window.GPD_BROWSER_DATA;

if (!data) {
  throw new Error("GPD_BROWSER_DATA is missing. Re-run F6_01_build_resource_browser.py.");
}

const programById = new Map(data.programs.map((program) => [program.program_id, program]));
const modulesByProgram = new Map();
const datasetById = new Map(data.datasets.map((dataset) => [dataset.dataset_key, dataset]));
const geneKeys = Object.keys(data.gene_index).sort();
const geneLookup = new Map(geneKeys.map((gene) => [gene.toUpperCase(), gene]));
const annotationBatchById = new Map((data.annotation_batch || []).map((item) => [item.program_id, item]));

data.modules.forEach((module) => {
  if (!modulesByProgram.has(module.program_id)) {
    modulesByProgram.set(module.program_id, []);
  }
  modulesByProgram.get(module.program_id).push(module);
});

const state = {
  mode: "program",
  query: "",
  filters: {
    cellType: "All",
    category: "All",
    tissue: "All",
  },
  selectedProgramId: pickDefaultProgramId(),
  selectedModuleId: null,
  moduleQuery: "",
  visibleResults: [],
  searchMeta: {
    message: "",
    tone: "neutral",
    suggestions: [],
    exactGene: "",
  },
  annotation: {
    provider: data.annotation_runtime?.default_provider || "openai",
    model: "",
    apiKey: "",
    saveRecord: false,
    isLoading: false,
    statusText: "Requires the local annotation service for live requests.",
    record: null,
    error: "",
  },
};

const elements = {
  statGrid: document.getElementById("stat-grid"),
  modeButtons: Array.from(document.querySelectorAll(".mode-button")),
  quickChips: Array.from(document.querySelectorAll(".quick-chip")),
  searchInput: document.getElementById("search-input"),
  searchFeedback: document.getElementById("search-feedback"),
  suggestionList: document.getElementById("suggestion-list"),
  filterCellType: document.getElementById("filter-cell-type"),
  filterCategory: document.getElementById("filter-category"),
  filterTissue: document.getElementById("filter-tissue"),
  querySummary: document.getElementById("query-summary"),
  resultCount: document.getElementById("result-count"),
  resultList: document.getElementById("result-list"),
  detailTitle: document.getElementById("detail-title"),
  detailSubtitle: document.getElementById("detail-subtitle"),
  programDetail: document.getElementById("program-detail"),
  geneChord: document.getElementById("gene-chord"),
  tissueChart: document.getElementById("tissue-chart"),
  storedAnnotation: document.getElementById("stored-annotation"),
  providerSelect: document.getElementById("provider-select"),
  modelSelect: document.getElementById("model-select"),
  apiKeyInput: document.getElementById("api-key-input"),
  saveAnnotationCheckbox: document.getElementById("save-annotation-checkbox"),
  annotateButton: document.getElementById("annotate-button"),
  annotationStatus: document.getElementById("annotation-status"),
  liveAnnotation: document.getElementById("live-annotation"),
  moduleSearch: document.getElementById("module-search"),
  moduleSummary: document.getElementById("module-summary"),
  moduleTableBody: document.getElementById("module-table-body"),
  moduleDetail: document.getElementById("module-detail"),
};


function pickDefaultProgramId() {
  const preferred = ["M0011", "M0113", "M0047", "M0120"];
  const fallback =
    [...data.programs].sort((a, b) => {
      if (b.module_count !== a.module_count) return b.module_count - a.module_count;
      return a.program_id.localeCompare(b.program_id);
    })[0]?.program_id || null;
  return preferred.find((programId) => programById.has(programId)) || fallback;
}


function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}


function fillSelect(selectElement, values) {
  const existing = new Set(Array.from(selectElement.options).map((option) => option.value));
  values.forEach((value) => {
    if (!value || existing.has(value)) return;
    const option = document.createElement("option");
    option.value = value;
    option.textContent = value;
    selectElement.appendChild(option);
  });
}


function normalizeText(value) {
  return String(value ?? "")
    .toLowerCase()
    .replace(/[^a-z0-9+/-]+/g, " ")
    .trim()
    .replace(/\s+/g, " ");
}


function tokenizeText(value) {
  const normalized = normalizeText(value);
  return normalized ? normalized.split(" ") : [];
}


function renderStats() {
  const cards = [
    ["Programs", data.stats.programs, "curated dictionary entries"],
    ["Modules", data.stats.modules, "linked module records"],
    ["Genes", data.stats.searchable_genes, "exact searchable symbols"],
    ["Datasets", data.stats.datasets, "source datasets"],
    ["Annotations", data.stats.stored_annotations, "stored LLM interpretations"],
  ];

  elements.statGrid.innerHTML = cards
    .map(
      ([label, value, note]) => `
        <article class="stat-card">
          <div class="stat-label">${escapeHtml(label)}</div>
          <div class="stat-value">${escapeHtml(value)}</div>
          <div class="stat-note">${escapeHtml(note)}</div>
        </article>
      `,
    )
    .join("");
}


function initFilters() {
  fillSelect(
    elements.filterCellType,
    [...new Set(data.programs.map((program) => program.cell_type_group))].sort(),
  );
  fillSelect(
    elements.filterCategory,
    [...new Set(data.programs.map((program) => program.category))].sort(),
  );
  fillSelect(
    elements.filterTissue,
    [...new Set(data.datasets.map((dataset) => dataset.tissue).filter(Boolean))].sort(),
  );
}


function updateModeButtons() {
  elements.modeButtons.forEach((button) => {
    const isActive = button.dataset.mode === state.mode;
    button.classList.toggle("is-active", isActive);
    button.setAttribute("aria-pressed", String(isActive));
  });

  const placeholders = {
    program: "Enter M0001 or 1",
    gene: "Enter an exact gene symbol, e.g. MS4A1",
    context: "Enter a cell type or tissue, e.g. B cell or brain",
  };
  elements.searchInput.placeholder = placeholders[state.mode];
}


function initProviderControls() {
  const providers = data.annotation_runtime?.providers || {};
  const providerKeys = Object.keys(providers);

  elements.providerSelect.innerHTML = providerKeys
    .map(
      (providerKey) => `
        <option value="${escapeHtml(providerKey)}">${escapeHtml(providers[providerKey].label)}</option>
      `,
    )
    .join("");

  if (!providers[state.annotation.provider]) {
    state.annotation.provider = providerKeys[0] || "openai";
  }

  elements.providerSelect.value = state.annotation.provider;
  updateModelOptions();
  elements.saveAnnotationCheckbox.checked = state.annotation.saveRecord;
}


function updateModelOptions() {
  const provider = data.annotation_runtime?.providers?.[state.annotation.provider];
  const models = provider?.models || [];

  elements.modelSelect.innerHTML = models
    .map(
      (model) => `<option value="${escapeHtml(model.id)}">${escapeHtml(model.label)}</option>`,
    )
    .join("");

  const preferred = provider?.default_model || models[0]?.id || "";
  if (!models.some((model) => model.id === state.annotation.model)) {
    state.annotation.model = preferred;
  }
  elements.modelSelect.value = state.annotation.model;
}


function bindEvents() {
  elements.modeButtons.forEach((button) => {
    button.addEventListener("click", () => {
      state.mode = button.dataset.mode;
      updateModeButtons();
      renderAll();
    });
  });

  elements.quickChips.forEach((button) => {
    button.addEventListener("click", () => {
      state.mode = button.dataset.mode || "program";
      state.query = button.dataset.query || "";
      elements.searchInput.value = state.query;
      updateModeButtons();
      renderAll();
    });
  });

  elements.searchInput.addEventListener("input", (event) => {
    state.query = event.target.value.trim();
    renderAll();
  });

  elements.filterCellType.addEventListener("change", (event) => {
    state.filters.cellType = event.target.value;
    renderAll();
  });

  elements.filterCategory.addEventListener("change", (event) => {
    state.filters.category = event.target.value;
    renderAll();
  });

  elements.filterTissue.addEventListener("change", (event) => {
    state.filters.tissue = event.target.value;
    renderAll();
  });

  elements.moduleSearch.addEventListener("input", (event) => {
    state.moduleQuery = event.target.value.trim();
    renderModuleTable();
  });

  elements.providerSelect.addEventListener("change", (event) => {
    state.annotation.provider = event.target.value;
    updateModelOptions();
  });

  elements.modelSelect.addEventListener("change", (event) => {
    state.annotation.model = event.target.value;
  });

  elements.apiKeyInput.addEventListener("input", (event) => {
    state.annotation.apiKey = event.target.value.trim();
  });

  elements.saveAnnotationCheckbox.addEventListener("change", (event) => {
    state.annotation.saveRecord = event.target.checked;
  });

  elements.annotateButton.addEventListener("click", () => {
    requestLiveAnnotation();
  });
}


function programMatchesFilters(program) {
  const matchesCellType =
    state.filters.cellType === "All" || program.cell_type_group === state.filters.cellType;
  const matchesCategory =
    state.filters.category === "All" || program.category === state.filters.category;
  const matchesTissue =
    state.filters.tissue === "All" ||
    (program.tissue_distribution || []).some((item) => item.tissue === state.filters.tissue);

  return matchesCellType && matchesCategory && matchesTissue;
}


function sortPrograms(programs) {
  return [...programs].sort((a, b) => {
    if (b.module_count !== a.module_count) return b.module_count - a.module_count;
    if (b.network_count !== a.network_count) return b.network_count - a.network_count;
    return a.program_id.localeCompare(b.program_id);
  });
}


function programSearchMeta(message, tone = "neutral") {
  return {
    message,
    tone,
    suggestions: [],
    exactGene: "",
  };
}


function parseProgramQuery(query) {
  const compact = query.replace(/\s+/g, "").toUpperCase();
  if (!compact) {
    return {
      valid: false,
      canonicalId: "",
      message: "Enter a canonical program ID such as M0001. Missing leading zeros are tolerated.",
      tone: "neutral",
    };
  }

  const match = compact.match(/^M?0*(\d+)$/);
  if (!match) {
    return {
      valid: false,
      canonicalId: "",
      message: "Program mode only resolves canonical IDs such as M0001, M10, or 10.",
      tone: "warn",
    };
  }

  const numericValue = Number.parseInt(match[1], 10);
  if (!Number.isFinite(numericValue) || numericValue < 1) {
    return {
      valid: false,
      canonicalId: "",
      message: "Program IDs must be positive integers.",
      tone: "warn",
    };
  }

  const canonicalId = `M${String(numericValue).padStart(4, "0")}`;
  const normalizedMessage =
    compact === canonicalId
      ? `Exact program match: ${canonicalId}.`
      : `Normalized input to ${canonicalId}. Only the exact canonical program is returned.`;

  return {
    valid: true,
    canonicalId,
    message: normalizedMessage,
    tone: "neutral",
  };
}


function getGeneSuggestions(query) {
  const compact = query.trim().toUpperCase();
  if (!compact) return [];

  return geneKeys.filter((gene) => gene.startsWith(compact)).slice(0, 18);
}


function fieldMatchesStrict(field, queryNorm, queryTokens) {
  const fieldNorm = normalizeText(field);
  if (!fieldNorm) return false;
  if (fieldNorm === queryNorm) return true;

  const paddedField = ` ${fieldNorm} `;
  const paddedQuery = ` ${queryNorm} `;
  if (paddedField.includes(paddedQuery)) return true;

  const fieldTokens = tokenizeText(fieldNorm);
  return queryTokens.every((token) => fieldTokens.includes(token));
}


function matchesContextQuery(program, queryNorm, queryTokens) {
  const contextFields = [program.cell_type_group, program.annotation, program.category];
  const tissueFields = (program.tissue_distribution || []).map((item) => item.tissue);

  return (
    contextFields.some((field) => fieldMatchesStrict(field, queryNorm, queryTokens)) ||
    tissueFields.some((field) => fieldMatchesStrict(field, queryNorm, queryTokens))
  );
}


function collectResults() {
  const basePrograms = data.programs.filter(programMatchesFilters);
  const query = state.query.trim();
  state.searchMeta = programSearchMeta("", "neutral");

  if (!query) {
    const idleMessages = {
      program: "Program mode returns a single canonical ID match. Missing leading zeros are tolerated, but broader fuzzy matching is disabled.",
      gene: "Gene mode returns programs only for exact gene symbols. Suggestions below are prefix hints only.",
      context: "Cell / tissue mode uses stricter word-level matching across annotation, lineage, category, and observed tissue provenance.",
    };
    state.searchMeta.message = idleMessages[state.mode];
    return sortPrograms(basePrograms);
  }

  if (state.mode === "program") {
    const parsed = parseProgramQuery(query);
    state.searchMeta = programSearchMeta(parsed.message, parsed.tone);

    if (!parsed.valid) {
      return [];
    }

    const program = programById.get(parsed.canonicalId);
    if (!program) {
      state.searchMeta = programSearchMeta(
        `${parsed.canonicalId} is not present in the current browser database.`,
        "warn",
      );
      return [];
    }

    if (!programMatchesFilters(program)) {
      state.searchMeta = programSearchMeta(
        `${parsed.canonicalId} exists, but the current filters hide it.`,
        "warn",
      );
      return [];
    }

    return [program];
  }

  if (state.mode === "gene") {
    const compact = query.replace(/\s+/g, "").toUpperCase();
    const suggestions = getGeneSuggestions(query);
    const exactGene = geneLookup.get(compact);

    state.searchMeta = {
      message: exactGene
        ? `Exact gene hit: ${exactGene}. Only programs containing this exact symbol are shown.`
        : suggestions.length
          ? "No exact gene symbol hit yet. Choose one of the prefix suggestions to run the search."
          : `No gene symbol matched "${query}".`,
      tone: exactGene ? "neutral" : "warn",
      suggestions,
      exactGene: exactGene || "",
    };

    if (!exactGene) {
      return [];
    }

    const results = (data.gene_index[exactGene] || [])
      .map((programId) => programById.get(programId))
      .filter(Boolean)
      .filter(programMatchesFilters);

    if (!results.length) {
      state.searchMeta = {
        ...state.searchMeta,
        message: `Exact gene hit: ${exactGene}, but the current filters hide all linked programs.`,
        tone: "warn",
      };
    }

    return sortPrograms(results);
  }

  const queryNorm = normalizeText(query);
  const queryTokens = tokenizeText(query);

  if (!queryTokens.length) {
    state.searchMeta = programSearchMeta(
      "Enter a cell type or tissue label such as B cell, endothelial, brain, or bone marrow.",
      "neutral",
    );
    return sortPrograms(basePrograms);
  }

  const results = sortPrograms(
    basePrograms.filter((program) => matchesContextQuery(program, queryNorm, queryTokens)),
  );

  state.searchMeta = programSearchMeta(
    results.length
      ? `Strict context match across lineage, annotation, category, and tissue provenance for "${query}".`
      : `No program matched "${query}" under strict cell and tissue matching.`,
    results.length ? "neutral" : "warn",
  );

  return results;
}


function ensureSelection() {
  const visibleIds = new Set(state.visibleResults.map((program) => program.program_id));
  if (!state.selectedProgramId || !visibleIds.has(state.selectedProgramId)) {
    state.selectedProgramId = state.visibleResults[0]?.program_id || null;
    state.selectedModuleId = null;
  }
}


function renderSearchFeedback() {
  elements.searchFeedback.className = `search-feedback ${state.searchMeta.tone === "warn" ? "warn-feedback" : "neutral-feedback"}`;
  elements.searchFeedback.textContent = state.searchMeta.message;

  if (!state.searchMeta.suggestions?.length) {
    elements.suggestionList.innerHTML = "";
    return;
  }

  elements.suggestionList.innerHTML = state.searchMeta.suggestions
    .map(
      (gene) => `<button class="suggestion-chip" type="button" data-gene="${escapeHtml(gene)}">${escapeHtml(gene)}</button>`,
    )
    .join("");

  Array.from(elements.suggestionList.querySelectorAll("[data-gene]")).forEach((button) => {
    button.addEventListener("click", () => {
      state.query = button.dataset.gene;
      elements.searchInput.value = state.query;
      renderAll();
    });
  });
}


function renderQuerySummary() {
  const modeLabels = {
    program: "Program mode resolves only canonical IDs. Missing leading zeros are tolerated, but no broader substring matching is allowed.",
    gene: "Gene mode requires an exact symbol match for results. Suggestions are case-insensitive prefix hints only.",
    context: "Cell / tissue mode uses stricter word-level matching so that returned programs remain biologically grounded.",
  };

  const filters = [
    state.filters.cellType !== "All" ? `cell group: ${state.filters.cellType}` : null,
    state.filters.category !== "All" ? `category: ${state.filters.category}` : null,
    state.filters.tissue !== "All" ? `tissue: ${state.filters.tissue}` : null,
  ]
    .filter(Boolean)
    .join(" / ");

  elements.querySummary.innerHTML = `
    <p>${escapeHtml(modeLabels[state.mode])}</p>
    <p>${escapeHtml(filters || "No additional filter is active.")}</p>
  `;
}


function renderResults() {
  const resultLimit = 80;
  const results = state.visibleResults.slice(0, resultLimit);
  const hiddenCount = Math.max(state.visibleResults.length - resultLimit, 0);

  elements.resultCount.textContent = `${state.visibleResults.length} matched program${state.visibleResults.length === 1 ? "" : "s"}`;

  if (!results.length) {
    elements.resultList.innerHTML = `
      <div class="result-card">
        <p class="result-subtitle">${escapeHtml(state.searchMeta.message || "No program matched the current query and filters.")}</p>
      </div>
    `;
    return;
  }

  const cards = results.map((program) => {
    const tissues = (program.tissue_distribution || []).slice(0, 4);
    return `
      <article class="result-card ${program.program_id === state.selectedProgramId ? "is-active" : ""}" data-program-id="${escapeHtml(program.program_id)}">
        <div class="result-title-row">
          <h3 class="result-title">${escapeHtml(program.annotation || "Unannotated program")}</h3>
          <span class="program-id">${escapeHtml(program.display_program_id)}</span>
        </div>
        <p class="result-subtitle">${escapeHtml(program.cell_type_group)} / ${escapeHtml(program.category)}</p>
        <div class="metric-row">
          <span class="metric">${escapeHtml(program.module_count)} modules</span>
          <span class="metric">${escapeHtml(program.network_count)} networks</span>
          <span class="metric">${escapeHtml(program.program_size)} genes</span>
        </div>
        <div class="tag-row">
          ${(program.top_hubs || []).slice(0, 4).map((hub) => `<span class="tag">${escapeHtml(hub)}</span>`).join("")}
        </div>
        <div class="tissue-row">
          ${tissues.map((item) => `<span class="tissue-pill">${escapeHtml(item.tissue)} ${escapeHtml(item.count)}</span>`).join("")}
        </div>
      </article>
    `;
  });

  elements.resultList.innerHTML = cards.join("") + (hiddenCount ? `
    <div class="result-card">
      <p class="result-subtitle">${hiddenCount} more programs are hidden in this browser view. Tighten the query or filters to narrow the result set.</p>
    </div>
  ` : "");

  Array.from(elements.resultList.querySelectorAll("[data-program-id]")).forEach((card) => {
    card.addEventListener("click", () => {
      state.selectedProgramId = card.dataset.programId;
      state.selectedModuleId = null;
      renderResults();
      renderProgramDetail();
      renderModuleTable();
    });
  });
}


function renderProgramDetail() {
  const program = programById.get(state.selectedProgramId);

  if (!program) {
    elements.detailTitle.textContent = "Program detail";
    elements.detailSubtitle.textContent = "No program selected";
    elements.programDetail.innerHTML = "";
    renderGeneChart(null);
    renderTissueChart(null);
    renderStoredAnnotation(null);
    renderLiveAnnotation(null);
    return;
  }

  elements.detailTitle.textContent = `${program.display_program_id} ${program.annotation}`;
  elements.detailSubtitle.textContent = `${program.cell_type_group} / ${program.category}`;

  const tissues = (program.tissue_distribution || [])
    .slice(0, 8)
    .map((item) => `<span class="tissue-pill">${escapeHtml(item.tissue)} ${escapeHtml(item.count)}</span>`)
    .join("");
  const topGenes = (program.top_genes || [])
    .map((gene) => `<span class="tag">${escapeHtml(gene)}</span>`)
    .join("");
  const topHubs = (program.top_hubs || [])
    .map((gene) => `<span class="tag">${escapeHtml(gene)}</span>`)
    .join("");

  elements.programDetail.innerHTML = `
    <div class="detail-card">
      <div class="detail-grid">
        <div class="detail-metric">
          <span>Modules</span>
          <strong>${escapeHtml(program.module_count)}</strong>
        </div>
        <div class="detail-metric">
          <span>Networks</span>
          <strong>${escapeHtml(program.network_count)}</strong>
        </div>
        <div class="detail-metric">
          <span>Genes</span>
          <strong>${escapeHtml(program.program_size)}</strong>
        </div>
      </div>
    </div>
    <div class="detail-card">
      <p class="panel-kicker compact-kicker">Biological labels</p>
      <div class="tag-row">
        <span class="tag">${escapeHtml(program.cell_type_group)}</span>
        <span class="tag">${escapeHtml(program.category)}</span>
        ${program.note ? `<span class="tag">${escapeHtml(program.note)}</span>` : ""}
        ${program.rare ? `<span class="tag">Rare</span>` : ""}
      </div>
    </div>
    <div class="detail-card">
      <p class="panel-kicker compact-kicker">Top hubs</p>
      <div class="tag-row">${topHubs || '<span class="tag">No hub annotation</span>'}</div>
    </div>
    <div class="detail-card">
      <p class="panel-kicker compact-kicker">Top program genes</p>
      <div class="tag-row">${topGenes || '<span class="tag">No gene list</span>'}</div>
    </div>
    <div class="detail-card">
      <p class="panel-kicker compact-kicker">Observed tissue footprint</p>
      <div class="tissue-row">${tissues || '<span class="tissue-pill">No tissue summary</span>'}</div>
    </div>
  `;

  renderGeneChart(program);
  renderTissueChart(program);
  renderStoredAnnotation(program);
  renderLiveAnnotation(program);
}


function polarPoint(cx, cy, radius, angle) {
  return {
    x: cx + radius * Math.cos(angle),
    y: cy + radius * Math.sin(angle),
  };
}


function describeArc(cx, cy, radius, startAngle, endAngle) {
  const start = polarPoint(cx, cy, radius, endAngle);
  const end = polarPoint(cx, cy, radius, startAngle);
  const largeArcFlag = endAngle - startAngle <= Math.PI ? "0" : "1";
  return [
    "M", start.x.toFixed(2), start.y.toFixed(2),
    "A", radius.toFixed(2), radius.toFixed(2), 0, largeArcFlag, 0, end.x.toFixed(2), end.y.toFixed(2),
  ].join(" ");
}


function renderGeneChart(program) {
  if (!program) {
    elements.geneChord.classList.add("empty-state");
    elements.geneChord.textContent = "Select a program to view its weighted gene prominence profile.";
    return;
  }

  const genes = (program.gene_frequency_profile || []).slice(0, 10);
  if (!genes.length) {
    elements.geneChord.classList.add("empty-state");
    elements.geneChord.textContent = "No weighted gene profile is available for this program.";
    return;
  }

  const size = 420;
  const center = size / 2;
  const baseRadius = 78;
  const maxRadius = 148;
  const labelRadius = 180;
  const step = (Math.PI * 2) / genes.length;

  const arcs = [];
  const ribbons = [];
  const labels = [];
  const ticks = [];

  genes.forEach((gene, index) => {
    const angle = (-Math.PI / 2) + (index * step);
    const startAngle = angle - (step * 0.28);
    const endAngle = angle + (step * 0.28);
    const outerRadius = baseRadius + (gene.sample_weight_norm * (maxRadius - baseRadius));
    const tickRadius = baseRadius - 10 + (gene.degree_weight_norm * 18);
    const hueWeight = 40 + Math.round(gene.sample_weight_norm * 40);
    const strokeWidth = 1.8 + (gene.sample_weight_norm * 9);
    const anchor = Math.cos(angle) > 0.18 ? "start" : Math.cos(angle) < -0.18 ? "end" : "middle";
    const labelPoint = polarPoint(center, center, labelRadius, angle);
    const nodePoint = polarPoint(center, center, outerRadius, angle);
    const tickPoint = polarPoint(center, center, tickRadius, angle);
    const controlPoint = polarPoint(center, center, baseRadius * 0.6, angle);

    arcs.push(`
      <path d="${describeArc(center, center, outerRadius, startAngle, endAngle)}"
            fill="none"
            stroke="rgba(29, 109, 103, ${0.24 + gene.sample_weight_norm * 0.48})"
            stroke-width="${(9 + gene.sample_weight_norm * 10).toFixed(2)}"
            stroke-linecap="round" />
    `);

    ribbons.push(`
      <path d="M ${center} ${center} Q ${controlPoint.x.toFixed(2)} ${controlPoint.y.toFixed(2)} ${nodePoint.x.toFixed(2)} ${nodePoint.y.toFixed(2)}"
            fill="none"
            stroke="rgba(166, 94, 66, ${0.2 + gene.sample_weight_norm * 0.42})"
            stroke-width="${strokeWidth.toFixed(2)}"
            stroke-linecap="round" />
    `);

    ticks.push(`
      <circle cx="${tickPoint.x.toFixed(2)}" cy="${tickPoint.y.toFixed(2)}" r="${(2.5 + gene.degree_weight_norm * 3).toFixed(2)}"
              fill="#${gene.degree_weight_norm > 0.65 ? "a65e42" : "b38a48"}" opacity="${(0.65 + gene.degree_weight_norm * 0.3).toFixed(2)}" />
      <circle cx="${nodePoint.x.toFixed(2)}" cy="${nodePoint.y.toFixed(2)}" r="3.3"
              fill="hsl(${hueWeight}, 48%, 45%)" />
    `);

    labels.push(`
      <text class="gene-label" x="${labelPoint.x.toFixed(2)}" y="${labelPoint.y.toFixed(2)}"
            text-anchor="${anchor}" dominant-baseline="middle" font-size="11.5">
        ${escapeHtml(gene.symbol)}
      </text>
      <text class="gene-label" x="${labelPoint.x.toFixed(2)}" y="${(labelPoint.y + 13).toFixed(2)}"
            text-anchor="${anchor}" dominant-baseline="middle" font-size="9.3" opacity="0.78">
        freq ${escapeHtml(gene.sample_weight_norm.toFixed(2))} / degree ${escapeHtml(gene.degree_weight_norm.toFixed(2))}
      </text>
    `);
  });

  elements.geneChord.classList.remove("empty-state");
  elements.geneChord.innerHTML = `
    <svg class="gene-svg" viewBox="0 0 ${size} ${size}" role="img" aria-label="Circular gene prominence chart">
      <circle cx="${center}" cy="${center}" r="${baseRadius}" fill="rgba(29, 109, 103, 0.05)" stroke="rgba(29, 109, 103, 0.12)" />
      <circle cx="${center}" cy="${center}" r="${baseRadius - 22}" fill="rgba(255, 255, 255, 0.88)" stroke="rgba(24, 35, 33, 0.05)" />
      ${ribbons.join("")}
      ${arcs.join("")}
      ${ticks.join("")}
      <text class="gene-center-label" x="${center}" y="${center - 8}" text-anchor="middle" font-size="20">${escapeHtml(program.display_program_id)}</text>
      <text class="gene-center-label" x="${center}" y="${center + 15}" text-anchor="middle" font-size="11.5" opacity="0.74">
        ${escapeHtml((program.annotation || "Program").slice(0, 28))}
      </text>
      ${labels.join("")}
    </svg>
  `;
}


function renderTissueChart(program) {
  if (!program) {
    elements.tissueChart.classList.add("empty-state");
    elements.tissueChart.textContent = "Select a program to view tissue and organ coverage.";
    return;
  }

  const tissues = (program.tissue_distribution || []).slice(0, 8);
  if (!tissues.length) {
    elements.tissueChart.classList.add("empty-state");
    elements.tissueChart.textContent = "No tissue distribution is available for this program.";
    return;
  }

  const width = 480;
  const labelWidth = 122;
  const chartWidth = 260;
  const startX = 156;
  const rowHeight = 34;
  const topPadding = 24;
  const maxCount = Math.max(...tissues.map((item) => item.count), 1);
  const height = topPadding + (tissues.length * rowHeight) + 18;

  const rows = tissues.map((item, index) => {
    const y = topPadding + (index * rowHeight);
    const barWidth = (item.count / maxCount) * chartWidth;
    return `
      <text class="bar-label" x="0" y="${y + 12}" font-size="12.3">${escapeHtml(item.tissue)}</text>
      <rect x="${startX}" y="${y}" width="${chartWidth}" height="14" rx="7" fill="rgba(24, 35, 33, 0.05)" />
      <rect x="${startX}" y="${y}" width="${barWidth.toFixed(2)}" height="14" rx="7" fill="${escapeHtml(item.color || "#1d6d67")}" opacity="0.86" />
      <text class="bar-value" x="${startX + chartWidth + 10}" y="${y + 12}" font-size="11.5">${escapeHtml(item.count)} (${escapeHtml((item.fraction * 100).toFixed(1))}%)</text>
    `;
  });

  elements.tissueChart.classList.remove("empty-state");
  elements.tissueChart.innerHTML = `
    <svg class="bar-svg" viewBox="0 0 ${width} ${height}" role="img" aria-label="Tissue distribution chart">
      <text class="axis-label" x="${startX}" y="12" font-size="11.5">Unique linked modules by tissue</text>
      ${rows.join("")}
    </svg>
  `;
}


function renderInlineMarkdown(text) {
  return escapeHtml(text).replace(/\*\*(.+?)\*\*/g, "<strong>$1</strong>");
}


function renderAnnotationMarkdown(text) {
  const lines = String(text || "")
    .split(/\n+/)
    .map((line) => line.trim())
    .filter(Boolean);

  if (!lines.length) return '<p>No annotation text is available.</p>';

  let html = '<div class="annotation-markdown">';
  let inList = false;

  lines.forEach((line) => {
    if (/^\d+\.\s+/.test(line)) {
      if (!inList) {
        html += "<ol>";
        inList = true;
      }
      html += `<li>${renderInlineMarkdown(line.replace(/^\d+\.\s+/, ""))}</li>`;
      return;
    }

    if (inList) {
      html += "</ol>";
      inList = false;
    }

    if (/^Program\s*-/.test(line) || /^Possible pathways/.test(line) || /^Cell type implications/.test(line) || /^Final Verdict/.test(line)) {
      html += `<p><strong>${renderInlineMarkdown(line)}</strong></p>`;
    } else if (/^Confidence level:/i.test(line)) {
      html += `<p><strong>${renderInlineMarkdown(line)}</strong></p>`;
    } else {
      html += `<p>${renderInlineMarkdown(line)}</p>`;
    }
  });

  if (inList) {
    html += "</ol>";
  }

  html += "</div>";
  return html;
}


function renderStoredAnnotation(program) {
  if (!program) {
    elements.storedAnnotation.classList.add("empty-state");
    elements.storedAnnotation.innerHTML = "Stored annotations will appear here once they are generated or imported into the browser database.";
    return;
  }

  const stored = data.annotations?.[program.program_id];
  const batchTarget = annotationBatchById.get(program.program_id);

  if (!stored) {
    elements.storedAnnotation.classList.add("empty-state");
    elements.storedAnnotation.innerHTML = batchTarget
      ? `
        <div class="annotation-head">
          <div>
            <p class="panel-kicker compact-kicker">Stored interpretation</p>
            <h3>Annotation pending</h3>
          </div>
          <span class="chart-caption">${escapeHtml(batchTarget.status)}</span>
        </div>
        <p>${escapeHtml(program.display_program_id)} is already staged in the first stored annotation batch. No record has been written yet.</p>
      `
      : `
        <div class="annotation-head">
          <div>
            <p class="panel-kicker compact-kicker">Stored interpretation</p>
            <h3>No annotation yet</h3>
          </div>
        </div>
        <p>No stored annotation is currently available for ${escapeHtml(program.display_program_id)}.</p>
      `;
    return;
  }

  elements.storedAnnotation.classList.remove("empty-state");
  elements.storedAnnotation.innerHTML = `
    <div class="annotation-head">
      <div>
        <p class="panel-kicker compact-kicker">Stored interpretation</p>
        <h3>${escapeHtml(program.display_program_id)} annotation</h3>
      </div>
      <span class="chart-caption">${escapeHtml(stored.generated_at || "")}</span>
    </div>
    <div class="annotation-meta">
      <span class="tag">${escapeHtml(stored.provider_label || stored.provider || "Provider")}</span>
      <span class="tag">${escapeHtml(stored.model || "Model")}</span>
      ${stored.confidence_level ? `<span class="tag">Confidence ${escapeHtml(stored.confidence_level)}</span>` : ""}
    </div>
    ${renderAnnotationMarkdown(stored.markdown)}
  `;
}


function renderLiveAnnotation(program) {
  updateAnnotateButtonState();
  elements.annotationStatus.textContent = state.annotation.statusText;

  if (!program) {
    elements.liveAnnotation.classList.add("empty-state");
    elements.liveAnnotation.innerHTML = "Live model output will appear here after you request an interpretation for the selected program.";
    return;
  }

  if (state.annotation.record?.program_id === program.program_id) {
    elements.liveAnnotation.classList.remove("empty-state");
    elements.liveAnnotation.innerHTML = `
      <div class="annotation-block">
        <h4>${escapeHtml(program.display_program_id)} live annotation</h4>
        <div class="annotation-meta">
          <span class="tag">${escapeHtml(state.annotation.record.provider_label || state.annotation.record.provider || "")}</span>
          <span class="tag">${escapeHtml(state.annotation.record.model || "")}</span>
          ${state.annotation.record.confidence_level ? `<span class="tag">Confidence ${escapeHtml(state.annotation.record.confidence_level)}</span>` : ""}
        </div>
        ${renderAnnotationMarkdown(state.annotation.record.markdown)}
      </div>
    `;
    return;
  }

  elements.liveAnnotation.classList.add("empty-state");
  elements.liveAnnotation.innerHTML = state.annotation.isLoading
    ? `Generating a live annotation for ${escapeHtml(program.display_program_id)}...`
    : `Live model output will appear here after you request an interpretation for ${escapeHtml(program.display_program_id)}.`;
}


function resolveLiveApiUrl() {
  const livePath = data.annotation_runtime?.live_api_path || "/api/annotate";
  if (window.location.protocol === "file:") {
    return `http://127.0.0.1:8765${livePath}`;
  }
  return livePath;
}


function updateAnnotateButtonState() {
  elements.annotateButton.disabled = !state.selectedProgramId || state.annotation.isLoading;
}


async function requestLiveAnnotation() {
  const program = programById.get(state.selectedProgramId);
  if (!program || state.annotation.isLoading) return;

  state.annotation.isLoading = true;
  state.annotation.statusText = `Submitting ${program.display_program_id} to ${state.annotation.provider}.`;
  state.annotation.error = "";
  state.annotation.record = null;
  renderLiveAnnotation(program);

  try {
    const response = await fetch(resolveLiveApiUrl(), {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        program_id: program.program_id,
        provider: state.annotation.provider,
        model: state.annotation.model,
        api_key: state.annotation.apiKey,
        save_record: state.annotation.saveRecord,
      }),
    });

    const payload = await response.json();
    if (!response.ok || !payload.ok) {
      throw new Error(payload.error || "Live annotation request failed.");
    }

    state.annotation.record = payload.record;
    state.annotation.statusText = payload.saved
      ? `Live annotation completed and saved for ${program.display_program_id}.`
      : `Live annotation completed for ${program.display_program_id}.`;

    if (payload.saved) {
      const hadStoredAnnotation = Boolean(data.annotations[program.program_id]);
      data.annotations[program.program_id] = payload.record;
      if (!hadStoredAnnotation) {
        data.stats.stored_annotations += 1;
      }
      if (annotationBatchById.has(program.program_id)) {
        annotationBatchById.set(program.program_id, {
          ...annotationBatchById.get(program.program_id),
          status: "annotated",
        });
      }
      renderStoredAnnotation(program);
      renderStats();
    }
  } catch (error) {
    state.annotation.error = error instanceof Error ? error.message : String(error);
    state.annotation.statusText = state.annotation.error;
  } finally {
    state.annotation.isLoading = false;
    renderLiveAnnotation(program);
  }
}


function renderModuleTable() {
  if (!state.selectedProgramId) {
    elements.moduleSummary.textContent = "No program selected.";
    elements.moduleTableBody.innerHTML = `
      <tr>
        <td colspan="5">Select a program to inspect linked modules.</td>
      </tr>
    `;
    renderModuleDetail(null);
    return;
  }

  const modules = modulesByProgram.get(state.selectedProgramId) || [];
  const query = state.moduleQuery.toLowerCase();

  const filtered = modules.filter((module) => {
    if (!query) return true;
    const haystack = [
      module.module_id,
      module.dataset_key,
      module.tissue,
      module.disease,
      ...(module.top_genes || []),
    ]
      .join(" ")
      .toLowerCase();
    return haystack.includes(query);
  });

  if (!state.selectedModuleId || !filtered.some((module) => module.module_id === state.selectedModuleId)) {
    state.selectedModuleId = filtered[0]?.module_id || null;
  }

  elements.moduleSummary.textContent = `${filtered.length} module${filtered.length === 1 ? "" : "s"} shown for the selected program`;

  if (!filtered.length) {
    elements.moduleTableBody.innerHTML = `
      <tr>
        <td colspan="5">No module matched the current module filter.</td>
      </tr>
    `;
    renderModuleDetail(null);
    return;
  }

  elements.moduleTableBody.innerHTML = filtered
    .slice(0, 120)
    .map((module) => `
      <tr class="module-row ${module.module_id === state.selectedModuleId ? "is-active" : ""}" data-module-id="${escapeHtml(module.module_id)}">
        <td><span class="module-id">${escapeHtml(module.module_id)}</span></td>
        <td>${escapeHtml(module.dataset_key)}</td>
        <td>${escapeHtml(module.tissue || "Unknown")}</td>
        <td>${escapeHtml(module.module_size)}</td>
        <td>${escapeHtml((module.top_genes || []).slice(0, 5).join(", "))}</td>
      </tr>
    `)
    .join("");

  Array.from(elements.moduleTableBody.querySelectorAll("[data-module-id]")).forEach((row) => {
    row.addEventListener("click", () => {
      state.selectedModuleId = row.dataset.moduleId;
      renderModuleTable();
    });
  });

  const selectedModule =
    filtered.find((module) => module.module_id === state.selectedModuleId) || filtered[0];
  renderModuleDetail(selectedModule);
}


function renderModuleDetail(module) {
  if (!module) {
    elements.moduleDetail.classList.add("empty-state");
    elements.moduleDetail.textContent =
      "Click a module row to inspect dataset-level metadata and the top-ranked genes in that module.";
    return;
  }

  const dataset = datasetById.get(module.dataset_key) || {};
  const linkedProgram = programById.get(module.program_id);

  elements.moduleDetail.classList.remove("empty-state");
  elements.moduleDetail.innerHTML = `
    <h4>${escapeHtml(module.module_id)}</h4>
    <div class="module-detail-grid">
      <div class="detail-card">
        <p class="panel-kicker compact-kicker">Dataset context</p>
        <p><strong>${escapeHtml(module.dataset_key)}</strong></p>
        <p>${escapeHtml(dataset.dataset_title || "Dataset title unavailable")}</p>
      </div>
      <div class="detail-card">
        <p class="panel-kicker compact-kicker">Biological context</p>
        <p>Tissue: ${escapeHtml(module.tissue || dataset.tissue || "Unknown")}</p>
        <p>Disease: ${escapeHtml(module.disease || dataset.disease || "Unknown")}</p>
      </div>
      <div class="detail-card">
        <p class="panel-kicker compact-kicker">Linked program</p>
        <p>${escapeHtml(linkedProgram?.display_program_id || module.program_id)}</p>
        <p>${escapeHtml(linkedProgram?.annotation || "")}</p>
      </div>
      <div class="detail-card">
        <p class="panel-kicker compact-kicker">Top genes</p>
        <div class="tag-row">
          ${(module.top_genes || []).map((gene) => `<span class="tag">${escapeHtml(gene)}</span>`).join("")}
        </div>
      </div>
    </div>
  `;
}


function renderAll() {
  state.visibleResults = collectResults();
  ensureSelection();
  renderSearchFeedback();
  renderQuerySummary();
  renderResults();
  renderProgramDetail();
  renderModuleTable();
}


function init() {
  renderStats();
  initFilters();
  initProviderControls();
  updateModeButtons();
  bindEvents();
  renderAll();
}


init();
