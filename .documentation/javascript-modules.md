# JavaScript Modules Documentation

Complete guide to the JavaScript module system in the Vaporfox Boson Firefox Theme.

## Architecture Overview

The JavaScript system extends Firefox's functionality through userChrome.js scripts and ES modules. The codebase uses the fx-autoconfig script loader for maximum compatibility and features.

```
JS/
├── second_sidebar/          # Advanced sidebar system (ES modules)
│   ├── controllers/        # Business logic controllers
│   ├── css/               # Dynamic CSS generation
│   ├── settings/          # Configuration modules
│   ├── utils/             # Utility functions
│   ├── wrappers/          # Firefox API wrappers
│   └── xul/               # XUL element builders
├── *.uc.js                # UserChrome.js scripts
└── second_sidebar.uc.mjs  # Main second sidebar entry point
```

## Core System Components

### Script Loader Integration

The system relies on fx-autoconfig for script loading and management:

```javascript
// Entry point pattern for .uc.js files
(function() {
  'use strict';
  
  // Wait for browser startup completion
  if (gBrowserInit.delayedStartupFinished) {
    init();
  } else {
    let delayedListener = (subject, topic) => {
      if (topic == "browser-delayed-startup-finished" && subject == window) {
        Services.obs.removeObserver(delayedListener, topic);
        init();
      }
    };
    Services.obs.addObserver(delayedListener, "browser-delayed-startup-finished");
  }
  
  function init() {
    // Module initialization logic
  }
})();
```

### ES Module Pattern

Modern ES modules use the `.mjs` extension and leverage the UC_API system:

```javascript
// second_sidebar.uc.mjs
// ==UserScript==
// @name            Second Sidebar for Firefox
// @description     Advanced sidebar system with web panels
// @author          aminought
// @homepageURL     https://github.com/aminought/firefox-second-sidebar
// ==/UserScript==

import { SidebarInjector } from "./second_sidebar/sidebar_injector.mjs";
import { SidebarDecorator } from "./second_sidebar/sidebar_decorator.mjs";
import { CustomizeModePatcher } from "./second_sidebar/customize_mode_patcher.mjs";

const run = () => {
  if (SidebarInjector.inject()) {
    SidebarDecorator.decorate();
    CustomizeModePatcher.patch();
  }
};

if (typeof UC_API !== "undefined") {
  UC_API.Runtime.startupFinished().then(run);
} else {
  delayedStartupPromise.then(run);
}
```

## Individual Module Documentation

### Second Sidebar System

The second sidebar provides an advanced web panel system similar to Vivaldi or Floorp.

#### Core Components

**Sidebar Injector (`second_sidebar/sidebar_injector.mjs`)**
- Injects sidebar XUL elements into the browser DOM
- Handles element positioning and initial setup
- Manages lifecycle events

```javascript
export class SidebarInjector {
  static inject() {
    try {
      // Check if already injected
      if (document.getElementById('second-sidebar-box')) {
        return true;
      }
      
      // Create sidebar container
      const sidebarBox = SidebarBoxBuilder.create();
      const mainWindow = document.getElementById('main-window');
      
      // Insert before the main browser area
      mainWindow.insertBefore(sidebarBox, document.getElementById('browser'));
      
      return true;
    } catch (error) {
      console.error('Failed to inject second sidebar:', error);
      return false;
    }
  }
}
```

**Sidebar Controllers (`second_sidebar/controllers/`)**

*Main Controller (`sidebar_main.mjs`)*
```javascript
export class SidebarMainController {
  constructor() {
    this.panels = new Map();
    this.settings = SidebarSettings.load();
    this.initializeEventListeners();
  }
  
  initializeEventListeners() {
    // Panel creation events
    document.addEventListener('create-web-panel', this.handleCreatePanel.bind(this));
    
    // Panel management events  
    document.addEventListener('delete-web-panel', this.handleDeletePanel.bind(this));
    document.addEventListener('edit-web-panel', this.handleEditPanel.bind(this));
  }
  
  handleCreatePanel(event) {
    const { url, title, container } = event.detail;
    const panel = new WebPanel({ url, title, container });
    this.panels.set(panel.id, panel);
    this.renderPanel(panel);
  }
}
```

