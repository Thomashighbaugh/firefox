// ==UserScript==
// @name            Sidebar Main Overflow
// @description     Keep the vertical-tab launcher collapsed and show only the tools overflow chevron/menu.
// @author          Vaporfox Boson Theme
// @include         main
// @run-at          startup
// ==/UserScript==

(function () {
  "use strict";

  const CSS = `
    #sidebar-tools-and-extensions-splitter {
      display: none !important;
      background-image: none !important;
      border: none !important;
      box-shadow: none !important;
    }

    .tools-and-extensions:not(.overflow-button) {
      display: none !important;
    }

    .tools-and-extensions.overflow-button {
      display: block !important;
      background: none !important;
    }

    .buttons-wrapper {
      background: transparent !important;
    }

    .more-tools-button {
      -moz-appearance: none !important;
      background: transparent !important;
    }

    .more-tools-button:hover {
      --glass-control: var(--glass-state) !important;
      --glass-edge: var(--glass-state-edge) !important;
      --glass-control-rim: var(--glass-state-rim) !important;
    }
  `;

  let collapseObserver = null;
  let collapsing = false;
  let attempts = 0;

  function injectStyle(host) {
    if (!host?.shadowRoot) return false;
    if (host.shadowRoot.querySelector("style[data-uc-sidebar-main-overflow]")) {
      return true;
    }
    const style = document.createElement("style");
    style.dataset.ucSidebarMainOverflow = "";
    style.textContent = CSS;
    host.shadowRoot.appendChild(style);
    return true;
  }

  function forceCollapsed() {
    const controller = window.SidebarController;
    if (!controller?.sidebarVerticalTabsEnabled || !controller._state) return;
    if (!controller._state.launcherExpanded) return;
    collapsing = true;
    controller._state.launcherExpanded = false;
    queueMicrotask(() => {
      collapsing = false;
    });
  }

  function watchExpansion(host) {
    if (collapseObserver) return;
    collapseObserver = new MutationObserver(() => {
      if (!collapsing && host.hasAttribute("expanded")) forceCollapsed();
    });
    collapseObserver.observe(host, {
      attributes: true,
      attributeFilter: ["expanded"],
    });
  }

  function syncOverflowMenu(host) {
    if (!host || typeof host.createCopyButton !== "function") return;
    host.shouldShowOverflowButton = true;
    host.requestUpdate();

    const list = document.getElementById("tools-overflow-list");
    if (!list) return;

    const views = [];
    for (const action of host.getLauncherActions()) {
      if (!action?.view || !host.getEntrypointValues(action)) continue;
      views.push(action.view);
      if (!list.querySelector(`[view="${action.view}"]`)) {
        const copy = host.createCopyButton(action.view);
        if (copy) list.appendChild(copy);
      }
    }

    for (const child of [...list.children]) {
      if (!views.includes(child.getAttribute("view"))) child.remove();
    }
  }

  async function init() {
    const controller = window.SidebarController;
    const host = document.querySelector("sidebar-main");
    if (!controller?.sidebarVerticalTabsEnabled || !controller._state || !host) {
      if (attempts++ < 40) setTimeout(init, 500);
      return;
    }

    try {
      await controller.promiseInitialized;
    } catch (e) {
      console.error("sidebar overflow initialization failed", e);
    }

    if (!host.shadowRoot) {
      if (attempts++ < 40) setTimeout(init, 500);
      return;
    }

    injectStyle(host);
    watchExpansion(host);
    forceCollapsed();
    syncOverflowMenu(host);

    // Session restore can re-expand the launcher after the controller resolves.
    setTimeout(forceCollapsed, 1500);
    setTimeout(forceCollapsed, 4000);

    const resync = async () => {
      try {
        await host.updateComplete;
      } catch (e) {}
      forceCollapsed();
      syncOverflowMenu(host);
    };
    window.addEventListener("SidebarItemAdded", resync);
    window.addEventListener("SidebarItemChanged", resync);
    window.addEventListener("SidebarItemRemoved", resync);

    window.addEventListener(
      "unload",
      () => {
        collapseObserver?.disconnect();
        window.removeEventListener("SidebarItemAdded", resync);
        window.removeEventListener("SidebarItemChanged", resync);
        window.removeEventListener("SidebarItemRemoved", resync);
      },
      { once: true },
    );
  }

  init();
})();
