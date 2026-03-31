const payload = window.GPD_ANNOTATION_EVAL;

if (!payload) {
  throw new Error("GPD_ANNOTATION_EVAL is missing. Run export_annotation_eval_page.py first.");
}

const programById = new Map(payload.programs.map((program) => [program.program_id, program]));

const state = {
  query: "",
  selectedProgramId: pickDefaultProgramId(),
  selectedRecordId: "",
};

const elements = {
  statGrid: document.getElementById("stat-grid"),
  programSearch: document.getElementById("program-search"),
  programSummary: document.getElementById("program-summary"),
  programList: document.getElementById("program-list"),
  programHead: document.getElementById("program-head"),
  recordSwitcher: document.getElementById("record-switcher"),
  annotationDetail: document.getElementById("annotation-detail"),
};


function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}


function normalizeText(value) {
  return String(value ?? "")
    .toLowerCase()
    .replace(/[^a-z0-9+/-]+/g, " ")
    .trim()
    .replace(/\s+/g, " ");
}


function pickDefaultProgramId() {
  const urlProgramId = new URLSearchParams(window.location.search).get("program");
  if (urlProgramId && programById.has(urlProgramId)) {
    return urlProgramId;
  }
  return payload.default_program_id || payload.programs[0]?.program_id || "";
}


function getRecordsForProgram(programId) {
  return payload.records_by_program?.[programId] || [];
}


function getVisiblePrograms() {
  const query = normalizeText(state.query);
  const filtered = payload.programs.filter((program) => {
    if (!query) return true;
    const haystack = normalizeText([
      program.program_id,
      program.annotation,
      program.category,
      program.cell_type_group,
      program.note,
      ...(program.top_genes || []),
      ...(program.top_tissues || []),
    ].join(" "));
    return haystack.includes(query);
  });

  return filtered.sort((left, right) => {
    if (right.annotation_versions !== left.annotation_versions) {
      return right.annotation_versions - left.annotation_versions;
    }
    return left.program_id.localeCompare(right.program_id);
  });
}


function syncUrl() {
  const url = new URL(window.location.href);
  if (state.selectedProgramId) {
    url.searchParams.set("program", state.selectedProgramId);
  } else {
    url.searchParams.delete("program");
  }
  if (state.selectedRecordId) {
    url.searchParams.set("record", state.selectedRecordId);
  } else {
    url.searchParams.delete("record");
  }
  window.history.replaceState({}, "", url);
}


function renderStats() {
  const cards = [
    ["Programs", payload.stats.programs],
    ["Annotated", payload.stats.annotated_programs],
    ["Records", payload.stats.annotation_records],
  ];
  elements.statGrid.innerHTML = cards
    .map(
      ([label, value]) => `
        <article class="stat-card">
          <div class="stat-label">${escapeHtml(label)}</div>
          <div class="stat-value">${escapeHtml(value)}</div>
        </article>
      `,
    )
    .join("");
}


function renderProgramList() {
  const visiblePrograms = getVisiblePrograms();
  elements.programSummary.textContent = `${visiblePrograms.length} visible · ${payload.stats.annotated_programs} with evaluation records`;
  elements.programList.innerHTML = visiblePrograms
    .map((program) => {
      const activeClass = program.program_id === state.selectedProgramId ? " is-active" : "";
      const latest = program.latest_annotation || {};
      return `
        <article class="program-card${activeClass}" data-program-id="${escapeHtml(program.program_id)}">
          <div class="card-row">
            <div class="program-id">${escapeHtml(program.program_id)}</div>
            <span class="version-pill">${escapeHtml(program.annotation_versions || 0)} versions</span>
          </div>
          <div class="card-title">${escapeHtml(program.annotation || "Unlabeled program")}</div>
          <div class="card-note">${escapeHtml(program.cell_type_group || program.category || "Program summary unavailable")}</div>
          <div class="chip-row">
            ${(program.top_genes || []).slice(0, 4).map((gene) => `<span class="program-chip">${escapeHtml(gene)}</span>`).join("")}
          </div>
          ${
            latest.verdict_title
              ? `<div class="card-note">${escapeHtml(latest.provider_label || latest.provider)} · ${escapeHtml(latest.verdict_title)}</div>`
              : ""
          }
        </article>
      `;
    })
    .join("");

  Array.from(elements.programList.querySelectorAll("[data-program-id]")).forEach((card) => {
    card.addEventListener("click", () => {
      state.selectedProgramId = card.dataset.programId;
      const records = getRecordsForProgram(state.selectedProgramId);
      state.selectedRecordId = records[0]?.record_id || "";
      syncUrl();
      renderProgramList();
      renderDetail();
    });
  });
}