*Collapse Controller (`collapse.mjs`)*
```javascript
export class CollapseController {
  constructor(sidebarElement) {
    this.sidebar = sidebarElement;
    this.isCollapsed = false;
    this.animationDuration = 200;
    
    this.setupCollapseButton();
  }
  
  setupCollapseButton() {
    const button = document.getElementById('sidebar-collapse-button');
    button.addEventListener('click', () => this.toggle());
  }
  
  toggle() {
    if (this.isCollapsed) {
      this.expand();
    } else {
      this.collapse();
    }
  }
  
  collapse() {
    this.sidebar.style.transition = `width ${this.animationDuration}ms ease`;
    this.sidebar.style.width = '40px';
    this.sidebar.classList.add('collapsed');
    this.isCollapsed = true;
  }
  
  expand() {
    this.sidebar.style.width = this.settings.expandedWidth;
    this.sidebar.classList.remove('collapsed');
    this.isCollapsed = false;
  }
}
```

#### Web Panel System

**Web Panel Core (`web_panel.mjs`)**
```javascript
export class WebPanel {
  constructor({ url, title, container, userAgent = null }) {
    this.id = this.generateId();
    this.url = url;
    this.title = title;
    this.container = container;
    this.userAgent = userAgent;
    this.browser = null;
    this.tab = null;
    
    this.createElements();
  }
  
  createElements() {
    // Create tab button
    this.tab = WebPanelTabBuilder.create({
      id: this.id,
      title: this.title,
      icon: this.getFaviconUrl()
    });
    
    // Create browser element
    this.browser = WebPanelBrowserBuilder.create({
      id: this.id,
      url: this.url,
      userAgent: this.userAgent,
      container: this.container
    });
  }
  
  load() {
    if (this.browser) {
      this.browser.loadURI(Services.io.newURI(this.url));
    }
  }
  
  unload() {
    if (this.browser) {
      this.browser.stop();
    }
  }
  
  setTitle(newTitle) {
    this.title = newTitle;
    if (this.tab) {
      this.tab.setAttribute('label', newTitle);
    }
  }
}
```

**Web Panel Browser (`web_panel_browser.mjs`)**
```javascript
export class WebPanelBrowserBuilder {
  static create({ id, url, userAgent, container }) {
    const browser = document.createXULElement('browser');
    
    // Configure browser attributes
    browser.setAttribute('id', `web-panel-browser-${id}`);
    browser.setAttribute('type', 'content');
    browser.setAttribute('remote', 'true');
    browser.setAttribute('maychangeremoteness', 'true');
    browser.setAttribute('autocompletepopup', 'PopupAutoComplete');
    browser.setAttribute('contextmenu', 'contentAreaContextMenu');
    
    // Set container if specified
    if (container) {
      browser.setAttribute('usercontextid', container);
    }
    
    // Set custom user agent if specified
    if (userAgent) {
      browser.setAttribute('useragent', userAgent);
    }
    
    // Add progress listener
    browser.addProgressListener({
      onLocationChange: (webProgress, request, location, flags) => {
        this.handleLocationChange(id, location.spec);
      },
      
      onStateChange: (webProgress, request, stateFlags, status) => {
        this.handleStateChange(id, stateFlags);
      }
    });
    
    return browser;
  }
  
  static handleLocationChange(panelId, url) {
    // Update panel URL
    const panel = WebPanelRegistry.get(panelId);
    if (panel) {
      panel.url = url;
    }
    
    // Update favicon
    this.updateFavicon(panelId, url);
  }
}
```

### UserChrome.js Scripts

Each script is a standalone file loaded by fx-autoconfig from the profile's `chrome/JS/`
directory. Every one uses the `// ==UserScript==` header (fx-autoconfig ignores
`==UserChromeJS==`), registers at most one `window.*` namespace, and tears its listeners and DOM
nodes down on `unload`. Prefs are read through `Services.prefs`; only the ones a script actually
reads are listed.

