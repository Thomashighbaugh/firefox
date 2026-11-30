#!/usr/bin/env node
// make-demo-profile.mjs: build a clean demo Firefox profile for GIF recording.
//
// Copies the theme, extensions, toolbar/statusbar layout and second-sidebar
// settings from the real profile, but none of its browsing data (history,
// bookmarks, cookies, logins, sessions, form data, sync identity). The
// second-sidebar web panels are swapped for public demo sites; their uuids are
// reused so the saved sidebar button placements still match.
//
//   node .opencode/tools/demos/make-demo-profile.mjs [--src DIR] [--dest DIR]
//   PROFILE=/tmp/opencode/ff-demo .opencode/skills/firefox-chrome-repro/scripts/repro.sh start
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join, resolve, dirname } from "node:path";
import { homedir } from "node:os";
import { fileURLToPath } from "node:url";
import { randomUUID } from "node:crypto";

const args = process.argv.slice(2);
const opt = (name, def) => {
  const i = args.indexOf(name);
  return i >= 0 && args[i + 1] ? args[i + 1] : def;
};
const SRC = resolve(opt("--src", join(homedir(), ".mozilla/firefox/tlh")));
const DEST = resolve(opt("--dest", "/tmp/opencode/ff-demo"));
const REPO = resolve(dirname(fileURLToPath(import.meta.url)), "../../..");

if (!DEST.startsWith("/tmp/opencode/")) {
  throw new Error(`refusing to write outside /tmp/opencode: ${DEST}`);
}

// Layout and extension state only. addonStartup.json.lz4 is left out on
// purpose: it caches absolute paths into the source profile, and Firefox
// rebuilds it from extensions.json.
const COPY = [
  "prefs.js",
  "extensions",
  "extensions.json",
  "addons.json",
  "extension-preferences.json",
  "extension-settings.json",
  "compatibility.ini",
  "containers.json",
  "handlers.json",
  "search.json.mozlz4",
  "xulstore.json",
];