function renderProgramHead(program) {
  if (!program) {
    elements.programHead.innerHTML = "";
    return;
  }
  const latest = program.latest_annotation || {};
  elements.programHead.innerHTML = `
    <article class="surface-card">
      <div class="program-topline">
        <div>
          <p class="compact-kicker">Selected program</p>
          <div class="detail-program-id">${escapeHtml(program.program_id)}</div>
        </div>
        <span class="version-pill">${escapeHtml(program.annotation_versions || 0)} versions</span>
      </div>
      <div class="detail-title">${escapeHtml(program.annotation || "Unlabeled program")}</div>
      <div class="detail-note">${escapeHtml(program.note || "This page compares independent model annotations for the selected program.")}</div>
      <div class="facts-row">
        <span class="fact-chip">Cell group · ${escapeHtml(program.cell_type_group || "NA")}</span>
        <span class="fact-chip">Category · ${escapeHtml(program.category || "NA")}</span>
        <span class="fact-chip">Modules · ${escapeHtml(program.module_count || 0)}</span>
        <span class="fact-chip">Program size · ${escapeHtml(program.program_size || 0)}</span>
      </div>
      <div class="chip-row">
        ${(program.top_genes || []).map((gene) => `<span class="program-chip">${escapeHtml(gene)}</span>`).join("")}
      </div>
      ${
        latest.verdict_title
          ? `<div class="card-note">Latest stored verdict: ${escapeHtml(latest.provider_label || latest.provider)} · ${escapeHtml(latest.verdict_title)}</div>`
          : ""
      }
    </article>
  `;
}


function renderRecordSwitcher(program, records) {
  if (!program || !records.length) {
    elements.recordSwitcher.classList.add("is-hidden");
    elements.recordSwitcher.innerHTML = "";
    return;
  }
  elements.recordSwitcher.classList.remove("is-hidden");
  const hasSelection = records.some((record) => record.record_id === state.selectedRecordId);
  if (!hasSelection) {
    state.selectedRecordId = records[0].record_id;
  }

  elements.recordSwitcher.innerHTML = `
    <article class="surface-card">
      <label class="record-select-block" for="record-select">
        <span>Model annotation</span>
        <select id="record-select">
          ${records
            .map(
              (record) => `
                <option value="${escapeHtml(record.record_id)}" ${record.record_id === state.selectedRecordId ? "selected" : ""}>
                  ${escapeHtml(`${record.provider_label || record.provider} · ${record.model} · ${record.generated_at}`)}
                </option>
              `,
            )
            .join("")}
        </select>
      </label>
    </article>
  `;

  document.getElementById("record-select")?.addEventListener("change", (event) => {
    state.selectedRecordId = event.target.value;
    syncUrl();
    renderDetailBody(program, records);
  });
}


function buildListCard(title, items) {
  if (!items || !items.length) return "";
  return `
    <article class="list-card">
      <div class="section-head"><h3>${escapeHtml(title)}</h3></div>
      <ul class="plain-list">
        ${items.map((item) => `<li>${escapeHtml(item)}</li>`).join("")}
      </ul>
    </article>
  `;
}


