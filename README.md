# Vaporfox Boson Firefox Theme Documentation

A comprehensive Firefox customization project providing a highly customized browser experience with vertical tabs, custom toolbars, and extensive UI modifications.

## Quick Start

1. **Prerequisites**: Enable userChrome/userContent CSS support in Firefox:
   - Navigate to `about:config`
   - Set `toolkit.legacyUserProfileCustomizations.stylesheets` to `true`

2. **Installation**: Copy the contents of this repository to your Firefox profile's `chrome` directory

3. **Restart Firefox** to apply changes

## Documentation Index

### Core Documentation
- [Installation Guide](.documentation/installation.md) - Detailed setup instructions
- [Configuration Guide](.documentation/configuration.md) - Customization options and settings
- [Architecture Overview](.documentation/architecture.md) - Project structure and code organization

### Component Documentation
- [CSS Components](.documentation/css-components.md) - Detailed breakdown of CSS modules
- [JavaScript Modules](.documentation/javascript-modules.md) - UserChrome.js scripts and functionality
- [Second Sidebar System](resources/second-sidebar/AGENTS.md) - Advanced sidebar implementation

### Reference Materials
- [Preferences Reference](.documentation/preferences.md) - Every theme preference (`userchrome.*`, `firefoxcss.*`, `mod.*`) with type, default and description
- [CSS Variables Reference](.documentation/css-variables.md) - Complete list of available CSS custom properties
- [Browser Compatibility](.documentation/compatibility.md) - Firefox version support and known issues
- [Troubleshooting](.documentation/troubleshooting.md) - Common issues and solutions

### Development
- [Development Setup](.documentation/development.md) - Setting up a development environment

## Key Features

- **Vertical Tabs**: Native vertical tabs, collapsed to a 43px strip with the launcher and tools in an overflow chevron
- **Custom Toolbars**: Redesigned toolbar framing the window; the first icon aligns with the tab favicons and the app menu with the second-sidebar buttons
- **Second Sidebar**: Web panels beside the content — docked or floating, per-panel reload/unload/mute, six example panels in the demo build
- **Status Bar**: Persistent bottom bar holding the built-in tools, centred between two springs, plus a live link preview
- **Home / New Tab Page**: All-Tabs-Menu layout plus Firefox View sections (other devices, recently closed) replacing the stock new-tab page
- **Library Page**: Full-page replacement for the Library popup — Bookmarks, History, Downloads and Tab Groups with batch multi-select and bulk delete; every legacy entry point is redirected to it
- **Logins & Passwords Page**: Search, sort, age/usage filters (including breach **Alerts**), per-row reveal/copy/edit/delete, batch delete/export, CSV/JSON/HTML export and CSV/JSON import, with OS or primary-password re-auth
- **QuickTabs**: Floating containers with a taskbar, drag and resize; selecting text and using the right-click menu opens one at your default engine's results
- **Tab Groups**: Native groups with folder-style collapse and a context menu
- **Split View**: Drag a tab onto the left or right content edge to split it with the current tab
- **Shortcut Cheat-sheet**: Statusbar button opens a searchable list of every active binding — browser keys, QuickTabs actions and second-sidebar panels; click a row to run it
- **Animations**: Shared motion tokens, coloured glow and hover micro-interactions; all respect `prefers-reduced-motion`

See the [Preferences Reference](.documentation/preferences.md) for every toggle these features expose.

## Demos

Recorded from a clean demo profile (`node .opencode/tools/demos/make-demo-profile.mjs`) with the
theme, extensions, toolbar layout and second-sidebar settings, but no browsing data. To re-record:
`./.opencode/tools/demos/demo-record.sh [feature…]`.

| Feature | Demo |
| ------- | ---- |
| Vertical tabs | ![Vertical tabs](.github/assets/vertical_tabs.gif) |
| Second sidebar web panels | ![Second sidebar](.github/assets/second_sidebar.gif) |
| Home / new tab page | ![Home page](.github/assets/home_page.gif) |
| Library page | ![Library page](.github/assets/library_page.gif) |
| Logins page | ![Logins page](.github/assets/logins_page.gif) |
| QuickTabs | ![QuickTabs](.github/assets/quicktabs.gif) |
| Quick Tab search from selection | ![Quick Tab search](.github/assets/quicktabs_search.gif) |
| Tab groups | ![Tab groups](.github/assets/tab_groups.gif) |
| Shortcut cheat-sheet | ![Shortcut cheat-sheet](.github/assets/shortcut_cheatsheet.gif) |
| Animations | ![Animations](.github/assets/animations.gif) |

Hotkeys that scripts add at runtime (`Ctrl+Alt+K`, `Ctrl+Alt+S`, `Ctrl+Shift+9`) do not fire on
Firefox 161; see the [hotkey caveat](.documentation/javascript-modules.md#hotkey-caveat-firefox-161).
The panels, menus and buttons they accompany work normally.

## Project Structure

```
firefox/
├── userChrome.css           # Entry: browser UI (imports only)
├── userContent.css          # Entry: web content
├── CSS/
│   ├── chrome/              # Browser UI modules (tabs, toolbar, buttons, layout…)
│   ├── common/              # Variables, colours, shared assets
│   └── content/             # about:* / new-tab / page styling
├── JS/                      # UserChrome.js scripts (one feature each)
│   ├── second_sidebar.uc.mjs    # Entry for the second-sidebar system
│   └── *.uc.js / *.sys.mjs
├── resources/
│   ├── home/                # Home / new-tab page
│   ├── library/             # Library page
│   ├── logins/              # Logins & Passwords page
│   ├── second-sidebar/      # Web-panels framework (see its AGENTS.md)
│   └── icons/ wallpaper/ texture/ notifications/
├── utils/                   # Loader (fx-autoconfig), chrome.manifest
├── tests/                   # node --test suites (npm test)
└── .documentation/          # Guides, references, CHANGELOG
```

## License

This project is released under the Mozilla Public License. See the [LICENSE](../../LICENSE) file for details.

## Support

For issues, questions, or contributions, please refer to the [troubleshooting guide](troubleshooting.md) or the main project repository.