| Script | Pref | What it does |
| ------ | ---- | ------------ |
| `extendedStatusbar.uc.js` | `browser.addonbar.*` | Persistent bottom status bar (`#addonbar`) holding the built-in toolbar buttons; supports `-moz-element` live link-preview thumbnails. |
| `restart_button.uc.js` | — | Toolbar restart button; middle-click restarts and clears the startup cache. |
| `restart_item_in_menu.uc.js` | — | Restart entry in the app menu. |
| `shortcutCheatsheet.uc.js` | `userchrome.shortcuts.button`, `.hotkey` | Toolbar-button panel listing every active binding (live `<keyset><key>`, second-sidebar panel shortcuts, and components calling `register()`); exposes `window.VaporfoxShortcuts`. |
| `second_sidebar.uc.mjs` | `second-sidebar.*` | Entry point for the second-sidebar web-panel system (`resources/second-sidebar/`). |
| `sidebarMainOverflow.uc.mjs` | — | Keeps the native tab launcher collapsed and routes hidden tools through the overflow chevron. |
| `dropToSplit.uc.js` | `userchrome.dropToSplit.enabled` | Drag a tab onto the left/right content edge to split it with the current tab (`gBrowser.addTabSplitView`); also adds "Split with current tab" to the tab menu. |
| `quick_tabs.uc.js` | — | Floating Quick Tab containers with a taskbar, drag/resize and a tab context-menu entry; exposes `window.QuickTabs`. |
| `quick_tabs_search.uc.js` | `userchrome.quicktabs.search.{enabled,key,modifiers,menu}` | Right-click selection → Quick Tab at the default engine's results; exposes `window.QuickTabsSearch`. |
| `homeRedirect.uc.js` | `userchrome.home.newtab.enabled`, `.debug` | Points `about:newtab` at `chrome://userchrome/content/home/home.html`. |
| `libraryRedirect.uc.js` | `userchrome.library.page.enabled` | Repoints every Library entry point (toolbar, app menu, Show All, Downloads) at the Library page. |
| `loginsRedirect.uc.js` | `userchrome.logins.page.enabled` | Patches `LoginHelper.openPasswordManager`, so every Passwords entry point opens the Logins page. |
| `allTabsMenuExpansionPack.uc.js` | — | Reverses the all-tabs order and marks pending/pinned/container rows (eval-free). |
| `tabGroupFolderToggle.uc.js` | — | Collapsible folder behaviour for native tab groups, with a temporary expand on click. |
| `tabGroupColorPicker.uc.js` | — | Disabled placeholder for overriding tab-group accent colours. |
| `uiAnimations.uc.js` | `userchrome.animations.enabled`, `.speed` | Shared motion tokens (`--uc-motion-*`), glow and hover micro-interactions; honours `prefers-reduced-motion`. |
| `sidebarWidth.uc.js` | — | Sidebar width management. |
| `AboutConfigMultipleSelection.uc.js` | — | Checkbox-per-row multi-select on `about:config` plus copy as `user_pref()`. Reaches the parent-process tab document via `<browser>.contentDocument`. |
| `openLinkInUnloadedTab.uc.js` | — | Open links without loading them. |
| `pdfTools.uc.js` | — | pdf.js viewer: download each page as an image (`@include resource://pdf.js/web/viewer.html*`). |
| `privateWindowHomepage.uc.js` | — | Private windows respect the configured homepage. |
| `minimizeMemory.uc.js` | — | Memory trimming. |
| `space_and_separator_restorer.uc.js` | — | Restores toolbar spacing and separators. |
| `autocompletePopupStyler.uc.js` | — | Autocomplete popup styling. |
| `tooltipShadowSupport.uc.js` | — | Tooltip shadow support. |

#### Feature pages

The Home, Library and Logins screens are ordinary privileged pages under `resources/`, registered
through `utils/chrome.manifest`:

| Page | Files | Entry points |
| ---- | ----- | ------------ |
| Home / new tab | `resources/home/` | `userchrome.home.newtab.enabled`; fork patches `AboutNewTab.sys.mjs` instead. |
| Library | `resources/library/` | `userchrome.library.page.enabled`. |
| Logins | `resources/logins/` | `userchrome.logins.page.enabled`. |

#### Background modules

`userChromeAgentAuthorSheetLoader.sys.mjs` and `userChromeDevtoolsSheetLoader.sys.mjs` load
`*.ag.css` / `*.au.css` sheets into browser and devtools windows. They are not `.uc.js` scripts and
are started by fx-autoconfig's module loader rather than by a UserScript header.

#### Hotkey caveat (Firefox 161)

`<key>` elements inserted into `mainKeyset` after startup are ignored by Firefox 161. Native keys
(`Ctrl+T`, `Ctrl+L`, `Ctrl+Shift+H`, …) work, but bindings a script adds at runtime do not: the
cheat-sheet's `Ctrl+Alt+K`, the QuickTabs `Ctrl+Shift+9`/`F4` pair, and the Quick Tab search
`Ctrl+Alt+S`. Their panels and menu entries are unaffected. The fork declares these keys statically
in `browser.xhtml`, which resolves it.


## Development Patterns

### Error Handling

```javascript
// Consistent error handling pattern
class ModuleBase {
  constructor() {
    try {
      this.init();
    } catch (error) {
      this.handleError('Initialization failed', error);
    }
  }
  
  handleError(message, error) {
    console.error(`[${this.constructor.name}] ${message}:`, error);
    
    // Optional: Send to error reporting service
    if (typeof UC_API !== 'undefined' && UC_API.ErrorReporting) {
      UC_API.ErrorReporting.report(error, {
        module: this.constructor.name,
        message: message
      });
    }
  }
}
```

