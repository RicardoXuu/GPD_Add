const data = window.GPD_BROWSER_DATA;

if (!data) {
  throw new Error("GPD_BROWSER_DATA is missing. Re-run F6_01_build_resource_browser.py.");
}

const programById = new Map(data.programs.map((program) => [program.program_id, program]));
const modulesByProgram = new Map();
const datasetById = new Map(data.datasets.map((dataset) => [dataset.dataset_key, dataset]));
const geneKeys = Object.keys(data.gene_index).sort();
const geneLookup = new Map(geneKeys.map((gene) => [gene.toUpperCase(), gene]));
window.GPD_BROWSER_PROGRAM_DETAILS = window.GPD_BROWSER_PROGRAM_DETAILS || {};
const programDetailCache = window.GPD_BROWSER_PROGRAM_DETAILS;
const programDetailLoaders = new Map();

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
  localGeneFocus: {
    symbol: "",
    programId: "",
  },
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
    requestedProgramId: "",
    statusText: "Requires the local annotation service.",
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
  annotationContext: document.getElementById("annotation-context"),
  providerSelect: document.getElementById("provider-select"),
  modelSelect: document.getElementById("model-select"),
  apiKeyInput: document.getElementById("api-key-input"),
  saveAnnotationCheckbox: document.getElementById("save-annotation-checkbox"),
  annotateButton: document.getElementById("annotate-button"),
  annotationStatus: document.getElementById("annotation-status"),
  annotationOutputDetails: document.getElementById("annotation-output-details"),
  annotationOutputSummary: document.getElementById("annotation-output-summary"),
  liveAnnotation: document.getElementById("live-annotation"),
  moduleSearch: document.getElementById("module-search"),
  moduleSummary: document.getElementById("module-summary"),
  moduleTableBody: document.getElementById("module-table-body"),
  moduleDetail: document.getElementById("module-detail"),
};


function pickDefaultProgramId() {
  const preferred = ["M0001", "M0011", "M0113", "M0047", "M0120"];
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
  state.localGeneFocus = {
    symbol: "",
    programId: "",
  };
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


function resolveProgramDetailAssetUrl(programId) {
  const baseDir = data.program_detail_asset_dir || "assets/program_details";
  return new URL(`${baseDir}/${programId}.js`, document.baseURI).href;
}


function ensureProgramDetailLoaded(programId) {
  if (!programId) return Promise.resolve(null);
  if (programDetailCache[programId]) return Promise.resolve(programDetailCache[programId]);
  if (programDetailLoaders.has(programId)) return programDetailLoaders.get(programId);

  const promise = new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = resolveProgramDetailAssetUrl(programId);
    script.async = true;
    script.onload = () => {
      const detail = programDetailCache[programId];
      if (detail) {
        resolve(detail);
      } else {
        reject(new Error(`Program detail asset for ${programId} loaded without data.`));
      }
    };
    script.onerror = () => {
      reject(new Error(`Failed to load program detail asset for ${programId}.`));
    };
    document.head.appendChild(script);
  })
    .catch((error) => {
      console.error(error);
      return null;
    })
    .finally(() => {
      programDetailLoaders.delete(programId);
    });

  programDetailLoaders.set(programId, promise);
  return promise;
}


function updateCrossPageLinks(programId) {
  const expressionLink = document.getElementById("detail-expression-link");
  const diseaseLink = document.getElementById("detail-disease-link");
  if (expressionLink) {
    expressionLink.href = `expression.html?program=${encodeURIComponent(programId || "M0001")}`;
  }
  if (diseaseLink) {
    diseaseLink.href = `gwas.html?program=${encodeURIComponent(programId || "M0001")}`;
  }
}


function getGeneHighlightContext() {
  if (state.mode === "gene" && state.searchMeta.exactGene) {
    return {
      symbol: state.searchMeta.exactGene,
      scope: "search",
      programId: "",
    };
  }

  if (
    state.localGeneFocus.symbol &&
    state.localGeneFocus.programId &&
    state.localGeneFocus.programId === state.selectedProgramId
  ) {
    return {
      symbol: state.localGeneFocus.symbol,
      scope: "local",
      programId: state.localGeneFocus.programId,
    };
  }

  return {
    symbol: "",
    scope: "",
    programId: "",
  };
}


function isHighlightedGene(symbol) {
  const highlighted = getGeneHighlightContext().symbol;
  return Boolean(
    highlighted &&
    String(symbol || "").trim().toUpperCase() === highlighted.trim().toUpperCase(),
  );
}


function formatInteger(value) {
  const number = Number(value || 0);
  if (!Number.isFinite(number)) return "0";
  return number.toLocaleString("en-US");
}


