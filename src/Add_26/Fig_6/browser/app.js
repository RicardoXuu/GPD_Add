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
  chartTooltip: document.getElementById("chart-tooltip"),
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


function setQueryState(mode, query) {
  state.mode = mode;
  state.query = query;
  elements.searchInput.value = query;
  updateModeButtons();
  renderAll();
}


function hideChartTooltip() {
  if (!elements.chartTooltip) return;
  elements.chartTooltip.classList.add("is-hidden");
}


function moveChartTooltip(clientX, clientY) {
  if (!elements.chartTooltip || elements.chartTooltip.classList.contains("is-hidden")) return;

  const padding = 18;
  const offset = 16;
  const rect = elements.chartTooltip.getBoundingClientRect();
  let left = clientX + offset;
  let top = clientY + offset;

  if (left + rect.width + padding > window.innerWidth) {
    left = clientX - rect.width - offset;
  }
  if (top + rect.height + padding > window.innerHeight) {
    top = clientY - rect.height - offset;
  }

  elements.chartTooltip.style.left = `${Math.max(padding, left)}px`;
  elements.chartTooltip.style.top = `${Math.max(padding, top)}px`;
}


function showChartTooltip(text, clientX, clientY) {
  if (!elements.chartTooltip || !text) return;
  elements.chartTooltip.textContent = text;
  elements.chartTooltip.classList.remove("is-hidden");
  moveChartTooltip(clientX, clientY);
}