### Preferences Integration

```javascript
// Reading and writing Firefox preferences
class PreferenceManager {
  static getBool(pref, defaultValue = false) {
    try {
      return Services.prefs.getBoolPref(pref);
    } catch (e) {
      return defaultValue;
    }
  }
  
  static setBool(pref, value) {
    Services.prefs.setBoolPref(pref, value);
  }
  
  static getString(pref, defaultValue = '') {
    try {
      return Services.prefs.getStringPref(pref);
    } catch (e) {
      return defaultValue;
    }
  }
  
  static setString(pref, value) {
    Services.prefs.setStringPref(pref, value);
  }
}

// Usage example
const sidebarWidth = PreferenceManager.getString('sidebar.second.width', '300px');
PreferenceManager.setString('sidebar.second.collapsed', 'false');
```

### Event System

```javascript
// Custom event system for module communication
class EventBus {
  static emit(eventName, detail = {}) {
    const event = new CustomEvent(eventName, { 
      detail,
      bubbles: true,
      cancelable: true 
    });
    document.dispatchEvent(event);
  }
  
  static on(eventName, handler) {
    document.addEventListener(eventName, handler);
  }
  
  static off(eventName, handler) {
    document.removeEventListener(eventName, handler);
  }
}

// Usage
EventBus.emit('web-panel-created', { 
  panelId: 'panel-1', 
  url: 'https://example.com' 
});

EventBus.on('web-panel-created', (event) => {
  console.log('Panel created:', event.detail);
});
```

## Testing and Debugging

### Browser Console Integration

```javascript
// Debug logging with levels
class Logger {
  static levels = { ERROR: 0, WARN: 1, INFO: 2, DEBUG: 3 };
  static currentLevel = this.levels.INFO;
  
  static setLevel(level) {
    this.currentLevel = typeof level === 'string' 
      ? this.levels[level.toUpperCase()] 
      : level;
  }
  
  static log(level, message, ...args) {
    if (this.levels[level] <= this.currentLevel) {
      const timestamp = new Date().toISOString();
      console[level.toLowerCase()](`[${timestamp}] ${message}`, ...args);
    }
  }
  
  static error(message, ...args) { this.log('ERROR', message, ...args); }
  static warn(message, ...args) { this.log('WARN', message, ...args); }
  static info(message, ...args) { this.log('INFO', message, ...args); }
  static debug(message, ...args) { this.log('DEBUG', message, ...args); }
}

// Enable debug logging
Logger.setLevel('DEBUG');
```

### Performance Monitoring

```javascript
// Performance monitoring utilities
class PerformanceMonitor {
  static timers = new Map();
  
  static start(name) {
    this.timers.set(name, performance.now());
  }
  
  static end(name) {
    const startTime = this.timers.get(name);
    if (startTime) {
      const duration = performance.now() - startTime;
      console.log(`[Performance] ${name}: ${duration.toFixed(2)}ms`);
      this.timers.delete(name);
      return duration;
    }
  }
  
  static measure(name, fn) {
    this.start(name);
    const result = fn();
    this.end(name);
    return result;
  }
}

// Usage
PerformanceMonitor.measure('sidebar-injection', () => {
  SidebarInjector.inject();
});
```

## Security Considerations

### Safe DOM Manipulation

```javascript
// Safe element creation
class SafeDOM {
  static createElement(tagName, attributes = {}, textContent = '') {
    const element = document.createXULElement(tagName);
    
    // Sanitize attributes
    for (const [key, value] of Object.entries(attributes)) {
      if (this.isValidAttribute(key, value)) {
        element.setAttribute(key, String(value));
      }
    }
    
    // Sanitize text content
    if (textContent) {
      element.textContent = String(textContent);
    }
    
    return element;
  }
  
  static isValidAttribute(name, value) {
    // Prevent script injection through attributes
    const dangerousAttributes = ['onclick', 'onload', 'onerror'];
    return !dangerousAttributes.includes(name.toLowerCase());
  }
}
```

### URL Validation

```javascript
// Safe URL handling
class URLValidator {
  static isValidURL(urlString) {
    try {
      const url = new URL(urlString);
      return ['http:', 'https:', 'file:', 'about:'].includes(url.protocol);
    } catch {
      return false;
    }
  }
  
  static sanitizeURL(urlString) {
    if (!this.isValidURL(urlString)) {
      return 'about:blank';
    }
    return urlString;
  }
}
```

For more information on extending the JavaScript system, see the [Development Guide](development.md).