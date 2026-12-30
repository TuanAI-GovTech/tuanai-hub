/* =====================================================================
   Tuấn AI — Siêu Thị Công Cụ & Tri Thức AI
   Pure Vanilla JavaScript (ES6+, không cần Node.js hay framework)
   ===================================================================== */

(() => {
  "use strict";

  const FONT_SCALES = {
    small: 0.92,
    normal: 1,
    large: 1.15
  };

  const STORAGE_FONT_KEY = "tuanai_hub_font_scale";

  const state = {
    catalog: null,
    tools: [],
    query: "",
    nhom: "all",
    che_do: "all",
    tang: "all",
    activeTool: null,
    toastTimer: null,
    dialogFeedbackTimer: null
  };

  const dom = {
    fontBtns: Array.from(document.querySelectorAll(".font-btn")),
    searchInput: document.getElementById("searchInput"),
    filterNhom: document.getElementById("filterNhom"),
    filterCheDo: document.getElementById("filterCheDo"),
    filterTang: document.getElementById("filterTang"),
    clearFiltersBtn: document.getElementById("clearFiltersBtn"),
    emptyResetBtn: document.getElementById("emptyResetBtn"),
    resultCount: document.getElementById("resultCount"),
    activeFilterSummary: document.getElementById("activeFilterSummary"),
    toolGrid: document.getElementById("toolGrid"),
    emptyState: document.getElementById("emptyState"),
    metricToolCount: document.getElementById("metricToolCount"),
    portraitImg: document.getElementById("portraitImg"),
    heroZaloLink: document.getElementById("heroZaloLink"),
    heroFbLink: document.getElementById("heroFbLink"),
    communityZaloLink: document.getElementById("communityZaloLink"),
    communityFbLink: document.getElementById("communityFbLink"),
    promptDialog: document.getElementById("promptDialog"),
    dialogCode: document.getElementById("dialogCode"),
    dialogTitle: document.getElementById("dialogTitle"),
    dialogMeta: document.getElementById("dialogMeta"),
    dialogSummary: document.getElementById("dialogSummary"),
    dialogSteps: document.getElementById("dialogSteps"),
    dialogPromptText: document.getElementById("dialogPromptText"),
    dialogCopyBtn: document.getElementById("dialogCopyBtn"),
    dialogCopyFeedback: document.getElementById("dialogCopyFeedback"),
    copyToast: document.getElementById("copyToast"),
    copyToastText: document.getElementById("copyToastText"),
    toastCloseBtn: document.getElementById("toastCloseBtn")
  };

  /* Chuẩn hóa tiếng Việt để tìm kiếm có dấu lẫn không dấu đều khớp */
  function normalizeText(value) {
    return String(value || "")
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .replace(/đ/g, "d")
      .replace(/Đ/g, "D")
      .toLowerCase()
      .trim();
  }

  /* Điều chỉnh cỡ chữ A- / Chuẩn / A+ */
  function applyFontScale(scaleKey, persist = true) {
    const key = Object.prototype.hasOwnProperty.call(FONT_SCALES, scaleKey) ? scaleKey : "normal";
    document.documentElement.style.setProperty("--font-scale", String(FONT_SCALES[key]));

    dom.fontBtns.forEach((btn) => {
      const active = btn.dataset.scale === key;
      btn.classList.toggle("is-active", active);
      btn.setAttribute("aria-pressed", String(active));
    });

    if (persist) {
      try {
        localStorage.setItem(STORAGE_FONT_KEY, key);
      } catch (_err) {
        // Bỏ qua nếu trình duyệt chặn storage ở chế độ riêng tư
      }
    }
  }

  function initFontControls() {
    let saved = "normal";
    try {
      saved = localStorage.getItem(STORAGE_FONT_KEY) || "normal";
    } catch (_err) {
      saved = "normal";
    }
    applyFontScale(saved, false);

    dom.fontBtns.forEach((btn) => {
      btn.addEventListener("click", () => {
        applyFontScale(btn.dataset.scale, true);
      });
    });
  }

  /* Copy 1 chạm an toàn (Clipboard API có timeout + fallback gắn đúng tầng hiện tại để hoạt động cả trong <dialog>) */
  function fallbackExecCopy(text, container) {
    const targetParent = container || document.body;
    const prevFocused = document.activeElement;
    const helper = document.createElement("textarea");
    helper.value = text;
    helper.setAttribute("readonly", "");
    helper.style.position = "fixed";
    helper.style.top = "0";
    helper.style.left = "0";
    helper.style.width = "1px";
    helper.style.height = "1px";
    helper.style.opacity = "0";
    targetParent.appendChild(helper);

    let ok = false;
    try {
      helper.focus({ preventScroll: true });
      helper.select();
      helper.setSelectionRange(0, helper.value.length);
      ok = document.execCommand("copy");
    } catch (_err) {
      ok = false;
    }

    targetParent.removeChild(helper);
    if (prevFocused && typeof prevFocused.focus === "function") {
      try {
        prevFocused.focus({ preventScroll: true });
      } catch (_err) {
        // Bỏ qua nếu không thể trả focus
      }
    }
    return ok;
  }

  async function copyTextToClipboard(text) {
    const activeContainer =
      dom.promptDialog && dom.promptDialog.open ? dom.promptDialog : document.body;

    if (navigator.clipboard && window.isSecureContext) {
      try {
        const writePromise = navigator.clipboard.writeText(text).then(() => true);
        const timeoutPromise = new Promise((resolve) => setTimeout(() => resolve(false), 300));
        const ok = await Promise.race([writePromise, timeoutPromise]);
        if (ok) return true;
      } catch (_err) {
        // Tiếp tục chạy fallback bên dưới
      }
    }

    return fallbackExecCopy(text, activeContainer);
  }

  /* Thông báo nổi khi copy từ ngoài thẻ (không hiển thị khi modal đang mở) */
  function showPageToast(message) {
    if (dom.promptDialog && dom.promptDialog.open) return;

    dom.copyToastText.textContent = message;
    dom.copyToast.hidden = false;

    if (state.toastTimer) {
      clearTimeout(state.toastTimer);
    }
    state.toastTimer = setTimeout(() => {
      dom.copyToast.hidden = true;
    }, 2800);
  }

  function hidePageToast() {
    if (state.toastTimer) {
      clearTimeout(state.toastTimer);
      state.toastTimer = null;
    }
    dom.copyToast.hidden = true;
  }

  /* Khởi tạo light-dismiss fallback cho trình duyệt chưa hỗ trợ dialog[closedby="any"] */
  function initDialogLightDismissFallback() {
    const dialog = dom.promptDialog;
    if (!dialog) return;

    if (!("closedBy" in HTMLDialogElement.prototype)) {
      const isOutside = (e) => {
        const rect = dialog.getBoundingClientRect();
        return (
          e.clientX < rect.left ||
          e.clientX > rect.right ||
          e.clientY < rect.top ||
          e.clientY > rect.bottom
        );
      };

      let pressedOutside = false;
      dialog.addEventListener("pointerdown", (e) => {
        pressedOutside = isOutside(e);
      });
      dialog.addEventListener("pointerup", (e) => {
        if (pressedOutside && isOutside(e)) {
          dialog.close();
        }
        pressedOutside = false;
      });
    }

    dialog.addEventListener("close", () => {
      dialog.returnValue = "";
      dom.dialogCopyFeedback.textContent = "";
      dom.dialogCopyBtn.textContent = "Copy 1 chạm";
      dom.dialogCopyBtn.classList.remove("btn-copied");
    });
  }

  /* Mở hộp xem trước câu lệnh */
  function openPromptDialog(tool) {
    state.activeTool = tool;
    hidePageToast();

    dom.dialogCode.textContent = `${tool.code} · ${tool.tang}`;
    dom.dialogTitle.textContent = tool.name;
    dom.dialogSummary.textContent = tool.summary;

    dom.dialogMeta.innerHTML = "";
    [tool.nhom, tool.che_do, tool.time_save, `Phù hợp: ${tool.audience}`].forEach((label) => {
      const span = document.createElement("span");
      span.className = "tool-chip";
      span.textContent = label;
      dom.dialogMeta.appendChild(span);
    });

    dom.dialogSteps.innerHTML = "";
    (tool.steps || []).forEach((stepText) => {
      const li = document.createElement("li");
      li.textContent = stepText;
      dom.dialogSteps.appendChild(li);
    });

    dom.dialogPromptText.textContent = tool.prompt || "";
    dom.dialogCopyFeedback.textContent = "";
    dom.dialogCopyBtn.textContent = "Copy 1 chạm";
    dom.dialogCopyBtn.classList.remove("btn-copied");

    if (typeof dom.promptDialog.showModal === "function") {
      dom.promptDialog.showModal();
    } else {
      dom.promptDialog.setAttribute("open", "");
    }
  }

  /* Nạp dữ liệu từ catalog.json (có fallback dự phòng khi mở file://) */
  async function loadCatalog() {
    try {
      const res = await fetch("./catalog.json", { cache: "no-store" });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      return await res.json();
    } catch (_err) {
      if (window.TUANAI_CATALOG_FALLBACK) {
        return window.TUANAI_CATALOG_FALLBACK;
      }
      throw _err;
    }
  }

  /* Tạo danh sách nút lọc cho Nhóm / Chế độ / Tầng */
  function renderFilterGroup(container, filterKey, values) {
    container.innerHTML = "";
    const allOptions = [{ value: "all", label: "Tất cả" }].concat(
      values.map((v) => ({ value: v, label: v }))
    );

    allOptions.forEach((opt) => {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "filter-pill";
      btn.dataset.filterKey = filterKey;
      btn.dataset.filterValue = opt.value;
      btn.textContent = opt.label;
      const isActive = state[filterKey] === opt.value;
      btn.classList.toggle("is-active", isActive);
      btn.setAttribute("aria-pressed", String(isActive));

      btn.addEventListener("click", () => {
        state[filterKey] = opt.value;
        syncFilterButtons();
        renderTools();
      });

      container.appendChild(btn);
    });
  }

  function syncFilterButtons() {
    const groups = [
      { container: dom.filterNhom, key: "nhom" },
      { container: dom.filterCheDo, key: "che_do" },
      { container: dom.filterTang, key: "tang" }
    ];

    groups.forEach(({ container, key }) => {
      container.querySelectorAll(".filter-pill").forEach((btn) => {
        const active = btn.dataset.filterValue === state[key];
        btn.classList.toggle("is-active", active);
        btn.setAttribute("aria-pressed", String(active));
      });
    });

    const hasActiveFilter =
      state.query.trim() !== "" ||
      state.nhom !== "all" ||
      state.che_do !== "all" ||
      state.tang !== "all";

    dom.clearFiltersBtn.classList.toggle("has-filters", hasActiveFilter);
  }

  function resetAllFilters() {
    state.query = "";
    state.nhom = "all";
    state.che_do = "all";
    state.tang = "all";
    dom.searchInput.value = "";
    syncFilterButtons();
    renderTools();
    dom.searchInput.focus();
  }

  /* Lọc danh sách công cụ theo tìm kiếm + 3 bộ lọc */
  function getFilteredTools() {
    const needle = normalizeText(state.query);
    return state.tools.filter((tool) => {
      if (state.nhom !== "all" && tool.nhom !== state.nhom) return false;
      if (state.che_do !== "all" && tool.che_do !== state.che_do) return false;
      if (state.tang !== "all" && tool.tang !== state.tang) return false;

      if (!needle) return true;

      const haystack = normalizeText(
        [
          tool.code,
          tool.name,
          tool.summary,
          tool.audience,
          tool.nhom,
          tool.che_do,
          tool.tang,
          tool.time_save,
          (tool.tags || []).join(" "),
          tool.prompt
        ].join(" ")
      );

      return haystack.includes(needle);
    });
  }

  function buildToolCard(tool) {
    const card = document.createElement("article");
    card.className = "tool-card";
    card.dataset.toolId = tool.id;

    const topRow = document.createElement("div");
    topRow.className = "tool-card-top";

    const codeSpan = document.createElement("span");
    codeSpan.className = "tool-code";
    codeSpan.textContent = tool.code;

    const tierSpan = document.createElement("span");
    tierSpan.className = "tool-tier";
    tierSpan.textContent = tool.tang;

    topRow.append(codeSpan, tierSpan);

    const title = document.createElement("h3");
    title.className = "tool-title";
    title.textContent = tool.name;

    const summary = document.createElement("p");
    summary.className = "tool-summary";
    summary.textContent = tool.summary;

    const metaList = document.createElement("div");
    metaList.className = "tool-meta-list";

    const groupChip = document.createElement("span");
    groupChip.className = "tool-chip";
    groupChip.textContent = `Nhóm: ${tool.nhom}`;

    const modeChip = document.createElement("span");
    modeChip.className = "tool-chip";
    modeChip.textContent = `Chế độ: ${tool.che_do}`;

    metaList.append(groupChip, modeChip);

    const benefit = document.createElement("p");
    benefit.className = "tool-benefit";
    benefit.textContent = `Hiệu quả: ${tool.time_save}`;

    const actions = document.createElement("div");
    actions.className = "tool-actions";

    const previewBtn = document.createElement("button");
    previewBtn.type = "button";
    previewBtn.className = "btn btn-outline";
    previewBtn.textContent = "Xem câu lệnh";
    previewBtn.setAttribute("aria-label", `Xem câu lệnh của ${tool.name}`);
    previewBtn.addEventListener("click", () => openPromptDialog(tool));

    const copyBtn = document.createElement("button");
    copyBtn.type = "button";
    copyBtn.className = "btn btn-primary";
    copyBtn.textContent = "Copy 1 chạm";
    copyBtn.setAttribute("aria-label", `Copy 1 chạm câu lệnh của ${tool.name}`);
    copyBtn.addEventListener("click", async () => {
      const copied = await copyTextToClipboard(tool.prompt || "");
      if (copied) {
        copyBtn.textContent = "✓ Đã copy!";
        copyBtn.classList.add("btn-copied");
        showPageToast(`Đã copy! (${tool.name})`);
        setTimeout(() => {
          copyBtn.textContent = "Copy 1 chạm";
          copyBtn.classList.remove("btn-copied");
        }, 2200);
      } else {
        openPromptDialog(tool);
      }
    });

    actions.append(previewBtn, copyBtn);
    card.append(topRow, title, summary, metaList, benefit, actions);
    return card;
  }

  function renderTools() {
    const filtered = getFilteredTools();
    const total = state.tools.length;

    dom.resultCount.textContent = `Đang hiển thị ${filtered.length} / ${total} công cụ`;

    const activeParts = [];
    if (state.query.trim()) activeParts.push(`Từ khóa: "${state.query.trim()}"`);
    if (state.nhom !== "all") activeParts.push(`Nhóm: ${state.nhom}`);
    if (state.che_do !== "all") activeParts.push(`Chế độ: ${state.che_do}`);
    if (state.tang !== "all") activeParts.push(`Tầng: ${state.tang}`);
    dom.activeFilterSummary.textContent =
      activeParts.length > 0 ? activeParts.join(" · ") : "Đang xem toàn bộ kho công cụ";

    dom.toolGrid.innerHTML = "";

    if (filtered.length === 0) {
      dom.emptyState.hidden = false;
      return;
    }

    dom.emptyState.hidden = true;
    const fragment = document.createDocumentFragment();
    filtered.forEach((tool) => fragment.appendChild(buildToolCard(tool)));
    dom.toolGrid.appendChild(fragment);
  }

  function applyBrandData(catalog) {
    const brand = catalog.brand || {};
    const community = brand.community || {};

    if (community.zalo_url) {
      dom.heroZaloLink.href = community.zalo_url;
      dom.communityZaloLink.href = community.zalo_url;
    }
    if (community.facebook_url) {
      dom.heroFbLink.href = community.facebook_url;
      dom.communityFbLink.href = community.facebook_url;
    }
    if (dom.metricToolCount) {
      dom.metricToolCount.textContent = `${state.tools.length} bộ thực chiến`;
    }

    // Nếu catalog.json chỉ định ảnh chân dung riêng (không phải placeholder) thì tự nạp và dự phòng an toàn
    if (brand.portrait_path && brand.portrait_path !== "assets/img/portrait-placeholder.svg") {
      dom.portraitImg.onerror = () => {
        dom.portraitImg.onerror = null;
        dom.portraitImg.src = "assets/img/portrait-placeholder.svg";
      };
      dom.portraitImg.src = brand.portrait_path;
    }
  }

  function bindEvents() {
    dom.searchInput.addEventListener("input", (e) => {
      state.query = e.target.value;
      syncFilterButtons();
      renderTools();
    });

    dom.clearFiltersBtn.addEventListener("click", resetAllFilters);
    dom.emptyResetBtn.addEventListener("click", resetAllFilters);
    dom.toastCloseBtn.addEventListener("click", hidePageToast);

    dom.dialogCopyBtn.addEventListener("click", async () => {
      if (!state.activeTool) return;
      const copied = await copyTextToClipboard(state.activeTool.prompt || "");
      if (copied) {
        dom.dialogCopyBtn.textContent = "✓ Đã copy!";
        dom.dialogCopyBtn.classList.add("btn-copied");
        dom.dialogCopyFeedback.textContent = "Đã copy!";
        if (state.dialogFeedbackTimer) clearTimeout(state.dialogFeedbackTimer);
        state.dialogFeedbackTimer = setTimeout(() => {
          dom.dialogCopyBtn.textContent = "Copy 1 chạm";
          dom.dialogCopyBtn.classList.remove("btn-copied");
          dom.dialogCopyFeedback.textContent = "";
        }, 2400);
      } else {
        dom.dialogCopyFeedback.textContent = "Vui lòng chọn văn bản và nhấn Ctrl+C.";
      }
    });
  }

  async function init() {
    initFontControls();
    initDialogLightDismissFallback();
    bindEvents();

    try {
      const catalog = await loadCatalog();
      state.catalog = catalog;
      state.tools = Array.isArray(catalog.tools)
        ? [...catalog.tools].sort((a, b) => (a.order || 0) - (b.order || 0))
        : [];

      applyBrandData(catalog);

      const filters = catalog.filters || {};
      const nhomList = Array.isArray(filters.nhom)
        ? filters.nhom
        : [...new Set(state.tools.map((t) => t.nhom))];
      const cheDoList = Array.isArray(filters.che_do)
        ? filters.che_do
        : [...new Set(state.tools.map((t) => t.che_do))];
      const tangList = Array.isArray(filters.tang)
        ? filters.tang
        : [...new Set(state.tools.map((t) => t.tang))];

      renderFilterGroup(dom.filterNhom, "nhom", nhomList);
      renderFilterGroup(dom.filterCheDo, "che_do", cheDoList);
      renderFilterGroup(dom.filterTang, "tang", tangList);

      syncFilterButtons();
      renderTools();
    } catch (err) {
      dom.resultCount.textContent = "Không thể tải danh mục công cụ. Vui lòng mở trang bằng Xem_Web_Cua_Toi.bat.";
      console.error("Lỗi tải catalog.json:", err);
    }
  }

  init();
})();