// Prefs that carry identity, paths or per-user state.
const DROP_PREFS =
  /^user_pref\("(services\.sync\.|identity\.fxaccounts\.|browser\.download\.(dir|lastDir|downloadDir)|print\.|print_printer|browser\.newtabpage\.pinned|toolkit\.telemetry\.cachedClientID|second-sidebar\.web-panels-state|browser\.backup\.|devtools\.debugger\.pending-selected-location|devtools\.local-mode\.|nimbus\.profileId|toolkit\.profiles\.(machineID|storeID)|browser\.newtabpage\.activity-stream\.newtabWallpapers\.customWallpaper\.|browser\.urlbar\.lastUrlbarSearchSeconds)/;

const DEMO_PANELS = [
  "https://en.wikipedia.org/wiki/Main_Page",
  "https://developer.mozilla.org/en-US/",
  "https://github.com/explore",
  "https://www.openstreetmap.org/",
  "https://news.ycombinator.com/",
  "https://archive.org/",
];

const DEMO_USER_JS = `
// ---- demo profile (make-demo-profile.mjs) ----
user_pref("devtools.console.stdout.chrome", true);
user_pref("browser.startup.page", 0);
user_pref("browser.sessionstore.resume_from_crash", false);
user_pref("browser.aboutwelcome.enabled", false);
user_pref("startup.homepage_welcome_url", "");
user_pref("startup.homepage_override_url", "");
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);
user_pref("extensions.autoDisableScopes", 0);
user_pref("signon.rememberSignons", true);
`;

const log = (m) => console.log(`[demo-profile] ${m}`);

rmSync(DEST, { recursive: true, force: true });
mkdirSync(DEST, { recursive: true });

for (const name of COPY) {
  const from = join(SRC, name);
  if (!existsSync(from)) {
    log(`skip missing ${name}`);
    continue;
  }
  cpSync(from, join(DEST, name), { recursive: true, dereference: true });
}

// Repoint absolute extension paths from the source profile to the demo profile.
for (const name of ["extensions.json", "prefs.js"]) {
  const f = join(DEST, name);
  if (existsSync(f)) writeFileSync(f, readFileSync(f, "utf8").split(SRC).join(DEST));
}

// Sanitize prefs.js.
const prefsFile = join(DEST, "prefs.js");
let prefs = readFileSync(prefsFile, "utf8");
const before = prefs.split("\n").length;
const HOME_PATH = new RegExp(`"${homedir().replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}[/"]`);
prefs = prefs
  .split("\n")
  .filter((line) => !DROP_PREFS.test(line) && !HOME_PATH.test(line))
  .join("\n");
log(`dropped ${before - prefs.split("\n").length} identity/path prefs`);

const panelRe = /^user_pref\("second-sidebar\.web-panels", (".*")\);$/m;
const m = prefs.match(panelRe);
if (m) {
  const original = JSON.parse(JSON.parse(m[1]));
  const template = original[0] ?? {};
  const panels = DEMO_PANELS.map((url, i) => ({
    ...template,
    ...(original[i] ?? {}),
    uuid: original[i]?.uuid ?? randomUUID(),
    url,
    title: "",
    faviconURL: "",
    dynamicTitle: true,
    dynamicFavicon: true,
    pinned: false,
    temporary: false,
    loadLastUrl: false,
    selectorEnabled: false,
    selector: "",
    shortcut: "",
    userContextId: "0",
  }));
  prefs = prefs.replace(
    panelRe,
    () => `user_pref("second-sidebar.web-panels", ${JSON.stringify(JSON.stringify(panels))});`,
  );
  log(`replaced ${original.length} web panels with ${panels.length} demo panels`);
} else {
  log("no second-sidebar.web-panels pref found");
}
writeFileSync(prefsFile, prefs);

// user.js: keep the home-manager prefs, then add the demo overrides.
const srcUser = join(SRC, "user.js");
const srcUserJs = existsSync(srcUser) ? readFileSync(srcUser, "utf8") : "";
const userJs =
  srcUserJs
    .split("\n")
    .filter((line) => !DROP_PREFS.test(line) && !HOME_PATH.test(line))
    .join("\n") + DEMO_USER_JS;
writeFileSync(join(DEST, "user.js"), userJs);

// Theme as a real directory, so probes and seeds never land in the repo.
mkdirSync(join(DEST, "chrome"), { recursive: true });
execFileSync("rsync", [
  "-a",
  "--delete",
  "--exclude", ".git",
  "--exclude", ".opencode",
  "--exclude", ".github",
  "--exclude", "node_modules",
  "--exclude", "tests",
  "--exclude", ".documentation/demos",
  `${REPO}/`,
  `${join(DEST, "chrome")}/`,
]);

// Extension storage is not copied (it can hold personal data), so some
// extensions open a first-run/options tab. Close those during startup only.
writeFileSync(
  join(DEST, "chrome/JS/zz_demo_firstrun_tabs.uc.js"),
  `// ==UserScript==
// @name           demo profile: close extension first-run tabs
// @include        main
// ==/UserScript==
(function () {
  let ticks = 0;
  const timer = setInterval(() => {
    for (const tab of [...gBrowser.tabs]) {
      const spec = tab.linkedBrowser?.currentURI?.spec || "";
      if (spec.startsWith("moz-extension://") && gBrowser.tabs.length > 1) gBrowser.removeTab(tab);
    }
    if (++ticks >= 30) clearInterval(timer);
  }, 1000);
  window.addEventListener("unload", () => clearInterval(timer), { once: true });
})();
`,
);

// Demo-only command driver. demo-record.sh writes chrome JS to cmd.js (atomic
// mv); the main window runs it and writes the result to cmd.done. Needed
// because Firefox 161 ignores XUL <key>s added after startup, so xdotool chords
// for QuickTabs and friends do nothing. Lives only in this /tmp profile.
mkdirSync("/tmp/opencode/demos", { recursive: true });
writeFileSync(
  join(DEST, "chrome/JS/zz_demo_driver.uc.js"),
  `// ==UserScript==
// @name           demo profile: command driver
// @include        main
// ==/UserScript==
(function () {
  const CMD = "/tmp/opencode/demos/cmd.js";
  const DONE = "/tmp/opencode/demos/cmd.done";
  let busy = false;
  const timer = setInterval(async () => {
    if (busy || window !== Services.wm.getMostRecentWindow("navigator:browser")) return;
    if (!(await IOUtils.exists(CMD))) return;
    busy = true;
    let result;
    try {
      const code = await IOUtils.readUTF8(CMD);
      await IOUtils.remove(CMD);
      result = String(await (0, eval)("(async () => {" + code + "})()"));
    } catch (e) {
      result = "error " + e;
    }
    await IOUtils.writeUTF8(DONE, result + "\\n");
    busy = false;
  }, 150);
  window.addEventListener("unload", () => clearInterval(timer), { once: true });
})();
`,
);

const size = execFileSync("du", ["-sh", DEST], { encoding: "utf8" }).trim();
log(`built ${size}`);