function scrollHighlightedRowIntoView(root) {
  const row = root?.querySelector?.(".is-highlighted");
  if (row?.scrollIntoView) {
    row.scrollIntoView({ block: "nearest" });
  }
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


function renderAnnotationContext(program) {
  if (!elements.annotationContext) return;

  if (!program) {
    elements.annotationContext.innerHTML = `
      <div class="annotation-context-head">
        <span class="annotation-context-program">No program selected</span>
      </div>
      <p class="annotation-context-copy">Choose a program to inspect stored interpretations or try a different model.</p>
    `;
    return;
  }

  const stored = data.annotations?.[program.program_id];
  const leadTissue = (program.tissue_distribution || [])[0];
  const totalGenes = program.gene_frequency_profile?.length || program.program_size || 0;
  const statusLabel = stored ? "Stored record available" : "Live interpretation only";

  elements.annotationContext.innerHTML = `
    <div class="annotation-context-head">
      <span class="annotation-context-program">${escapeHtml(program.display_program_id)}</span>
      <span class="annotation-context-badge">${escapeHtml(statusLabel)}</span>
    </div>
    <div class="annotation-context-inline">
      <span class="annotation-context-stat-inline"><strong>${escapeHtml(totalGenes)}</strong> genes</span>
      <span class="annotation-context-stat-inline"><strong>${escapeHtml(program.module_count)}</strong> modules</span>
      <span class="annotation-context-stat-inline"><strong>${escapeHtml(leadTissue?.tissue || "Mixed")}</strong> lead tissue</span>
      <span class="annotation-context-stat-inline"><strong>${escapeHtml(program.cell_type_group || "Mixed")}</strong> context</span>
    </div>
  `;
}


function bindEvents() {
  window.addEventListener("resize", scheduleResponsiveRefresh);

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
    state.localGeneFocus = {
      symbol: "",
      programId: "",
    };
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


function getProgramGeneEntry(program, geneSymbol) {
  const target = String(geneSymbol || "").trim().toUpperCase();
  if (!target || !program?.gene_frequency_profile?.length) return null;

  return program.gene_frequency_profile.find(
    (gene) => String(gene.symbol || "").trim().toUpperCase() === target,
  ) || null;
}


function sortProgramsByGeneMatch(programs, geneSymbol) {
  return [...programs].sort((a, b) => {
    const aEntry = getProgramGeneEntry(a, geneSymbol);
    const bEntry = getProgramGeneEntry(b, geneSymbol);
    const aRank = Number(aEntry?.rank ?? Number.MAX_SAFE_INTEGER);
    const bRank = Number(bEntry?.rank ?? Number.MAX_SAFE_INTEGER);

    if (aRank !== bRank) return aRank - bRank;

    const aFrequency = Number(aEntry?.sample_num ?? -1);
    const bFrequency = Number(bEntry?.sample_num ?? -1);
    if (bFrequency !== aFrequency) return bFrequency - aFrequency;

    const aDegree = Number(aEntry?.degree ?? -1);
    const bDegree = Number(bEntry?.degree ?? -1);
    if (bDegree !== aDegree) return bDegree - aDegree;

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
        ? `Exact gene hit: ${exactGene}. Programs are ranked by the gene's frequency rank within each program.`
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

    return sortProgramsByGeneMatch(results, exactGene);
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
  const previousSelectedProgramId = state.selectedProgramId;
  if (!state.selectedProgramId || !visibleIds.has(state.selectedProgramId)) {
    state.selectedProgramId = state.visibleResults[0]?.program_id || null;
    state.selectedModuleId = null;
  }
  if (state.selectedProgramId !== previousSelectedProgramId) {
    state.localGeneFocus = {
      symbol: "",
      programId: "",
    };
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
  const filters = [
    state.filters.cellType !== "All" ? `cell group: ${state.filters.cellType}` : null,
    state.filters.category !== "All" ? `category: ${state.filters.category}` : null,
    state.filters.tissue !== "All" ? `tissue: ${state.filters.tissue}` : null,
  ].filter(Boolean);

  const filterSummary = filters.length
    ? `Active filters: ${filters.join(" / ")}.`
    : "No additional filter is active.";
  const viewSummary = state.visibleResults.length
    ? `${state.visibleResults.length} program${state.visibleResults.length === 1 ? "" : "s"} currently in view.`
    : "No program is visible under the current query and filters.";

  elements.querySummary.innerHTML = `
    <p>${escapeHtml(filterSummary)}</p>
    <p>${escapeHtml(viewSummary)}</p>
  `;
}


function renderResults() {
  const resultLimit = 25;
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
      </article>
    `;
  });

  elements.resultList.innerHTML = cards.join("") + (hiddenCount ? `
    <div class="result-card">
      <p class="result-subtitle">Only the first ${resultLimit} programs are shown here. ${hiddenCount} additional programs remain hidden until you narrow the query or filters.</p>
    </div>
  ` : "");

  Array.from(elements.resultList.querySelectorAll("[data-program-id]")).forEach((card) => {
    card.addEventListener("click", () => {
      state.selectedProgramId = card.dataset.programId;
      state.selectedModuleId = null;
      state.localGeneFocus = {
        symbol: "",
        programId: "",
      };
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
    updateCrossPageLinks("");
    renderAnnotationContext(null);
    renderGeneChart(null);
    renderTissueChart(null);
    renderStoredAnnotation(null);
    renderLiveAnnotation(null);
    return;
  }

  const dominantTissue = (program.tissue_distribution || [])[0];
  elements.detailTitle.textContent = `${program.display_program_id}`;
  elements.detailSubtitle.textContent = dominantTissue?.tissue
    ? `${dominantTissue.tissue} dominant tissue`
    : "Program overview";
  updateCrossPageLinks(program.program_id);

  const badges = [
    program.note || "",
    program.rare ? "Rare program" : "",
  ]
    .filter(Boolean)
    .map((label) => `<span class="result-inline-tag">${escapeHtml(label)}</span>`)
    .join("");

  elements.programDetail.innerHTML = `
    <div class="program-detail-grid">
      <div class="detail-card detail-overview-card">
        <div class="detail-overview-head">
          <div>
            <p class="panel-kicker compact-kicker">Program snapshot</p>
            <h3 class="detail-overview-title">${escapeHtml(`${program.cell_type_group} / ${program.category}`)}</h3>
            <p class="detail-overview-copy">
              ${escapeHtml(`${program.program_size} genes are linked across ${program.module_count} modules in this browser resource.`)}
            </p>
          </div>
          ${badges ? `<div class="result-inline-tags">${badges}</div>` : ""}
        </div>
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
      <div class="detail-card detail-identity-card">
        <p class="panel-kicker compact-kicker">Identity</p>
        <div class="detail-list">
          <div class="detail-list-row"><span>Cell group</span><strong>${escapeHtml(program.cell_type_group)}</strong></div>
          <div class="detail-list-row"><span>Category</span><strong>${escapeHtml(program.category)}</strong></div>
          <div class="detail-list-row"><span>Dominant tissue</span><strong>${escapeHtml(dominantTissue?.tissue || "Unspecified")}</strong></div>
        </div>
      </div>
    </div>
  `;

  renderAnnotationContext(program);
  renderGeneChart(program);
  renderTissueChart(program);
  renderStoredAnnotation(program);
  renderLiveAnnotation(program);
  ensureProgramDetailLoaded(program.program_id).then(() => {
    if (state.selectedProgramId === program.program_id) {
      renderModuleTable();
    }
  });
}


function polarPoint(cx, cy, radius, angle) {
  return {
    x: cx + radius * Math.cos(angle),
    y: cy + radius * Math.sin(angle),
  };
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

function resolveResponsiveChartWidth(element, fallbackWidth) {
  const rectWidth = element?.getBoundingClientRect?.().width || 0;
  const clientWidth = element?.clientWidth || 0;
  return Math.max(Math.round(rectWidth || clientWidth || fallbackWidth), 420);
}


function distributeOrbitLabels(items, minGap, minY, maxY) {
  if (!items.length) return [];

  const sorted = [...items].sort((a, b) => a.idealY - b.idealY);
  const span = Math.max(maxY - minY, 1);
  const gap = Math.min(minGap, span / Math.max(sorted.length - 1, 1));
  let cursor = minY;

  sorted.forEach((item) => {
    item.assignedY = Math.max(item.idealY, cursor);
    cursor = item.assignedY + gap;
  });

  const overflow = sorted[sorted.length - 1].assignedY - maxY;
  if (overflow > 0) {
    sorted.forEach((item) => {
      item.assignedY -= overflow;
    });
  }

  if (sorted[0].assignedY < minY) {
    const underflow = minY - sorted[0].assignedY;
    sorted.forEach((item) => {
      item.assignedY += underflow;
    });
  }

  for (let index = 1; index < sorted.length; index += 1) {
    if (sorted[index].assignedY - sorted[index - 1].assignedY < gap) {
      sorted[index].assignedY = sorted[index - 1].assignedY + gap;
    }
  }

  const finalOverflow = sorted[sorted.length - 1].assignedY - maxY;
  if (finalOverflow > 0) {
    for (let index = sorted.length - 1; index >= 0; index -= 1) {
      sorted[index].assignedY -= finalOverflow;
      if (index < sorted.length - 1 && sorted[index + 1].assignedY - sorted[index].assignedY < gap) {
        sorted[index].assignedY = sorted[index + 1].assignedY - gap;
      }
    }
  }

  if (sorted[0].assignedY < minY) {
    const correction = minY - sorted[0].assignedY;
    sorted.forEach((item) => {
      item.assignedY += correction;
    });
  }

  return sorted;
}


function renderGeneChart(program) {
  if (!program) {
    hideChartTooltip();
    elements.geneChord.classList.add("empty-state");
    elements.geneChord.textContent = "Select a program to view gene frequency and degree.";
    return;
  }

  const allGenes = [...(program.gene_frequency_profile || [])]
    .sort((a, b) => {
      if ((a.rank || 0) !== (b.rank || 0)) {
        return (a.rank || 0) - (b.rank || 0);
      }
      if ((b.sample_num || 0) !== (a.sample_num || 0)) {
        return (b.sample_num || 0) - (a.sample_num || 0);
      }
      return (b.degree || 0) - (a.degree || 0);
    });

  if (!allGenes.length) {
    hideChartTooltip();
    elements.geneChord.classList.add("empty-state");
    elements.geneChord.textContent = "No program gene profile is available for this program.";
    return;
  }

  const responsiveWidth = resolveResponsiveChartWidth(elements.geneChord, 760);
  const compactLayout = responsiveWidth < 760;
  const denseLayout = responsiveWidth < 620;
  const visibleGeneCount = Math.min(20, allGenes.length);
  const genes = allGenes.slice(0, visibleGeneCount);
  const totalGeneCount = allGenes.length;
  const hiddenGeneCount = Math.max(totalGeneCount - genes.length, 0);
  const sampleMax = Math.max(...allGenes.map((gene) => Number(gene.sample_num || 0)), 1);
  const degreeMax = Math.max(...allGenes.map((gene) => Number(gene.degree || 0)), 1);
  const geneHighlight = getGeneHighlightContext();
  const highlightedGene = geneHighlight.symbol;
  const labelRowsPerSide = Math.ceil(genes.length / 2);
  const labelBoxHeight = clampNumber(
    Math.round((denseLayout ? 28 : 32) - Math.max(labelRowsPerSide - 7, 0)),
    24,
    34,
  );
  const minLabelGap = Math.max(labelBoxHeight + (denseLayout ? 6 : 8), 28);
  const svgWidth = clampNumber(Math.round(responsiveWidth + (denseLayout ? 0 : 18)), 460, 980);
  const minOrbitHeight = (labelRowsPerSide * minLabelGap) + (denseLayout ? 180 : compactLayout ? 190 : 200);
  const svgHeight = clampNumber(
    Math.max(
      Math.round(svgWidth * (denseLayout ? 0.98 : compactLayout ? 0.88 : 0.76)),
      minOrbitHeight,
    ),
    denseLayout ? 560 : 540,
    denseLayout ? 860 : 780,
  );
  const centerX = Math.round(svgWidth * (denseLayout ? 0.5 : compactLayout ? 0.485 : 0.47));
  const centerY = Math.round(svgHeight * (denseLayout ? 0.44 : compactLayout ? 0.455 : 0.48));
  const baseRadius = Math.round(svgWidth * (denseLayout ? 0.125 : compactLayout ? 0.138 : 0.15));
  const maxRadius = Math.round(svgWidth * (denseLayout ? 0.215 : compactLayout ? 0.24 : 0.27));
  const nodeOrbitBase = Math.round(svgWidth * (denseLayout ? 0.07 : compactLayout ? 0.076 : 0.082));
  const nodeOrbitRange = Math.round(svgWidth * (denseLayout ? 0.035 : compactLayout ? 0.039 : 0.043));
  const labelColumnInset = Math.round(svgWidth * (denseLayout ? 0.035 : compactLayout ? 0.048 : 0.06));
  const labelColumnWidth = clampNumber(
    Math.round(svgWidth * (denseLayout ? 0.132 : compactLayout ? 0.14 : 0.15)),
    denseLayout ? 76 : 84,
    denseLayout ? 118 : 126,
  );
  const labelTop = denseLayout ? 78 : 84;
  const labelBottom = svgHeight - (denseLayout ? 80 : 68);
  const labelFontSize = denseLayout ? 11.4 : compactLayout ? 12.1 : 13.2;
  const step = (Math.PI * 2) / genes.length;
  const signalPalette = [
    "#bd6746", "#1b6f67", "#23847a", "#319a8f", "#56b59e", "#7ccab1", "#a9dec8",
    "#d8eee4", "#c28554", "#2c7f75", "#4aa796", "#7cbf8f", "#c0dcb3", "#d9c79a",
  ];
  const referenceLevels = [0.3, 0.6, 1];
  const references = [];
  const bars = [];
  const nodes = [];
  const labelItems = [];

  referenceLevels.forEach((level) => {
    const radius = baseRadius + (level * (maxRadius - baseRadius));
    references.push(`
      <circle class="gene-reference" cx="${centerX}" cy="${centerY}" r="${radius.toFixed(2)}"
              fill="none" stroke="rgba(24, 35, 33, ${level === 1 ? "0.12" : "0.06"})" stroke-width="1.2" stroke-dasharray="${level === 1 ? "0" : "3.5 7"}" />
    `);
  });

  genes.forEach((gene, index) => {
    const sample = clampNumber((gene.sample_num || 0) / sampleMax, 0, 1);
    const degree = clampNumber((gene.degree || 0) / degreeMax, 0, 1);
    const angle = (-Math.PI / 2) + (index * step);
    const outerRadius = baseRadius + (sample * (maxRadius - baseRadius));
    const nodeOrbit = nodeOrbitBase + (degree * nodeOrbitRange);
    const nodeRadius = 6 + (degree * 5.6);
    const barWidth = 18 + (sample * 5);
    const side = Math.cos(angle) >= 0 ? "right" : "left";
    const labelAnchor = side === "right" ? "start" : "end";
    const barStart = polarPoint(centerX, centerY, baseRadius - 12, angle);
    const barEnd = polarPoint(centerX, centerY, outerRadius, angle);
    const nodePoint = polarPoint(centerX, centerY, nodeOrbit, angle);
    const idealLabelPoint = polarPoint(centerX, centerY, maxRadius + (denseLayout ? 46 : 54), angle);
    const boxWidth = clampNumber(
      Math.max(labelColumnWidth, 22 + (gene.symbol.length * (denseLayout ? 7.3 : 8.5))),
      labelColumnWidth,
      denseLayout ? 126 : 138,
    );
    const connectorStart = polarPoint(centerX, centerY, outerRadius + 10, angle);
    const barColor = signalPalette[index] || signalPalette[signalPalette.length - 1];
    const nodeColor = index === 0 ? "#9f4b31" : degree > 0.62 ? "#c67d37" : "#d8a662";
    const isHighlighted = highlightedGene && isHighlightedGene(gene.symbol);
    const tooltipText = `${gene.symbol} · frequency ${formatInteger(gene.sample_num)} · degree ${formatInteger(gene.degree)} · click to highlight within this program`;

    bars.push(`
      <line class="gene-band${isHighlighted ? " is-highlighted" : ""}" data-gene-symbol="${escapeHtml(gene.symbol)}"
            data-tooltip="${escapeHtml(tooltipText)}" tabindex="0"
            x1="${barStart.x.toFixed(2)}" y1="${barStart.y.toFixed(2)}"
            x2="${barEnd.x.toFixed(2)}" y2="${barEnd.y.toFixed(2)}"
            stroke="${barColor}" stroke-width="${barWidth.toFixed(2)}" stroke-linecap="round" />
    `);

    nodes.push(`
      <circle class="gene-node${isHighlighted ? " is-highlighted" : ""}" data-gene-symbol="${escapeHtml(gene.symbol)}"
              data-tooltip="${escapeHtml(tooltipText)}" tabindex="0"
              cx="${nodePoint.x.toFixed(2)}" cy="${nodePoint.y.toFixed(2)}" r="${nodeRadius.toFixed(2)}"
              fill="${nodeColor}" stroke="${hexToRgba("#ffffff", 0.92)}" stroke-width="2" />
    `);

    labelItems.push({
      gene,
      sample,
      degree,
      side,
      anchor: labelAnchor,
      idealY: clampNumber(idealLabelPoint.y, labelTop, labelBottom),
      boxWidth,
      barColor,
      tooltipText,
      connectorStart,
    });
  });

  const leftLabels = distributeOrbitLabels(
    labelItems.filter((item) => item.side === "left"),
    minLabelGap,
    labelTop,
    labelBottom,
  );
  const rightLabels = distributeOrbitLabels(
    labelItems.filter((item) => item.side === "right"),
    minLabelGap,
    labelTop,
    labelBottom,
  );
  const labels = [...leftLabels, ...rightLabels].map((item) => {
    const boxX = item.side === "right"
      ? svgWidth - labelColumnInset - item.boxWidth
      : labelColumnInset;
    const boxY = item.assignedY - (labelBoxHeight / 2);
    const labelTextX = item.side === "right"
      ? boxX + 14
      : boxX + item.boxWidth - 14;
    const connectorEndX = item.side === "right" ? boxX : boxX + item.boxWidth;
    const connectorMidX = item.side === "right"
      ? connectorEndX - (denseLayout ? 12 : 18)
      : connectorEndX + (denseLayout ? 12 : 18);
    const connectorPath = `M ${item.connectorStart.x.toFixed(2)} ${item.connectorStart.y.toFixed(2)} Q ${connectorMidX.toFixed(2)} ${item.assignedY.toFixed(2)} ${connectorEndX.toFixed(2)} ${item.assignedY.toFixed(2)}`;

    return `
      <path class="gene-guide" d="${connectorPath}"
            stroke="rgba(24, 35, 33, 0.15)" stroke-width="1.4" fill="none" />
      <rect class="gene-label-hit${isHighlightedGene(item.gene.symbol) ? " is-highlighted" : ""}" data-gene-symbol="${escapeHtml(item.gene.symbol)}"
            data-tooltip="${escapeHtml(item.tooltipText)}" tabindex="0"
            x="${boxX.toFixed(2)}" y="${boxY.toFixed(2)}" width="${item.boxWidth.toFixed(2)}" height="${labelBoxHeight}"
            rx="12" fill="rgba(255, 254, 250, 0.96)" stroke="${hexToRgba(item.barColor, 0.2)}" stroke-width="1" />
      <text class="gene-label" x="${labelTextX.toFixed(2)}" y="${(item.assignedY - 1).toFixed(2)}"
            text-anchor="${item.anchor}" dominant-baseline="middle" font-size="${labelFontSize}">
        ${escapeHtml(item.gene.symbol)}
      </text>
    `;
  });

  const geneRows = allGenes.map((gene) => {
    const tooltipText = `${gene.symbol} · frequency ${formatInteger(gene.sample_num)} · degree ${formatInteger(gene.degree)}`;
    return `
      <div class="gene-list-row${isHighlightedGene(gene.symbol) ? " is-highlighted" : ""}" data-tooltip="${escapeHtml(tooltipText)}">
        <span class="gene-list-rank">${escapeHtml(String(gene.rank))}</span>
        <span class="gene-list-symbol">${escapeHtml(gene.symbol)}</span>
        <span class="gene-list-value">${escapeHtml(formatInteger(gene.sample_num))}</span>
        <span class="gene-list-value">${escapeHtml(formatInteger(gene.degree))}</span>
      </div>
    `;
  });

  elements.geneChord.classList.remove("empty-state");
  elements.geneChord.innerHTML = `
    <div class="chart-shell gene-chart-shell">
      <div class="gene-stage-panel">
        <svg class="gene-svg orbit-svg" viewBox="0 0 ${svgWidth} ${svgHeight}" role="img" aria-label="Program gene overview">
          <defs>
            <radialGradient id="geneStageGlow" cx="50%" cy="46%" r="64%">
              <stop offset="0%" stop-color="rgba(29, 109, 103, 0.06)" />
              <stop offset="58%" stop-color="rgba(255, 255, 255, 0.94)" />
              <stop offset="100%" stop-color="rgba(248, 243, 234, 0.98)" />
            </radialGradient>
          </defs>
          <rect x="16" y="16" width="${svgWidth - 32}" height="${svgHeight - 32}" rx="30" fill="url(#geneStageGlow)" />
          <circle cx="${centerX}" cy="${centerY}" r="${baseRadius - 18}" fill="rgba(255, 255, 255, 0.94)" stroke="rgba(24, 35, 33, 0.05)" />
          <circle cx="${centerX}" cy="${centerY}" r="${nodeOrbitBase + nodeOrbitRange + 8}" fill="none" stroke="rgba(191, 144, 88, 0.18)" stroke-width="1.3" />
          ${references.join("")}
          ${bars.join("")}
          ${nodes.join("")}
          <circle cx="${centerX}" cy="${centerY}" r="${nodeOrbitBase - 10}" fill="rgba(255, 253, 248, 0.98)" stroke="rgba(24, 35, 33, 0.06)" />
          <text class="gene-center-label" x="${centerX}" y="${centerY - 12}" text-anchor="middle" font-size="30">${escapeHtml(program.display_program_id)}</text>
          <text class="gene-reference-label" x="${centerX}" y="${centerY + 16}" text-anchor="middle">
            frequency / degree
          </text>
          ${labels.join("")}
        </svg>
      </div>
      <div class="gene-list-panel">
        <div class="gene-list-head">
          <div>
            <p class="panel-kicker compact-kicker">All genes</p>
            <h4>${escapeHtml(`${totalGeneCount} genes in ${program.display_program_id}`)}</h4>
          </div>
          <span class="chart-caption">${escapeHtml(
            geneHighlight.scope === "search"
              ? `Search highlight: ${highlightedGene}`
              : geneHighlight.scope === "local"
                ? `Local highlight: ${highlightedGene}`
                : "Sorted by rank"
          )}</span>
        </div>
        <div class="gene-list-columns">
          <span>Rank</span>
          <span>Gene</span>
          <span>Frequency</span>
          <span>Degree</span>
        </div>
        <div class="gene-list-scroll">
          ${geneRows.join("")}
        </div>
      </div>
      <p class="chart-note">${escapeHtml(
        hiddenGeneCount
          ? `The overview shows the top ${genes.length} genes by frequency rank. The scroll window below lists all ${totalGeneCount} genes for this program.`
          : `The overview and the scroll window both show all ${totalGeneCount} genes for this program.`
      )}</p>
    </div>
  `;

  Array.from(elements.geneChord.querySelectorAll("[data-gene-symbol]")).forEach((node) => {
    node.addEventListener("click", () => {
      const geneSymbol = node.getAttribute("data-gene-symbol");
      if (geneSymbol) {
        const currentSymbol = state.localGeneFocus.programId === program.program_id
          ? state.localGeneFocus.symbol
          : "";
        state.localGeneFocus = currentSymbol === geneSymbol
          ? { symbol: "", programId: "" }
          : { symbol: geneSymbol, programId: program.program_id };
        renderGeneChart(program);
        renderModuleTable();
      }
    });
  });
  bindTooltipTargets(elements.geneChord);
  scrollHighlightedRowIntoView(elements.geneChord);
}


let responsiveRenderTimer = null;
let chartResizeObserver = null;


function scheduleResponsiveRefresh() {
  window.clearTimeout(responsiveRenderTimer);
  responsiveRenderTimer = window.setTimeout(() => {
    const program = programById.get(state.selectedProgramId);
    renderGeneChart(program || null);
    renderTissueChart(program || null);
  }, 80);
}


function initResponsiveObservers() {
  if (typeof ResizeObserver !== "function" || chartResizeObserver) return;

  chartResizeObserver = new ResizeObserver(() => {
    scheduleResponsiveRefresh();
  });

  [elements.geneChord, elements.tissueChart].forEach((element) => {
    if (element) {
      chartResizeObserver.observe(element);
    }
  });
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
    const tooltipText = `${item.tissue} · ${item.count} linked modules · ${formatPercent(share)} of the program module count`;
    return `
      <span class="tissue-stack-segment"
              data-tooltip="${escapeHtml(tooltipText)}"
              style="width: ${Math.max(share * 100, 5).toFixed(2)}%; --segment-color: ${escapeHtml(item.color || "#1d6d67")};"
              title="${escapeHtml(item.tissue)}: ${escapeHtml(item.count)} modules (${escapeHtml(formatPercent(share))})"></span>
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
          <span class="chart-stat-note">largest linked module count</span>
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
          const tooltipText = `${item.tissue} · ${item.count} linked modules · ${formatPercent(share)} of all linked modules`;
          return `
            <div class="tissue-rank-row" data-tooltip="${escapeHtml(tooltipText)}">
              <span class="tissue-rank">${String(index + 1).padStart(2, "0")}</span>
              <span class="tissue-name-cell">
                <span class="tissue-swatch" style="--swatch-color: ${escapeHtml(color)}; box-shadow: 0 0 0 4px ${hexToRgba(color, 0.14)};"></span>
                <span class="tissue-name-text">${escapeHtml(item.tissue)}</span>
              </span>
              <span class="tissue-bar-track" style="background: ${hexToRgba(color, 0.12)};">
                <span class="tissue-bar-fill" style="width: ${widthPct.toFixed(1)}%; --bar-color: ${escapeHtml(color)};"></span>
              </span>
              <span class="tissue-bar-meta">${escapeHtml(String(item.count))} modules · ${escapeHtml(formatPercent(share))}</span>
            </div>
          `;
        }).join("")}
      </div>
      <p class="tissue-more-note">${escapeHtml(
        "Module counts are summarized across all observed tissues for this program."
      )}</p>
    </div>
  `;
  bindTooltipTargets(elements.tissueChart);
}


function renderInlineMarkdown(text) {
  return escapeHtml(text).replace(/\*\*(.+?)\*\*/g, "<strong>$1</strong>");
}


function renderAnnotationList(items, emptyText) {
  if (!items?.length) {
    return `<p class="annotation-empty-copy">${escapeHtml(emptyText)}</p>`;
  }
  return `
    <ul class="annotation-list">
      ${items.map((item) => `<li>${renderInlineMarkdown(item)}</li>`).join("")}
    </ul>
  `;
}


function renderAnnotationGeneRow(genes) {
  if (!genes?.length) {
    return '<p class="annotation-empty-copy">No highlighted genes were retained in this section.</p>';
  }
  return `
    <div class="annotation-gene-row">
      ${genes.map((gene) => `
        <span class="annotation-gene-chip">
          <strong>${escapeHtml(gene.symbol)}</strong>
          <span>F ${escapeHtml(formatInteger(gene.frequency || 0))} · D ${escapeHtml(formatInteger(gene.degree || 0))}</span>
        </span>
      `).join("")}
    </div>
  `;
}


function toTitleCaseWords(value) {
  return String(value || "")
    .replace(/[_-]+/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .replace(/\b([a-z])/g, (match) => match.toUpperCase());
}


function resolveAnnotationMeta(record, summary) {
  const rawMode = String(record?.program_mode || summary?.program_mode || "mixed").trim() || "mixed";
  const rawConfidence = String(record?.confidence_level || summary?.confidence_level || "Low").trim() || "Low";
  const confidenceTone = rawConfidence.toLowerCase() === "high"
    ? "high"
    : rawConfidence.toLowerCase() === "medium"
      ? "medium"
      : rawConfidence.toLowerCase() === "low"
        ? "low"
        : "neutral";

  return {
    confidenceLabel: toTitleCaseWords(rawConfidence),
    confidenceTone,
    modeLabel: toTitleCaseWords(rawMode),
  };
}


function renderAnnotationTitleChips(record, summary) {
  const meta = resolveAnnotationMeta(record, summary);
  return `
    <div class="annotation-title-chips">
      <span
        class="annotation-title-chip tone-${escapeHtml(meta.confidenceTone)}"
        data-tooltip="${escapeHtml("Model-reported confidence for the final verdict. This reflects how strongly the returned explanation matches the supplied evidence.")}"
        tabindex="0"
      >
        ${escapeHtml(`Confidence ${meta.confidenceLabel}`)}
      </span>
      <span
        class="annotation-title-chip tone-mode"
        data-tooltip="${escapeHtml("Program mode describes whether the program mainly reflects cell identity, state, biological activity, developmental biology, disease or stress response, or a mixture of these signals.")}"
        tabindex="0"
      >
        ${escapeHtml(meta.modeLabel)}
      </span>
    </div>
  `;
}


function renderEvidenceGroups(groups) {
  if (!groups?.length) {
    return '<p class="annotation-empty-copy">No structured evidence groups are available.</p>';
  }
  return `
    <div class="annotation-evidence-stack">
      ${groups.map((group) => `
        <article class="annotation-evidence-card">
          <div class="annotation-evidence-head">
            <h5>${escapeHtml(group.label || "Evidence group")}</h5>
          </div>
          ${group.summary ? `<p class="annotation-evidence-copy">${escapeHtml(group.summary)}</p>` : ""}
          ${renderAnnotationGeneRow(group.genes || [])}
        </article>
      `).join("")}
    </div>
  `;
}


function buildInterpretationMetaChips(item) {
  const chips = [];
  if (item.program_mode) {
    chips.push(`<span class="annotation-inline-chip tone-mode">${escapeHtml(toTitleCaseWords(item.program_mode))}</span>`);
  }
  if (item.confidence) {
    chips.push(`<span class="annotation-inline-chip tone-${escapeHtml(String(item.confidence).toLowerCase())}">${escapeHtml(`Confidence ${item.confidence}`)}</span>`);
  }
  return chips.join("");
}


function renderInterpretationCard(item, { emphasis = "secondary" } = {}) {
  return `
    <article class="annotation-interpretation-card${emphasis === "primary" ? " is-primary" : ""}">
      <div class="annotation-interpretation-head">
        <div>
          <span class="annotation-rank-label">${escapeHtml(String(item.rank).padStart(2, "0"))}</span>
          <h5>${escapeHtml(item.title)}</h5>
        </div>
        <div class="annotation-mini-meta">
          ${buildInterpretationMetaChips(item)}
        </div>
      </div>
      <p class="annotation-interpretation-copy">${escapeHtml(item.summary || "No summary provided.")}</p>
      ${renderAnnotationGeneRow(item.supporting_genes || [])}
      <div class="annotation-subsection">
        <span class="annotation-subtitle">Supporting evidence</span>
        ${renderAnnotationList(item.supporting_evidence || [], "No supporting evidence was summarized.")}
      </div>
      ${item.counter_evidence?.length
        ? `
          <div class="annotation-subsection">
            <span class="annotation-subtitle">Counter evidence</span>
            ${renderAnnotationList(item.counter_evidence || [], "No explicit counter-evidence was listed.")}
          </div>
        `
        : ""}
    </article>
  `;
}


function renderInterpretationCards(items) {
  if (!items?.length) {
    return '<p class="annotation-empty-copy">No structured candidate interpretations are available.</p>';
  }

  const [primary, ...secondary] = items;

  return `
    <div class="annotation-interpretation-stack">
      ${renderInterpretationCard(primary, { emphasis: "primary" })}
      ${secondary.length
        ? renderCollapsibleAnnotationSection(
          "Additional interpretations",
          secondary.map((item) => renderInterpretationCard(item)).join(""),
          {
            summaryText: `${secondary.length} hidden`,
          },
        )
        : ""}
    </div>
  `;
}


function renderCollapsibleAnnotationSection(title, body, { summaryText = "", open = false, className = "" } = {}) {
  const summaryCopy = summaryText ? `<span>${escapeHtml(summaryText)}</span>` : "";
  return `
    <details class="annotation-collapse${className ? ` ${className}` : ""}"${open ? " open" : ""}>
      <summary>
        <strong>${escapeHtml(title)}</strong>
        ${summaryCopy}
      </summary>
      <div class="annotation-collapse-body">
        ${body}
      </div>
    </details>
  `;
}


function renderAnnotationStructured(record) {
  const structured = record?.structured || {};
  const summary = structured.summary || {};
  const validation = structured.validation_notes || {};
  const implications = structured.cell_type_state_implications || [];
  const hasValidationNotes = Boolean(
    validation.supported_points?.length
      || validation.overreach_risks?.length
      || validation.ambiguity_notes?.length
      || validation.review_recommendation,
  );
  const potentialApplications = structured.potential_applications || [];

  return `
    <div class="annotation-summary-card">
      <div>
        <p class="panel-kicker compact-kicker">Final verdict</p>
        <div class="annotation-verdict-row">
          <h4 class="annotation-verdict-title">${escapeHtml(summary.verdict_title || "Program interpretation")}</h4>
          ${renderAnnotationTitleChips(record, summary)}
        </div>
        <p class="annotation-verdict-copy">${escapeHtml(summary.verdict || "No final verdict text is available.")}</p>
        ${summary.dominant_implication ? `<p class="annotation-verdict-note">${escapeHtml(summary.dominant_implication)}</p>` : ""}
      </div>
    </div>
    <div class="annotation-section-grid">
      <section class="annotation-section-card">
        <div class="annotation-section-head">
          <h4>Possible interpretations</h4>
        </div>
        ${renderInterpretationCards(structured.possible_interpretations || [])}
      </section>
      <section class="annotation-section-card">
        <div class="annotation-section-head">
          <h4>Evidence groups</h4>
        </div>
        ${renderEvidenceGroups(structured.evidence_groups || [])}
      </section>
      ${implications.length
        ? renderCollapsibleAnnotationSection(
          "Cell type / state implications",
          renderAnnotationList(
            implications,
            "No extra cell type or state implication was retained beyond the broader verdict.",
          ),
          {
            summaryText: `${implications.length} item${implications.length > 1 ? "s" : ""}`,
          },
        )
        : ""}
      ${hasValidationNotes
        ? renderCollapsibleAnnotationSection(
          "Validation notes",
          `
            <div class="annotation-validation-grid">
              <div class="annotation-subsection">
                <span class="annotation-subtitle">Supported points</span>
                ${renderAnnotationList(validation.supported_points || [], "No supported points were summarized.")}
              </div>
              <div class="annotation-subsection">
                <span class="annotation-subtitle">Overreach risks</span>
                ${renderAnnotationList(validation.overreach_risks || [], "No major overreach risk was flagged.")}
              </div>
              <div class="annotation-subsection">
                <span class="annotation-subtitle">Ambiguity notes</span>
                ${renderAnnotationList(validation.ambiguity_notes || [], "No extra ambiguity note was retained.")}
              </div>
              ${validation.review_recommendation
                ? `
                  <div class="annotation-subsection">
                    <span class="annotation-subtitle">Review recommendation</span>
                    <p class="annotation-review-copy">${escapeHtml(validation.review_recommendation)}</p>
                  </div>
                `
                : ""}
            </div>
          `,
          {
            summaryText: "Open to inspect review notes",
          },
        )
        : ""}
      ${potentialApplications.length
        ? `
          <section class="annotation-section-card">
            <div class="annotation-section-head">
              <h4>Potential applications</h4>
            </div>
            ${renderAnnotationList(potentialApplications, "No explicit application note was retained.")}
          </section>
        `
        : ""}
    </div>
    ${renderCollapsibleAnnotationSection(
      "Raw markdown",
      renderAnnotationMarkdown(record.markdown || ""),
      {
        summaryText: "Original text export",
        className: "annotation-raw-card",
      },
    )}
  `;
}


function renderAnnotationRecordShell({
  kicker,
  title,
  badge,
  record,
  emptyCopy,
}) {
  const badgeMarkup = badge ? `<span class="annotation-badge">${escapeHtml(badge)}</span>` : "";
  const metaMarkup = record
    ? `
      <div class="annotation-meta">
        ${record.provider_label || record.provider ? `<span class="annotation-source-chip is-provider">${escapeHtml(record.provider_label || record.provider || "Provider")}</span>` : ""}
        ${record.model ? `<span class="annotation-source-chip is-model">${escapeHtml(record.model)}</span>` : ""}
      </div>
    `
    : "";
  const body = record?.structured
    ? renderAnnotationStructured(record)
    : renderAnnotationMarkdown(record?.markdown || "");

  return `
    <div class="annotation-head">
      <div>
        <p class="panel-kicker compact-kicker">${escapeHtml(kicker)}</p>
        <h3>${escapeHtml(title)}</h3>
      </div>
      ${badgeMarkup}
    </div>
    ${metaMarkup}
    ${record ? body : `<p>${escapeHtml(emptyCopy)}</p>`}
  `;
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

    if (/^Program\s*-/.test(line) || /^Possible biological functions/.test(line) || /^Cell type \/ state implications/.test(line) || /^Final Verdict/.test(line) || /^Potential applications/.test(line)) {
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
    elements.storedAnnotation.innerHTML = renderAnnotationRecordShell({
      kicker: "Stored interpretation",
      title: "No program selected",
      badge: "",
      record: null,
      emptyCopy: "Stored structured interpretations will appear here once a program is selected and records exist in the browser database.",
    });
    bindTooltipTargets(elements.storedAnnotation);
    return;
  }

  const stored = data.annotations?.[program.program_id];

  if (!stored) {
    elements.storedAnnotation.classList.add("empty-state");
    elements.storedAnnotation.innerHTML = renderAnnotationRecordShell({
      kicker: "Stored interpretation",
      title: "No stored interpretation yet",
      badge: "",
      record: null,
      emptyCopy: `No stored interpretation is currently available for ${program.display_program_id}. Use the live workspace below to generate one.`,
    });
    bindTooltipTargets(elements.storedAnnotation);
    return;
  }

  elements.storedAnnotation.classList.remove("empty-state");
  elements.storedAnnotation.innerHTML = renderAnnotationRecordShell({
    kicker: "Stored interpretation",
    title: `${program.display_program_id} interpretation`,
    badge: stored.generated_at || "Stored record",
    record: stored,
    emptyCopy: "",
  });
  bindTooltipTargets(elements.storedAnnotation);
}


function renderLiveAnnotation(program) {
  updateAnnotateButtonState();
  elements.annotationStatus.textContent = state.annotation.statusText;
  elements.annotationStatus.className = `annotation-status ${
    state.annotation.isLoading
      ? "status-loading"
      : state.annotation.error
        ? "status-error"
        : state.annotation.record
          ? "status-success"
          : "status-idle"
  }`;
  updateAnnotationOutputDisclosure(program);

  if (!program) {
    elements.liveAnnotation.classList.add("empty-state");
    elements.liveAnnotation.innerHTML = `
      <div class="annotation-console-state">
        <h4>Live output unavailable</h4>
        <p>Select a program to open the annotation workspace.</p>
      </div>
    `;
    bindTooltipTargets(elements.liveAnnotation);
    return;
  }

  if (state.annotation.record?.program_id === program.program_id) {
    elements.liveAnnotation.classList.remove("empty-state");
    elements.liveAnnotation.innerHTML = renderAnnotationRecordShell({
      kicker: "Live interpretation",
      title: `${program.display_program_id} live interpretation`,
      badge: state.annotation.record.generated_at || "Live result",
      record: state.annotation.record,
      emptyCopy: "",
    });
    bindTooltipTargets(elements.liveAnnotation);
    return;
  }

  elements.liveAnnotation.classList.add("empty-state");
  elements.liveAnnotation.innerHTML = state.annotation.isLoading
    ? `
      <div class="annotation-console-state">
        <h4>Running interpretation pipeline</h4>
        <p>Submitting ${escapeHtml(program.display_program_id)} to ${escapeHtml(state.annotation.provider)}.</p>
      </div>
    `
    : `
      <div class="annotation-console-state">
        <h4>Ready for live interpretation</h4>
        <p>Choose a provider and model, then run a fresh interpretation for ${escapeHtml(program.display_program_id)}.</p>
      </div>
    `;
  bindTooltipTargets(elements.liveAnnotation);
}


function updateAnnotationOutputDisclosure(program) {
  if (!elements.annotationOutputDetails || !elements.annotationOutputSummary) return;

  if (!program) {
    elements.annotationOutputDetails.open = false;
    elements.annotationOutputSummary.textContent = "Run an online interpretation to open";
    return;
  }

  const sameProgram = state.annotation.requestedProgramId === program.program_id;
  const hasLiveResult = state.annotation.record?.program_id === program.program_id;

  if (state.annotation.isLoading && sameProgram) {
    elements.annotationOutputDetails.open = true;
    elements.annotationOutputSummary.textContent = "Running now";
    return;
  }

  if (hasLiveResult) {
    elements.annotationOutputDetails.open = true;
    elements.annotationOutputSummary.textContent = state.annotation.record.generated_at
      ? `Updated ${state.annotation.record.generated_at}`
      : "Latest live result";
    return;
  }

  if (state.annotation.error && sameProgram) {
    elements.annotationOutputDetails.open = true;
    elements.annotationOutputSummary.textContent = "Request failed";
    return;
  }

  elements.annotationOutputDetails.open = false;
  elements.annotationOutputSummary.textContent = "Run an online interpretation to open";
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
  elements.annotateButton.textContent = state.annotation.isLoading
    ? "Running..."
    : "Run interpretation";
}


async function requestLiveAnnotation() {
  const program = programById.get(state.selectedProgramId);
  if (!program || state.annotation.isLoading) return;

  state.annotation.isLoading = true;
  state.annotation.requestedProgramId = program.program_id;
  state.annotation.statusText = `Submitting ${program.display_program_id}.`;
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
      ? `Completed and saved for ${program.display_program_id}.`
      : `Completed for ${program.display_program_id}.`;

    if (payload.saved) {
      const hadStoredAnnotation = Boolean(data.annotations[program.program_id]);
      data.annotations[program.program_id] = payload.record;
      if (!hadStoredAnnotation) {
        data.stats.stored_annotations += 1;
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
        <td colspan="4">Select a program to inspect linked modules.</td>
      </tr>
    `;
    renderModuleDetail(null);
    return;
  }

  const modules = modulesByProgram.get(state.selectedProgramId) || [];
  const query = state.moduleQuery.toLowerCase();
  const geneHighlight = getGeneHighlightContext();
  const programDetail = programDetailCache[state.selectedProgramId] || null;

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
        <td colspan="4">No module matched the current module filter.</td>
      </tr>
    `;
    renderModuleDetail(null);
    return;
  }

  elements.moduleTableBody.innerHTML = filtered
    .slice(0, 120)
    .map((module) => {
      const dataset = datasetById.get(module.dataset_key) || {};
      const contextLine = module.disease || dataset.disease || "Unknown disease";
      const moduleGenes = programDetail?.modules?.[module.module_id]?.genes || [];
      const containsHighlightedGene = geneHighlight.symbol
        ? moduleGenes.some((gene) => isHighlightedGene(gene.symbol))
        : false;
      return `
        <tr class="module-row ${module.module_id === state.selectedModuleId ? "is-active" : ""}${containsHighlightedGene ? " is-highlighted" : ""}" data-module-id="${escapeHtml(module.module_id)}">
          <td>
            <div class="module-main-cell">
              <span class="module-id">${escapeHtml(module.module_id)}</span>
              <span class="module-cell-note">${escapeHtml(module.dataset_key)}</span>
            </div>
          </td>
          <td>
            <div class="module-context-cell">
              <strong>${escapeHtml(module.tissue || dataset.tissue || "Unknown tissue")}</strong>
              <span>${escapeHtml(contextLine)}</span>
            </div>
          </td>
          <td><span class="module-size-pill">${escapeHtml(module.module_size)} genes</span></td>
          <td>
            <div class="module-gene-tags">
              ${(module.top_genes || []).slice(0, 4).map((gene) => `<span class="module-gene-tag${isHighlightedGene(gene) ? " is-highlighted" : ""}">${escapeHtml(gene)}</span>`).join("")}
            </div>
          </td>
        </tr>
      `;
    })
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
    elements.moduleDetail.innerHTML =
      "<p>Click a module row to inspect dataset-level metadata, tissue context, and the full gene list in that module.</p>";
    return;
  }

  const dataset = datasetById.get(module.dataset_key) || {};
  const moduleTissue = module.tissue || dataset.tissue || "Unknown tissue";
  const moduleDisease = module.disease || dataset.disease || "Unknown disease";
  const geneHighlight = getGeneHighlightContext();
  const highlightedGene = geneHighlight.symbol;
  const programDetail = programDetailCache[module.program_id] || null;
  const moduleGenes = programDetail?.modules?.[module.module_id]?.genes || [];

  if (!programDetail && !programDetailLoaders.has(module.program_id)) {
    ensureProgramDetailLoaded(module.program_id).then(() => {
      if (state.selectedProgramId === module.program_id && state.selectedModuleId === module.module_id) {
        renderModuleDetail(module);
      }
    });
  }

  const moduleGeneSection = moduleGenes.length
    ? `
      <div class="detail-card module-detail-wide module-gene-panel">
        <p class="panel-kicker compact-kicker">All genes</p>
        <div class="module-gene-columns">
          <span>Rank</span>
          <span>Gene</span>
        </div>
        <div class="module-gene-scroll">
          ${moduleGenes.map((gene) => `
            <div class="module-gene-row${isHighlightedGene(gene.symbol) ? " is-highlighted" : ""}">
              <span class="module-gene-rank">${escapeHtml(String(gene.rank))}</span>
              <span class="module-gene-symbol">${escapeHtml(gene.symbol)}</span>
            </div>
          `).join("")}
        </div>
      </div>
    `
    : `
      <div class="detail-card module-detail-wide module-gene-panel">
        <p class="panel-kicker compact-kicker">All genes</p>
        <p class="detail-subtitle">${escapeHtml(programDetailLoaders.has(module.program_id)
          ? "Loading the complete module gene list..."
          : "The complete module gene list is not available yet.")}</p>
        <div class="tag-row">
          ${(module.top_genes || []).map((gene) => `<span class="tag${isHighlightedGene(gene) ? " is-highlighted" : ""}">${escapeHtml(gene)}</span>`).join("")}
        </div>
      </div>
    `;

  elements.moduleDetail.classList.remove("empty-state");
  elements.moduleDetail.innerHTML = `
    <div class="module-detail-head">
      <div>
        <h4>${escapeHtml(module.module_id)}</h4>
        <p class="detail-subtitle">Top-ranked genes and dataset-level context</p>
      </div>
      <div class="annotation-meta">
        <span class="tag">${escapeHtml(module.dataset_key)}</span>
        <span class="tag">${escapeHtml(moduleTissue)}</span>
        <span class="tag">${escapeHtml(moduleDisease)}</span>
        <span class="tag">${escapeHtml(module.module_size)} genes</span>
      </div>
    </div>
    <div class="module-detail-grid">
      <div class="detail-card">
        <p class="panel-kicker compact-kicker">Dataset</p>
        <p><strong>${escapeHtml(module.dataset_key)}</strong></p>
        <p>${escapeHtml(dataset.dataset_title || "Dataset title unavailable")}</p>
      </div>
      <div class="detail-card">
        <p class="panel-kicker compact-kicker">Source context</p>
        <p>Tissue: ${escapeHtml(moduleTissue)}</p>
        <p>Disease: ${escapeHtml(moduleDisease)}</p>
      </div>
      ${moduleGeneSection}
    </div>
  `;
  if (highlightedGene) {
    scrollHighlightedRowIntoView(elements.moduleDetail);
  }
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
  initResponsiveObservers();
  renderAll();
}


init();