function bindTooltipTargets(root) {
  if (!root || !elements.chartTooltip) return;

  Array.from(root.querySelectorAll("[data-tooltip]")).forEach((target) => {
    const tooltipText = target.getAttribute("data-tooltip");
    if (!tooltipText) return;

    target.addEventListener("mouseenter", (event) => {
      showChartTooltip(tooltipText, event.clientX, event.clientY);
    });
    target.addEventListener("mousemove", (event) => {
      moveChartTooltip(event.clientX, event.clientY);
    });
    target.addEventListener("mouseleave", () => {
      hideChartTooltip();
    });
    target.addEventListener("focus", () => {
      const rect = target.getBoundingClientRect();
      showChartTooltip(tooltipText, rect.left + (rect.width / 2), rect.top + (rect.height / 2));
    });
    target.addEventListener("blur", () => {
      hideChartTooltip();
    });
  });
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
      setQueryState(button.dataset.mode || "program", button.dataset.query || "");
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
      setQueryState("gene", button.dataset.gene || "");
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
    const dominantTissue = (program.tissue_distribution || [])[0];
    const leadTags = (program.top_hubs || []).slice(0, 3);
    const notePill = program.note || (program.rare ? "Rare program" : "");
    return `
      <article class="result-card ${program.program_id === state.selectedProgramId ? "is-active" : ""}" data-program-id="${escapeHtml(program.program_id)}">
        <div class="result-card-top">
          <div>
            <div class="result-title-row">
              <h3 class="result-title">${escapeHtml(program.annotation || "Unannotated program")}</h3>
              <span class="program-id">${escapeHtml(program.display_program_id)}</span>
            </div>
            <p class="result-subtitle">${escapeHtml(program.cell_type_group)} / ${escapeHtml(program.category)}</p>
          </div>
        </div>
        <div class="result-context-row">
          ${dominantTissue ? `<span class="result-lead-pill">Lead tissue: ${escapeHtml(dominantTissue.tissue)} ${escapeHtml(formatPercent(dominantTissue.fraction || 0))}</span>` : ""}
          ${notePill ? `<span class="result-context-pill">${escapeHtml(notePill)}</span>` : ""}
        </div>
        <div class="result-meta-grid">
          <div class="result-meta-block">
            <span class="result-meta-label">Modules</span>
            <span class="result-meta-value">${escapeHtml(program.module_count)}</span>
          </div>
          <div class="result-meta-block">
            <span class="result-meta-label">Networks</span>
            <span class="result-meta-value">${escapeHtml(program.network_count)}</span>
          </div>
          <div class="result-meta-block">
            <span class="result-meta-label">Genes</span>
            <span class="result-meta-value">${escapeHtml(program.program_size)}</span>
          </div>
        </div>
        <div class="result-signal-row">
          <span class="result-signal-label">Lead hubs</span>
          <div class="result-inline-tags">
            ${leadTags.length
              ? leadTags.map((hub) => `<span class="result-inline-tag">${escapeHtml(hub)}</span>`).join("")
              : '<span class="result-inline-tag">No hub annotation</span>'}
          </div>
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


function describeAnnulusSegment(cx, cy, innerRadius, outerRadius, startAngle, endAngle) {
  const outerStart = polarPoint(cx, cy, outerRadius, startAngle);
  const outerEnd = polarPoint(cx, cy, outerRadius, endAngle);
  const innerEnd = polarPoint(cx, cy, innerRadius, endAngle);
  const innerStart = polarPoint(cx, cy, innerRadius, startAngle);
  const largeArcFlag = endAngle - startAngle <= Math.PI ? "0" : "1";

  return [
    "M", outerStart.x.toFixed(2), outerStart.y.toFixed(2),
    "A", outerRadius.toFixed(2), outerRadius.toFixed(2), 0, largeArcFlag, 1, outerEnd.x.toFixed(2), outerEnd.y.toFixed(2),
    "L", innerEnd.x.toFixed(2), innerEnd.y.toFixed(2),
    "A", innerRadius.toFixed(2), innerRadius.toFixed(2), 0, largeArcFlag, 0, innerStart.x.toFixed(2), innerStart.y.toFixed(2),
    "Z",
  ].join(" ");
}


function clampNumber(value, min, max) {
  return Math.min(max, Math.max(min, value));
}


function formatPercent(value) {
  return `${(value * 100).toFixed(1)}%`;
}


function hexToRgba(hex, alpha) {
  const normalized = String(hex || "").trim();
  const match = normalized.match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
  if (!match) {
    return `rgba(29, 109, 103, ${alpha})`;
  }

  const raw = match[1].length === 3
    ? match[1].split("").map((part) => part + part).join("")
    : match[1];
  const red = Number.parseInt(raw.slice(0, 2), 16);
  const green = Number.parseInt(raw.slice(2, 4), 16);
  const blue = Number.parseInt(raw.slice(4, 6), 16);
  return `rgba(${red}, ${green}, ${blue}, ${alpha})`;
}


function geneBandColor(sampleWeightNorm, degreeWeightNorm) {
  const sample = clampNumber(sampleWeightNorm, 0, 1);
  const degree = clampNumber(degreeWeightNorm, 0, 1);
  const hue = 176 - (sample * 20) - (degree * 8);
  const saturation = 58 + (degree * 10);
  const lightness = 48 - (sample * 8) + ((1 - degree) * 6);
  return `hsl(${hue.toFixed(0)} ${saturation.toFixed(0)}% ${lightness.toFixed(0)}%)`;
}


function geneNodeColor(sampleWeightNorm, degreeWeightNorm) {
  const sample = clampNumber(sampleWeightNorm, 0, 1);
  const degree = clampNumber(degreeWeightNorm, 0, 1);
  const hue = 18 + (degree * 18) + (sample * 4);
  const saturation = 68;
  const lightness = 44 - (degree * 8);
  return `hsl(${hue.toFixed(0)} ${saturation}% ${lightness.toFixed(0)}%)`;
}


function renderGeneChart(program) {
  if (!program) {
    hideChartTooltip();
    elements.geneChord.classList.add("empty-state");
    elements.geneChord.textContent = "Select a program to view its weighted gene prominence profile.";
    return;
  }

  const genes = [...(program.gene_frequency_profile || [])]
    .sort((a, b) => {
      if ((b.sample_weight_norm || 0) !== (a.sample_weight_norm || 0)) {
        return (b.sample_weight_norm || 0) - (a.sample_weight_norm || 0);
      }
      return (b.degree_weight_norm || 0) - (a.degree_weight_norm || 0);
    })
    .slice(0, 10);

  if (!genes.length) {
    hideChartTooltip();
    elements.geneChord.classList.add("empty-state");
    elements.geneChord.textContent = "No weighted gene profile is available for this program.";
    return;
  }

  const totalVisibleWeight = genes.reduce((sum, gene) => sum + (gene.sample_weight_norm || 0), 0) || 1;
  const leadingGene = genes[0];
  const topThreeShare =
    genes.slice(0, 3).reduce((sum, gene) => sum + (gene.sample_weight_norm || 0), 0) / totalVisibleWeight;
  const strongestHub = [...genes].sort(
    (a, b) => (b.degree_weight_norm || 0) - (a.degree_weight_norm || 0),
  )[0] || leadingGene;

  const size = 452;
  const center = size / 2;
  const ringInner = 108;
  const ringBaseOuter = 132;
  const ringMaxOuter = 178;
  const nodeOrbit = 82;
  const guideRadius = 192;
  const step = (Math.PI * 2) / genes.length;

  const referenceLevels = [0.25, 0.5, 0.75, 1];
  const references = [];
  const spokes = [];
  const segments = [];
  const nodes = [];
  const labels = [];

  referenceLevels.forEach((level) => {
    const radius = ringBaseOuter + (level * (ringMaxOuter - ringBaseOuter));
    references.push(`
      <circle class="gene-reference" cx="${center}" cy="${center}" r="${radius.toFixed(2)}"
              fill="none" stroke="rgba(24, 35, 33, ${level === 1 ? "0.12" : "0.07"})" stroke-width="1" />
      <text class="gene-reference-label" x="${(center + 12).toFixed(2)}" y="${(center - radius - 6).toFixed(2)}">${level.toFixed(2)}</text>
    `);
  });

  genes.forEach((gene, index) => {
    const sample = clampNumber(gene.sample_weight_norm || 0, 0, 1);
    const degree = clampNumber(gene.degree_weight_norm || 0, 0, 1);
    const angle = (-Math.PI / 2) + (index * step);
    const startAngle = angle - (step * 0.31);
    const endAngle = angle + (step * 0.31);
    const outerRadius = ringBaseOuter + (sample * (ringMaxOuter - ringBaseOuter));
    const nodeRadius = 5.2 + (degree * 7.8);
    const anchor = Math.cos(angle) > 0.18 ? "start" : Math.cos(angle) < -0.18 ? "end" : "middle";
    const nodePoint = polarPoint(center, center, nodeOrbit, angle);
    const spokeStart = polarPoint(center, center, nodeOrbit + 10, angle);
    const spokeEnd = polarPoint(center, center, outerRadius - 6, angle);
    const guideStart = polarPoint(center, center, outerRadius + 4, angle);
    const guideMid = polarPoint(center, center, guideRadius, angle);
    const guideEndX = guideMid.x + (Math.cos(angle) >= 0 ? 18 : -18);
    const labelX = guideEndX + (Math.cos(angle) >= 0 ? 4 : -4);
    const labelY = guideMid.y - 3;
    const hitboxWidth = Math.max(54, gene.symbol.length * 8.6);
    const hitboxX =
      anchor === "start"
        ? labelX - 4
        : anchor === "end"
          ? labelX - hitboxWidth + 4
          : labelX - (hitboxWidth / 2);

    const title = `${gene.symbol} | frequency ${sample.toFixed(2)} | degree ${degree.toFixed(2)}`;
    const bandColor = geneBandColor(sample, degree);
    const nodeColor = geneNodeColor(sample, degree);
    const tooltipText = `${gene.symbol} · frequency ${sample.toFixed(2)} · degree ${degree.toFixed(2)} · click to run exact gene search`;

    spokes.push(`
      <line class="gene-spoke" x1="${spokeStart.x.toFixed(2)}" y1="${spokeStart.y.toFixed(2)}"
            x2="${spokeEnd.x.toFixed(2)}" y2="${spokeEnd.y.toFixed(2)}"
            stroke="rgba(24, 35, 33, ${0.12 + sample * 0.12})"
            stroke-width="${(1.3 + sample * 2).toFixed(2)}" />
    `);

    segments.push(`
      <path class="gene-band" data-gene-symbol="${escapeHtml(gene.symbol)}"
            data-tooltip="${escapeHtml(tooltipText)}" tabindex="0"
            d="${describeAnnulusSegment(center, center, ringInner, outerRadius, startAngle, endAngle)}"
            fill="${bandColor}" opacity="${(0.76 + sample * 0.2).toFixed(2)}">
        <title>${escapeHtml(title)}</title>
      </path>
    `);

    nodes.push(`
      <circle class="gene-node" data-gene-symbol="${escapeHtml(gene.symbol)}"
              data-tooltip="${escapeHtml(tooltipText)}" tabindex="0"
              cx="${nodePoint.x.toFixed(2)}" cy="${nodePoint.y.toFixed(2)}" r="${nodeRadius.toFixed(2)}"
              fill="${nodeColor}" stroke="${hexToRgba("#ffffff", 0.9)}" stroke-width="1.2">
        <title>${escapeHtml(title)}</title>
      </circle>
    `);

    labels.push(`
      <path class="gene-guide" d="M ${guideStart.x.toFixed(2)} ${guideStart.y.toFixed(2)}
                                  L ${guideMid.x.toFixed(2)} ${guideMid.y.toFixed(2)}
                                  L ${guideEndX.toFixed(2)} ${guideMid.y.toFixed(2)}"
            stroke="rgba(24, 35, 33, 0.16)" stroke-width="1.1" fill="none" />
      <rect class="gene-label-hit" data-gene-symbol="${escapeHtml(gene.symbol)}"
            data-tooltip="${escapeHtml(tooltipText)}" tabindex="0"
            x="${hitboxX.toFixed(2)}" y="${(labelY - 12).toFixed(2)}" width="${hitboxWidth.toFixed(2)}" height="26"
            rx="8" fill="transparent" />
      <text class="gene-label" x="${labelX.toFixed(2)}" y="${labelY.toFixed(2)}"
            text-anchor="${anchor}" dominant-baseline="middle" font-size="11.8">
        ${escapeHtml(gene.symbol)}
      </text>
      <text class="gene-reference-label" x="${labelX.toFixed(2)}" y="${(labelY + 13).toFixed(2)}"
            text-anchor="${anchor}" dominant-baseline="middle">
        f ${sample.toFixed(2)} / d ${degree.toFixed(2)}
      </text>
    `);
  });

  elements.geneChord.classList.remove("empty-state");
  elements.geneChord.innerHTML = `
    <div class="chart-shell gene-chart-shell">
      <div class="chart-stage">
        <svg class="gene-svg" viewBox="0 0 ${size} ${size}" role="img" aria-label="Gene prominence wheel">
          <circle cx="${center}" cy="${center}" r="${ringInner}" fill="rgba(29, 109, 103, 0.04)" stroke="rgba(24, 35, 33, 0.08)" />
          <circle cx="${center}" cy="${center}" r="${nodeOrbit + 18}" fill="rgba(255, 255, 255, 0.88)" stroke="rgba(24, 35, 33, 0.05)" />
          ${references.join("")}
          ${spokes.join("")}
          ${segments.join("")}
          ${nodes.join("")}
          <circle cx="${center}" cy="${center}" r="${nodeOrbit - 16}" fill="rgba(255, 253, 248, 0.96)" stroke="rgba(24, 35, 33, 0.06)" />
          <text class="gene-center-label" x="${center}" y="${center - 8}" text-anchor="middle" font-size="22">${escapeHtml(program.display_program_id)}</text>
          <text class="gene-reference-label" x="${center}" y="${center + 12}" text-anchor="middle">
            top ${escapeHtml(genes.length)} weighted genes
          </text>
          <text class="gene-reference-label" x="${center}" y="${center + 28}" text-anchor="middle">
            ${escapeHtml((program.annotation || "Program profile").slice(0, 30))}
          </text>
          ${labels.join("")}
        </svg>
      </div>
      <div class="chart-aside">
        <div class="chart-summary-grid">
          <div class="chart-stat">
            <span class="chart-stat-label">Lead gene</span>
            <span class="chart-stat-value">${escapeHtml(leadingGene.symbol)}</span>
            <span class="chart-stat-note">highest frequency contribution</span>
          </div>
          <div class="chart-stat">
            <span class="chart-stat-label">Top 3 share</span>
            <span class="chart-stat-value">${escapeHtml(formatPercent(topThreeShare))}</span>
            <span class="chart-stat-note">within the visible radial profile</span>
          </div>
          <div class="chart-stat">
            <span class="chart-stat-label">Strongest hub</span>
            <span class="chart-stat-value">${escapeHtml(strongestHub.symbol)}</span>
            <span class="chart-stat-note">highest secondary degree score</span>
          </div>
        </div>
        <div class="rank-list">
          ${genes.map((gene) => {
            const sample = clampNumber(gene.sample_weight_norm || 0, 0, 1);
            const degree = clampNumber(gene.degree_weight_norm || 0, 0, 1);
            const dotSize = 9 + (degree * 11);
            const tooltipText = `${gene.symbol} · frequency ${sample.toFixed(2)} · degree ${degree.toFixed(2)} · click to run exact gene search`;
            return `
              <button class="rank-row" type="button" data-gene-symbol="${escapeHtml(gene.symbol)}" data-tooltip="${escapeHtml(tooltipText)}">
                <span class="rank-gene">${escapeHtml(gene.symbol)}</span>
                <span class="rank-metrics">
                  <span class="mini-bar-track">
                    <span class="mini-bar-fill" style="width: ${(sample * 100).toFixed(1)}%; background: linear-gradient(90deg, ${hexToRgba("#1d6d67", 0.28)}, ${geneBandColor(sample, degree)});"></span>
                  </span>
                  <span class="degree-dot" style="width: ${dotSize.toFixed(1)}px; height: ${dotSize.toFixed(1)}px;"></span>
                </span>
                <span class="rank-value">f ${sample.toFixed(2)} / d ${degree.toFixed(2)}</span>
              </button>
            `;
          }).join("")}
        </div>
        <p class="chart-note">Click a gene sector, label, or ranked row to jump into exact gene search for that symbol.</p>
      </div>
    </div>
  `;

  Array.from(elements.geneChord.querySelectorAll("[data-gene-symbol]")).forEach((node) => {
    node.addEventListener("click", () => {
      const geneSymbol = node.getAttribute("data-gene-symbol");
      if (geneSymbol) {
        setQueryState("gene", geneSymbol);
      }
    });
  });
  bindTooltipTargets(elements.geneChord);
}


function renderTissueChart(program) {
  if (!program) {
    hideChartTooltip();
    elements.tissueChart.classList.add("empty-state");
    elements.tissueChart.textContent = "Select a program to view tissue and organ coverage.";
    return;
  }

  const allTissues = [...(program.tissue_distribution || [])]
    .filter((item) => item && item.tissue)
    .sort((a, b) => (b.count || 0) - (a.count || 0));

  if (!allTissues.length) {
    hideChartTooltip();
    elements.tissueChart.classList.add("empty-state");
    elements.tissueChart.textContent = "No tissue distribution is available for this program.";
    return;
  }

  const visibleTissues = allTissues.slice(0, 8);
  const hiddenCount = Math.max(allTissues.length - visibleTissues.length, 0);
  const totalCount = allTissues.reduce((sum, item) => sum + (item.count || 0), 0) || 1;
  const dominant = allTissues[0];
  const dominantShare = dominant.fraction ?? (dominant.count || 0) / totalCount;
  const visibleCoverage = visibleTissues.reduce(
    (sum, item) => sum + (item.fraction ?? (item.count || 0) / totalCount),
    0,
  );
  const hiddenCoverage = clampNumber(1 - visibleCoverage, 0, 1);
  const maxCount = Math.max(...visibleTissues.map((item) => item.count || 0), 1);

  const stackSegments = visibleTissues.map((item) => {
    const share = item.fraction ?? (item.count || 0) / totalCount;
    const tooltipText = `${item.tissue} · ${item.count} linked modules · ${formatPercent(share)} of visible program footprint · click to run strict tissue search`;
    return `
      <button class="tissue-stack-segment" type="button" data-tissue-name="${escapeHtml(item.tissue)}"
              data-tooltip="${escapeHtml(tooltipText)}"
              style="width: ${Math.max(share * 100, 5).toFixed(2)}%; --segment-color: ${escapeHtml(item.color || "#1d6d67")};"
              title="${escapeHtml(item.tissue)}: ${escapeHtml(item.count)} modules (${escapeHtml(formatPercent(share))})"></button>
    `;
  });

  if (hiddenCount && hiddenCoverage > 0) {
    stackSegments.push(`
      <span class="tissue-stack-segment is-muted"
            style="width: ${Math.max(hiddenCoverage * 100, 5).toFixed(2)}%;"
            title="${escapeHtml(`+${hiddenCount} additional tissues: ${formatPercent(hiddenCoverage)}`)}"></span>
    `);
  }

  elements.tissueChart.classList.remove("empty-state");
  elements.tissueChart.innerHTML = `
    <div class="chart-shell tissue-chart-shell">
      <div class="chart-summary-grid tissue-summary-grid">
        <div class="chart-stat">
          <span class="chart-stat-label">Dominant tissue</span>
          <span class="chart-stat-value">${escapeHtml(dominant.tissue)}</span>
          <span class="chart-stat-note">largest linked module footprint</span>
        </div>
        <div class="chart-stat">
          <span class="chart-stat-label">Dominance</span>
          <span class="chart-stat-value">${escapeHtml(formatPercent(dominantShare))}</span>
          <span class="chart-stat-note">share of all linked modules</span>
        </div>
        <div class="chart-stat">
          <span class="chart-stat-label">Breadth</span>
          <span class="chart-stat-value">${escapeHtml(String(allTissues.length))} tissues</span>
          <span class="chart-stat-note">top view covers ${escapeHtml(formatPercent(visibleCoverage))}</span>
        </div>
      </div>
      <div class="tissue-stack" aria-label="Tissue composition strip">
        ${stackSegments.join("")}
      </div>
      <div class="tissue-rank-grid">
        ${visibleTissues.map((item, index) => {
          const share = item.fraction ?? (item.count || 0) / totalCount;
          const widthPct = ((item.count || 0) / maxCount) * 100;
          const color = item.color || "#1d6d67";
          const tooltipText = `${item.tissue} · ${item.count} linked modules · ${formatPercent(share)} of all linked modules · click to run strict tissue search`;
          return `
            <button class="tissue-rank-row" type="button" data-tissue-name="${escapeHtml(item.tissue)}" data-tooltip="${escapeHtml(tooltipText)}" title="Search ${escapeHtml(item.tissue)} in strict context mode">
              <span class="tissue-rank">${String(index + 1).padStart(2, "0")}</span>
              <span class="tissue-name-cell">
                <span class="tissue-swatch" style="--swatch-color: ${escapeHtml(color)}; box-shadow: 0 0 0 4px ${hexToRgba(color, 0.14)};"></span>
                <span class="tissue-name-text">${escapeHtml(item.tissue)}</span>
              </span>
              <span class="tissue-bar-track" style="background: ${hexToRgba(color, 0.12)};">
                <span class="tissue-bar-fill" style="width: ${widthPct.toFixed(1)}%; --bar-color: ${escapeHtml(color)};"></span>
              </span>
              <span class="tissue-bar-meta">${escapeHtml(String(item.count))} modules · ${escapeHtml(formatPercent(share))}</span>
            </button>
          `;
        }).join("")}
      </div>
      <p class="tissue-more-note">${escapeHtml(
        hiddenCount
          ? `Top ${visibleTissues.length} tissues are shown here; ${hiddenCount} additional tissues are folded into the composition strip. Click a segment or row to run a strict tissue query.`
          : "Click a tissue segment or ranked row to run a strict tissue query from the browser."
      )}</p>
    </div>
  `;

  Array.from(elements.tissueChart.querySelectorAll("[data-tissue-name]")).forEach((node) => {
    node.addEventListener("click", () => {
      const tissueName = node.getAttribute("data-tissue-name");
      if (tissueName) {
        setQueryState("context", tissueName);
      }
    });
  });
  bindTooltipTargets(elements.tissueChart);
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
