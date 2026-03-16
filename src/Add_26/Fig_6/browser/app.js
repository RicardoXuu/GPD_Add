// Fig6 静态原型：不依赖框架，直接从 data.js 读取打包后的浏览器数据。

const data = window.FIG6_DATA;

if (!data) {
  throw new Error("FIG6_DATA is missing. Re-run F6_01_build_resource_browser.py.");
}

const programById = new Map(data.programs.map((program) => [program.program_id, program]));
const modulesByProgram = new Map();
const datasetById = new Map(data.datasets.map((dataset) => [dataset.dataset_key, dataset]));
const geneKeys = Object.keys(data.gene_index).sort();
const geneLookup = new Map(geneKeys.map((gene) => [gene.toUpperCase(), gene]));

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
  matchedGenes: [],
  visibleResults: [],
};

const elements = {
  statGrid: document.getElementById("stat-grid"),
  modeButtons: Array.from(document.querySelectorAll(".mode-button")),
  quickChips: Array.from(document.querySelectorAll(".quick-chip")),
  searchInput: document.getElementById("search-input"),
  filterCellType: document.getElementById("filter-cell-type"),
  filterCategory: document.getElementById("filter-category"),
  filterTissue: document.getElementById("filter-tissue"),
  querySummary: document.getElementById("query-summary"),
  matchedGenes: document.getElementById("matched-genes"),
  resultCount: document.getElementById("result-count"),
  resultList: document.getElementById("result-list"),
  detailTitle: document.getElementById("detail-title"),
  detailSubtitle: document.getElementById("detail-subtitle"),
  programDetail: document.getElementById("program-detail"),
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


function renderStats() {
  const cards = [
    ["Programs", data.stats.programs, "dictionary entries"],
    ["Modules", data.stats.modules, "linked module records"],
    ["Genes", data.stats.searchable_genes, "gene search keys"],
    ["Datasets", data.stats.datasets, "dataset sources"],
    ["Tissues", data.stats.tissues, "tissue contexts"],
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
    program: "Search by program ID, annotation, or category",
    gene: "Search by gene symbol, e.g. MS4A1 or CLDN5",
    cell_type: "Search by cell type, lineage, or annotation",
  };
  elements.searchInput.placeholder = placeholders[state.mode];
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
      state.mode = button.dataset.mode;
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
}


function programMatchesFilters(program) {
  const matchesCellType =
    state.filters.cellType === "All" || program.cell_type_group === state.filters.cellType;
  const matchesCategory =
    state.filters.category === "All" || program.category === state.filters.category;
  const matchesTissue =
    state.filters.tissue === "All" ||
    (program.top_tissues || []).some((item) => item.tissue === state.filters.tissue);

  return matchesCellType && matchesCategory && matchesTissue;
}


function sortPrograms(programs) {
  return [...programs].sort((a, b) => {
    if (b.module_count !== a.module_count) return b.module_count - a.module_count;
    if (b.network_count !== a.network_count) return b.network_count - a.network_count;
    return a.program_id.localeCompare(b.program_id);
  });
}


function findMatchedGenes(query) {
  if (!query) return [];

  const terms = query
    .toUpperCase()
    .split(/[,\s/]+/)
    .map((term) => term.trim())
    .filter(Boolean)
    .slice(0, 5);

  const matched = [];
  const seen = new Set();

  terms.forEach((term) => {
    const exact = geneLookup.get(term);
    if (exact && !seen.has(exact)) {
      seen.add(exact);
      matched.push(exact);
      return;
    }

    geneKeys
      .filter((gene) => gene.startsWith(term))
      .slice(0, 8)
      .forEach((gene) => {
        if (!seen.has(gene)) {
          seen.add(gene);
          matched.push(gene);
        }
      });

    if (matched.length < 8) {
      geneKeys
        .filter((gene) => gene.includes(term))
        .slice(0, 8)
        .forEach((gene) => {
          if (!seen.has(gene)) {
            seen.add(gene);
            matched.push(gene);
          }
        });
    }
  });

  return matched.slice(0, 12);
}


function collectResults() {
  const basePrograms = data.programs.filter(programMatchesFilters);

  if (!state.query) {
    state.matchedGenes = [];
    return sortPrograms(basePrograms);
  }

  if (state.mode === "program") {
    const query = state.query.toLowerCase();
    state.matchedGenes = [];
    return sortPrograms(
      basePrograms.filter((program) => {
        const haystack = [
          program.program_id,
          program.display_program_id,
          program.annotation,
          program.category,
          program.cell_type_group,
          ...(program.top_hubs || []),
          ...(program.top_genes || []),
        ]
          .join(" ")
          .toLowerCase();
        return haystack.includes(query);
      }),
    );
  }

  if (state.mode === "cell_type") {
    const query = state.query.toLowerCase();
    state.matchedGenes = [];
    return sortPrograms(
      basePrograms.filter((program) => {
        const haystack = [program.cell_type_group, program.annotation, program.category]
          .join(" ")
          .toLowerCase();
        return haystack.includes(query);
      }),
    );
  }

  state.matchedGenes = findMatchedGenes(state.query);
  const rankedProgramIds = [];
  const seenPrograms = new Set();

  state.matchedGenes.forEach((gene) => {
    (data.gene_index[gene] || []).forEach((programId) => {
      if (!seenPrograms.has(programId) && programById.has(programId)) {
        seenPrograms.add(programId);
        rankedProgramIds.push(programId);
      }
    });
  });

  return rankedProgramIds
    .map((programId) => programById.get(programId))
    .filter(Boolean)
    .filter(programMatchesFilters);
}


function ensureSelection() {
  const visibleIds = new Set(state.visibleResults.map((program) => program.program_id));
  if (!state.selectedProgramId || !visibleIds.has(state.selectedProgramId)) {
    state.selectedProgramId = state.visibleResults[0]?.program_id || null;
    state.selectedModuleId = null;
  }
}


function renderQuerySummary() {
  const modeLabels = {
    program: "Program mode scans IDs, annotations, categories, and top genes.",
    gene: "Gene mode expands exact or prefix gene matches into linked programs.",
    cell_type: "Cell type mode matches broad lineages and fine annotations.",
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
    <p>${escapeHtml(filters || "No filter applied.")}</p>
  `;

  elements.matchedGenes.innerHTML = state.matchedGenes.length
    ? state.matchedGenes.map((gene) => `<span class="gene-pill">${escapeHtml(gene)}</span>`).join("")
    : "";
}


function renderResults() {
  const resultLimit = 80;
  const results = state.visibleResults.slice(0, resultLimit);
  const hiddenCount = Math.max(state.visibleResults.length - resultLimit, 0);

  elements.resultCount.textContent = `${state.visibleResults.length} matched program${state.visibleResults.length === 1 ? "" : "s"}`;

  if (!results.length) {
    elements.resultList.innerHTML = `
      <div class="result-card">
        <p class="result-subtitle">No program matched the current query and filters.</p>
      </div>
    `;
    return;
  }

  const cards = results.map((program) => {
    const tissues = (program.top_tissues || []).slice(0, 4);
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
      <p class="result-subtitle">${hiddenCount} more programs are hidden in this draft view. Tighten the query or filters to narrow the result set.</p>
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
    return;
  }

  elements.detailTitle.textContent = `${program.display_program_id} ${program.annotation}`;
  elements.detailSubtitle.textContent = `${program.cell_type_group} / ${program.category}`;

  const tissues = (program.top_tissues || [])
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
      <p class="panel-kicker compact-kicker">Broad lineage</p>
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
      <p class="panel-kicker compact-kicker">Tissue footprint</p>
      <div class="tissue-row">${tissues || '<span class="tissue-pill">No tissue summary</span>'}</div>
    </div>
  `;
}


function renderModuleTable() {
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
        <p>${escapeHtml(programById.get(module.program_id)?.display_program_id || module.program_id)}</p>
        <p>${escapeHtml(programById.get(module.program_id)?.annotation || "")}</p>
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
  renderQuerySummary();
  renderResults();
  renderProgramDetail();
  renderModuleTable();
}


function init() {
  renderStats();
  initFilters();
  updateModeButtons();
  bindEvents();
  renderAll();
}


init();