function renderDetailBody(program, records) {
  if (!program) {
    elements.annotationDetail.innerHTML = `
      <div class="empty-state">No program is selected.</div>
    `;
    return;
  }

  if (!records.length) {
    elements.annotationDetail.innerHTML = `
      <div class="empty-state">No evaluation records are stored for ${escapeHtml(program.program_id)} yet.</div>
    `;
    return;
  }

  const record = records.find((item) => item.record_id === state.selectedRecordId) || records[0];
  const structured = record.structured || {};
  const summary = structured.summary || {};
  const possibleInterpretations = structured.possible_interpretations || [];
  const evidenceGroups = structured.evidence_groups || [];
  const validationNotes = structured.validation_notes || {};

  elements.annotationDetail.innerHTML = `
    <article class="record-meta">
      <div class="meta-row">
        <span class="meta-pill">${escapeHtml(record.provider_label || record.provider)}</span>
        <span class="meta-pill">${escapeHtml(record.model)}</span>
        <span class="meta-pill">${escapeHtml(record.generated_at || "unknown time")}</span>
        <span class="meta-pill">${escapeHtml(record.confidence_level || "NA")}</span>
        <span class="meta-pill">${escapeHtml(record.program_mode || "mixed")}</span>
      </div>
    </article>

    <article class="verdict-card">
      <div class="verdict-title">${escapeHtml(summary.verdict_title || "Program interpretation")}</div>
      <div class="verdict-text">${escapeHtml(summary.verdict || "No verdict text was stored for this record.")}</div>
      <div class="verdict-subtext">${escapeHtml(summary.dominant_implication || "")}</div>
    </article>

    <section class="interpretation-grid">
      <div class="section-head"><h3>Possible interpretations</h3></div>
      ${possibleInterpretations
        .map(
          (item) => `
            <article class="interpretation-card">
              <div class="card-row">
                <div class="interpretation-rank">Rank ${escapeHtml(item.rank || "")}</div>
                <span class="mini-pill">${escapeHtml(item.confidence || "NA")}</span>
              </div>
              <div class="interpretation-title">${escapeHtml(item.title || "Interpretation")}</div>
              <div class="chip-row">
                <span class="program-chip">${escapeHtml(item.program_mode || "mixed")}</span>
                ${(item.supporting_genes || []).slice(0, 5).map((gene) => `<span class="program-chip">${escapeHtml(gene.symbol)}</span>`).join("")}
              </div>
              <div class="interpretation-summary">${escapeHtml(item.summary || "")}</div>
              ${buildListCard("Supporting evidence", item.supporting_evidence || [])}
              ${buildListCard("Counter evidence", item.counter_evidence || [])}
            </article>
          `,
        )
        .join("")}
    </section>

    <section class="group-grid">
      <div class="section-head"><h3>Evidence groups</h3></div>
      ${evidenceGroups
        .map(
          (group) => `
            <article class="group-card">
              <div class="card-row">
                <div class="interpretation-title">${escapeHtml(group.label || "Evidence group")}</div>
                <span class="mini-pill">${escapeHtml((group.genes || []).length)} genes</span>
              </div>
              ${group.summary ? `<div class="group-summary">${escapeHtml(group.summary)}</div>` : ""}
              <div class="chip-row">
                ${(group.genes || []).map((gene) => `<span class="program-chip">${escapeHtml(gene.symbol)}</span>`).join("")}
              </div>
            </article>
          `,
        )
        .join("")}
    </section>

    <section class="validation-grid">
      <div class="section-head"><h3>Validation notes</h3></div>
      ${buildListCard("Supported points", validationNotes.supported_points || [])}
      ${buildListCard("Overreach risks", validationNotes.overreach_risks || [])}
      ${buildListCard("Ambiguity notes", validationNotes.ambiguity_notes || [])}
    </section>

    <details class="markdown-details">
      <summary>Stored markdown</summary>
      <div class="markdown-body"><pre>${escapeHtml(record.markdown || "")}</pre></div>
    </details>
  `;
}


function renderDetail() {
  const program = programById.get(state.selectedProgramId) || payload.programs[0] || null;
  const records = program ? getRecordsForProgram(program.program_id) : [];
  renderProgramHead(program);
  renderRecordSwitcher(program, records);
  renderDetailBody(program, records);
}


function bindEvents() {
  elements.programSearch.addEventListener("input", (event) => {
    state.query = event.target.value;
    renderProgramList();
  });
}


function initializeSelectionFromUrl() {
  const urlRecordId = new URLSearchParams(window.location.search).get("record");
  if (urlRecordId) {
    state.selectedRecordId = urlRecordId;
  }
}


function renderAll() {
  renderStats();
  renderProgramList();
  renderDetail();
}


initializeSelectionFromUrl();
bindEvents();
renderAll();
