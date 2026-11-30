# AGENTS.md - Vaporfox Boson Firefox Theme

**Generated:** 2026-01-24 11:19:00  
**Refreshed:** 2026-07-28 (refresh --full)  
**Commit:** 76b6ee6  
**Branch:** master

## OVERVIEW
Comprehensive Firefox customization: vertical tabs, custom toolbars, advanced second sidebar system (Vivaldi/Floorp-style web panels). 243 files, ~22k lines, heavily modular. Second sidebar lives in `resources/second-sidebar/` (chrome:// URIs via `utils/chrome.manifest`).

## STRUCTURE
```
firefox-theme/
├── userChrome.css          # Entry: browser UI styling
├── userContent.css         # Entry: web content styling
├── JS/                     # UserChrome.js scripts
│   └── *.uc.js / *.uc.mjs # Standalone enhancement scripts and module entries
├── CSS/                    # Modular CSS (see `CSS/` entry; no AGENTS.md)
│   ├── chrome/            # Browser UI (tabs, toolbar, bookmarks, etc.)
│   ├── content/           # Web content pages (about:*, new tab, etc.)
│   └── common/            # Variables, colors, shared assets
├── resources/             # Static assets and runtime modules
│   ├── icons/             # Branding logos (firefox.svg, firefox-light.svg, firefox-private*.svg, firefox.png)
│   ├── wallpaper/         # Background wallpaper (wallpaper.png)
│   ├── texture/           # Noise textures (lightnoise.png)
│   ├── notifications/     # Status bar notification icons
│   └── second-sidebar/    # 161-file second-sidebar web-panels framework (see resources/second-sidebar/AGENTS.md)
└── utils/                 # Build/development utilities (boot, chrome.manifest)
```

## WHERE TO LOOK

| Task | Location | Notes |
|------|----------|-------|
| **Modify browser UI appearance** | `CSS/chrome/*.css` | Tabs, toolbar, bookmarks, context menus |
| **Modify web content styling** | `CSS/content/*.css` | about:* pages, new tab, private browsing |
| **Change colors/variables** | `CSS/common/colors.css`, `CSS/common/variables.css` | CSS custom properties |
| **Add browser functionality** | `JS/*.uc.js` / `JS/*.uc.mjs` | Standalone scripts (statusbar, restart button, second-sidebar entry, etc.) |
| **Modify second sidebar** | `resources/second-sidebar/` | Web panels system (see subsystem AGENTS.md) |
| **Create XUL UI elements** | `resources/second-sidebar/xul/` | Component framework for browser UI |
| **Adjust icons/assets** | `resources/icons/`, `resources/wallpaper/`, `resources/texture/` | Branding logos, wallpaper, noise texture |

## CONVENTIONS

### Documentation & Changelog
- **After any feature changes:** Add a single unordered list item summarizing the change to `.documentation/CHANGELOG.md`
- Keep changelog entries concise and user-facing
- Format: `- **YYYY-MM-DD HH:MM** [Component] Brief description of change`
- Date and time should be surrounded by double asterisks to make them bold

### File Extensions
- `.uc.js` - Standalone UserChrome.js scripts (23 files in JS/)
- `.uc.mjs` - ES6 module entry point (`second_sidebar.uc.mjs`)
- `.sys.mjs` - Background modules (sheet loaders); loaded by fx-autoconfig's background module system
- `.mjs` - ES6 modules (internal, imported by .uc.mjs, located in `resources/second-sidebar/`)
- `.css` - Standard CSS (imports via `@import url(...)`)

### JavaScript Modules
- ES6 modules with relative imports: `import { X } from "./path/file.mjs"`
- Class-based: PascalCase classes, private methods `#methodName`
- UserScript headers for .uc.js/.uc.mjs entries (see JS/AGENTS.md)
- Static factory pattern: `static create()` for complex initialization
- Wrapper classes for Firefox internals (Ci, Cu, Services)

### CSS Organization
- Import order: `common → chrome/content → specific`
- Firefox-specific: `@-moz-document url-prefix(chrome://)` wrapper for userChrome
- XUL namespace: `@namespace xul url("http://www.mozilla.org/keymaster/gatekeeper/there.is.only.xul");`
- `!important` common (Firefox cascade override)
- Custom properties: `var(--property-name)` for theming

### Naming Patterns
- XUL components: `SidebarMain`, `WebPanelButton` (PascalCase)
- Wrappers: `*Wrapper` suffix (e.g., `CustomizableUIWrapper`)
- Controllers: `*Controller` suffix
- Patchers: `*Patcher` suffix (modify Firefox behavior)

## BUILD/TEST/LINT

**No formal build system.** Firefox loads directly from profile's `chrome/` directory.

**Testing:** Manually restart Firefox (Ctrl+Shift+R or restart button added by `JS/restart_button.uc.js`)

**Linting:** Disabled (`/* eslint-disable */` in files)

**Dependencies:** Requires [fx-autoconfig](https://github.com/MrOtherGuy/fx-autoconfig) for .uc.js/.uc.mjs script loading

## ANTI-PATTERNS

None explicitly documented. Code follows standard Firefox userChrome.js conventions.

## NOTES

- **NixOS Integration:** "imperative" branch for non-declarative installations
- **Monorepo Structure:** `resources/second-sidebar/` is effectively a standalone project (100+ files, own architecture)
- **Firefox Versions:** Tested on 100+ (stable, ESR, beta, nightly)
- **Deep Nesting:** Max depth 6 (resources/second-sidebar/xul/base/*), intentional module isolation
- **Large Files:** 12 files >500 lines (mainly comprehensive components)
- **No Automated Tests:** Manual verification only

## SUBSYSTEM DOCS

- `JS/AGENTS.md` - Root-level UserChrome.js scripts
- `resources/second-sidebar/AGENTS.md` - Second sidebar architecture
- `resources/second-sidebar/xul/AGENTS.md` - XUL component framework
- `resources/second-sidebar/xul/base/AGENTS.md` - Base XUL element wrappers
- `CSS/AGENTS.md` - CSS module organization *(referenced but does not exist; see `CSS/` directory directly)*
