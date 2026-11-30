#!/usr/bin/env bash
# demo-record.sh — record + convert feature GIFs from the clean demo profile.
#
#   node .opencode/tools/demos/make-demo-profile.mjs
#   PROFILE=/tmp/opencode/ff-demo .opencode/skills/firefox-chrome-repro/scripts/repro.sh start https://en.wikipedia.org/wiki/Main_Page
#   ./demo-record.sh --seed     # add sample tabs, tab group, bookmarks, history, fake logins (once)
#   ./demo-record.sh            # record ALL features
#   ./demo-record.sh <name>…    # record only the named features
#   ./demo-record.sh --list     # list feature names
#
# Interactions go through the demo profile's command driver
# (zz_demo_driver.uc.js, written by make-demo-profile.mjs): it runs chrome JS
# and returns element screen coordinates, and xdotool clicks there. Firefox 161
# ignores XUL <key>s added after startup, so theme hotkeys can't be sent as
# key chords. Native Firefox keys (Ctrl+T, Ctrl+W, Ctrl+Shift+H) still are.

set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEMO_OUT="$(cd "$HERE/../../.." && pwd)/.github/assets"
export DEMO_RAW="${DEMO_RAW:-/tmp/opencode/demos/raw}"
CMD_DIR=/tmp/opencode/demos
mkdir -p "$DEMO_OUT" "$DEMO_RAW" "$CMD_DIR"

# Record inside the throwaway Xvfb harness (repro.sh, :99), never the live desktop.
DISP="${DEMO_DISPLAY:-:99}"
export DISPLAY="$DISP"
FPS="${FPS:-15}"
WIDTH="${WIDTH:-960}"

FEATURES=(
	vertical_tabs
	second_sidebar
	home_page
	library_page
	logins_page
	quicktabs
	quicktabs_search
	tab_groups
	shortcut_cheatsheet
	animations
)
declare -A DUR=(
	[vertical_tabs]=5 [second_sidebar]=6 [home_page]=6 [library_page]=7
	[logins_page]=7 [quicktabs]=7 [quicktabs_search]=8 [tab_groups]=6
	[shortcut_cheatsheet]=7 [animations]=4
)
DUR_DEFAULT=6

# ---- driver ---------------------------------------------------------------

# drive <js-function-body>: run chrome JS in the demo window, print its result.
drive() {
	rm -f "$CMD_DIR/cmd.done"
	printf '%s' "$1" >"$CMD_DIR/cmd.tmp"
	mv "$CMD_DIR/cmd.tmp" "$CMD_DIR/cmd.js"
	for _ in $(seq 1 100); do
		if [[ -s "$CMD_DIR/cmd.done" ]]; then
			cat "$CMD_DIR/cmd.done"
			return 0
		fi
		sleep 0.1
	done
	echo "[demo] driver timeout (is the demo profile running?)" >&2
	return 1
}

# coords_of <js-expression>: screen centre of a chrome element as "X Y".
coords_of() {
	drive "const el = $1; if (!el) return 'none';
		const r = el.getBoundingClientRect(); if (!r.width) return 'none';
		const s = window.devicePixelRatio || 1;
		return Math.round((window.mozInnerScreenX + r.x + r.width / 2) * s) + ' ' +
			Math.round((window.mozInnerScreenY + r.y + r.height / 2) * s);"
}

# click_el <js-expression> [button]: move the real pointer there and click.
click_el() {
	local xy
	xy="$(coords_of "$1")"
	[[ "$xy" =~ ^[0-9]+\ [0-9]+$ ]] || {
		echo "[demo] element not found: $1 ($xy)" >&2
		return 1
	}
	xdotool mousemove --sync "${xy% *}" "${xy#* }"
	sleep 0.35
	xdotool click "${2:-1}"
}

# hover_el <js-expression>: move the real pointer onto an element, no click.
hover_el() {
	local xy
	xy="$(coords_of "$1")"
	[[ "$xy" =~ ^[0-9]+\ [0-9]+$ ]] || {
		echo "[demo] element not found: $1 ($xy)" >&2
		return 1
	}
	xdotool mousemove --sync "${xy% *}" "${xy#* }"
}

key() {
	xdotool key --delay 60 "$@"
	sleep "${KSLEEP:-0.5}"
}
type_text() { xdotool type --delay 60 "$*"; }
# Template literal: data: URLs in the acts contain single quotes.
load() { drive "gBrowser.selectedBrowser.fixupAndLoadURIString(\`$1\`, { triggeringPrincipal: Services.scriptSecurityManager.getSystemPrincipal() }); return 'ok';" >/dev/null; }

# ---- seed (not recorded) --------------------------------------------------

SEED_JS=$(
	cat <<'JS'
if (Services.prefs.getBoolPref("demo.seeded", false)) {
  // A profile rebuild keeps prefs but drops the session, so restore the group.
  if (!gBrowser.tabGroups?.length && gBrowser.tabs.length > 3) {
    gBrowser.addTabGroup([gBrowser.tabs[2], gBrowser.tabs[3]], { label: "Physics", color: "blue", insertBefore: gBrowser.tabs[2] });
    gBrowser.selectedTab = gBrowser.tabs[0];
    return "already seeded; restored tab group";
  }
  return "already seeded";
}
const P = Services.scriptSecurityManager.getSystemPrincipal();
const sites = [
  ["https://en.wikipedia.org/wiki/Main_Page", "Wikipedia"],
  ["https://developer.mozilla.org/en-US/", "MDN Web Docs"],
  ["https://en.wikipedia.org/wiki/Higgs_boson", "Higgs boson"],
  ["https://en.wikipedia.org/wiki/Large_Hadron_Collider", "Large Hadron Collider"],
  ["https://www.openstreetmap.org/", "OpenStreetMap"],
  ["https://archive.org/", "Internet Archive"],
];
for (const [url] of sites.slice(1)) gBrowser.addTab(url, { triggeringPrincipal: P });
for (const [url, title] of sites) {
  await PlacesUtils.bookmarks.insert({ parentGuid: PlacesUtils.bookmarks.toolbarGuid, url, title });
}
await PlacesUtils.history.insertMany(sites.map(([url, title]) => ({ url, title, visits: [{ date: new Date() }] })));
const LI = Components.Constructor("@mozilla.org/login-manager/loginInfo;1", Ci.nsILoginInfo, "init");
const logins = [
  ["https://github.com", "demo-user"],
  ["https://www.openstreetmap.org", "mapper@example.com"],
  ["https://archive.org", "reader@example.org"],
  ["https://news.ycombinator.com", "demo_hn"],
];
for (const [origin, user] of logins) {
  await Services.logins.addLoginAsync(new LI(origin, origin, null, user, "not-a-real-password", "", ""));
}
try {
  gBrowser.addTabGroup([gBrowser.tabs[2], gBrowser.tabs[3]], { label: "Physics", color: "blue", insertBefore: gBrowser.tabs[2] });
} catch (e) { console.error("demo tab group", e); }
gBrowser.selectedTab = gBrowser.tabs[0];
Services.prefs.setBoolPref("demo.seeded", true);
return "seeded tabs=" + gBrowser.tabs.length;
JS
)

# ---- per-feature interactions ---------------------------------------------
# Each one opens, shows and closes, so the GIF loops cleanly.

# sidebar.visibility is always-show, so the strip stays collapsed (expandOnHover
# only applies with expand-on-hover). Show tab switching instead.
act_vertical_tabs() {
	sleep 0.4
	click_el "gBrowser.tabs[1]"
	sleep 1.1
	click_el "gBrowser.tabs[4]"
	sleep 1.1
	click_el "gBrowser.tabs[0]"
	sleep 0.6
	hover_el "gBrowser.selectedBrowser"
}
act_second_sidebar() {
	# Real clicks on the web-panel buttons are swallowed while the strip is
	# collapsed at 43px, so drive the same buttons through their own handler.
	# reset_state has already made the strip visible; never toggle it here.
	sleep 0.6
	drive "document.getElementById('87e30d1f-7854-49f3-95d4-2c2d3d81c83c')?.click(); return 'ok';" >/dev/null
	sleep 2.5
	drive "document.getElementById('cc50160a-f530-48d2-854b-5c8d1912f8c0')?.click(); return 'ok';" >/dev/null
	sleep 2
	drive "document.getElementById('cc50160a-f530-48d2-854b-5c8d1912f8c0')?.click(); return 'ok';" >/dev/null
}
act_home_page() {
	key ctrl+t
	sleep 2.5
	type_text "higgs"
	sleep 1.2
	key ctrl+w
}
act_library_page() {
	key ctrl+shift+h
	sleep 3.5
	key ctrl+w
}
act_logins_page() {
	drive "ChromeUtils.importESModule('resource://gre/modules/LoginHelper.sys.mjs').LoginHelper.openPasswordManager(window, { entryPoint: 'mainmenu' }); return 'ok';" >/dev/null
	sleep 4
	key ctrl+w
}
act_quicktabs() {
	drive "QuickTabs.open('https://en.wikipedia.org/wiki/Higgs_boson', 'Higgs boson'); return 'ok';" >/dev/null
	sleep 3.5
	click_el "[...document.querySelectorAll('.quicktab-container .quicktab-button')].find((b) => /close/i.test(b.title || b.getAttribute('tooltiptext') || b.textContent))" ||
		drive "document.querySelectorAll('.quicktab-container').forEach((c) => c.remove()); return 'ok';" >/dev/null
}
act_quicktabs_search() {
	load "data:text/html,<body style='margin:0;padding:40px;font:40px/1.5 sans-serif'>The Higgs boson is an elementary particle in the Standard Model.</body>"
	sleep 1.2
	# The page is remote (contentDocument is null), so select with the real
	# pointer: double-click the word "Higgs" on the first text line.
	local xy
	sleep 0.6
	xy="$(drive "const s = window.devicePixelRatio || 1; const r = gBrowser.selectedBrowser.getBoundingClientRect(); return Math.round((window.mozInnerScreenX + r.x + 170) * s) + ' ' + Math.round((window.mozInnerScreenY + r.y + 70) * s);")"
	xdotool mousemove --sync "${xy% *}" "${xy#* }"
	sleep 0.3
	xdotool click --repeat 2 --delay 90 1
	sleep 0.6
	xdotool click 3
	sleep 1
	click_el "(() => { const m = document.getElementById('qt-context-search-menuitem'); return m && !m.hidden && m.getBoundingClientRect().width ? m : null; })()" ||
		drive "document.getElementById('contentAreaContextMenu')?.hidePopup(); QuickTabsSearch.searchSelection(); return 'ok';" >/dev/null
	sleep 3
	drive "document.querySelectorAll('.quicktab-container').forEach((c) => c.remove()); return 'ok';" >/dev/null
	load "https://en.wikipedia.org/wiki/Main_Page"
}
act_tab_groups() {
	sleep 0.4
	click_el "document.querySelector('tab-group .tab-group-label')" 3
	sleep 2.2
	key Escape
	sleep 0.6
	# <tab-group> is display:contents (0x0); the label is the clickable target.
	click_el "document.querySelector('tab-group .tab-group-label')"
	sleep 1.4
}
act_shortcut_cheatsheet() {
	click_el "document.getElementById('vaporfox-shortcut-cheatsheet')"
	sleep 1.5
	type_text "tab"
	sleep 2
	key Escape
}
act_animations() {
	key ctrl+t
	sleep 1
	key ctrl+w
	sleep 0.6
}

# ---- recording ------------------------------------------------------------

focus_firefox() {
	local wid
	wid="$(xdotool search --onlyvisible --class '[Ff]irefox' | head -1)"
	[[ -n "$wid" ]] || {
		echo "[demo] no Firefox window found on $DISP" >&2
		return 1
	}
	xdotool windowactivate --sync "$wid" 2>/dev/null || true
	sleep 0.4
	eval "$(xdotool getwindowgeometry --shell "$wid")" # sets X Y WIDTH HEIGHT
	echo "${WIDTH}x${HEIGHT}+${X}+${Y}"
}

# reset_state: run before every clip (not recorded). Closes feature-page tabs
# left by earlier clips, selects the first tab, closes Quick Tabs and popups,
# and makes sure the second-sidebar strip is on-screen.
RESET_JS=$(
	cat <<'JS'
for (const t of [...gBrowser.tabs]) {
  const s = t.linkedBrowser?.currentURI?.spec ?? "";
  if (/^chrome:\/\/userchrome\/content\/(library|logins)\//.test(s) || s.startsWith("data:")) gBrowser.removeTab(t);
}
document.querySelectorAll(".quicktab-container").forEach((c) => c.remove());
document.querySelectorAll("menupopup, panel").forEach((p) => { if (p.state === "open") p.hidePopup?.(); });
gBrowser.selectedTab = gBrowser.tabs[0];
const m = document.getElementById("sb2-main");
if (m && m.getBoundingClientRect().x >= window.innerWidth - 1) document.getElementById("sb2-collapse-button")?.click();
return "strip x=" + Math.round(m?.getBoundingClientRect().x ?? -1) + " inner=" + Math.round(window.innerWidth);
JS
)
reset_state() {
	local r
	drive "$RESET_JS" >/dev/null
	sleep 0.8
	# Check again after the collapse animation; warn if the strip is still hidden.
	r="$(drive "const m = document.getElementById('sb2-main'); const x = m?.getBoundingClientRect().x ?? 9999; return x < window.innerWidth - 1 ? 'visible' : 'HIDDEN';")"
	[[ "$r" == visible ]] || echo "[demo] ⚠ second-sidebar strip still hidden before clip" >&2
}

record_while() {
	local name="$1" dur="$2" geom="$3" fn="$4" W=1920 H=1080 X=0 Y=0
	reset_state
	local raw="$DEMO_RAW/${name}.mp4"
	if [[ "$geom" =~ ^([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)$ ]]; then
		W="${BASH_REMATCH[1]}" H="${BASH_REMATCH[2]}" X="${BASH_REMATCH[3]}" Y="${BASH_REMATCH[4]}"
	fi
	# libx264 needs even dimensions.
	W=$((W / 2 * 2)) H=$((H / 2 * 2))
	echo "[demo] ▶ $name  (${dur}s, ${W}x${H})"
	ffmpeg -hide_banner -loglevel error -y \
		-f x11grab -video_size "${W}x${H}" -framerate 30 \
		-i "${DISP}+${X},${Y}" -t "$dur" \
		-c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 20 "$raw" &
	local pid=$!
	sleep 0.6
	# Re-focus between clips: an unfocused window swallows the first click.
	xdotool windowactivate --sync "$(xdotool search --onlyvisible --class '[Ff]irefox' | head -1)" 2>/dev/null || true
	sleep 0.25
	"$fn" || echo "[demo] ⚠ interaction for $name reported an error" >&2
	wait "$pid" || true
	xdotool mousemove 0 0 2>/dev/null || true
	"$HERE/to-gif.sh" "$name" "$FPS" "$WIDTH"
}

case "${1:-}" in
--list)
	printf '%s\n' "${FEATURES[@]}"
	exit 0
	;;
--seed)
	drive "$SEED_JS"
	exit 0
	;;
esac

for t in ffmpeg xdotool; do command -v "$t" >/dev/null || {
	echo "$t required" >&2
	exit 1
}; done

TARGETS=("$@")
[[ ${#TARGETS[@]} -gt 0 ]] || TARGETS=("${FEATURES[@]}")

GEOM="$(focus_firefox)" || exit 1
echo "[demo] recording region: $GEOM on $DISP"

for name in "${TARGETS[@]}"; do
	fn="act_${name}"
	declare -F "$fn" >/dev/null || {
		echo "[demo] ⚠ no interaction for '$name', skipping"
		continue
	}
	record_while "$name" "${DUR[$name]:-$DUR_DEFAULT}" "$GEOM" "$fn"
	sleep 1
done

echo "[demo] done. GIFs in $DEMO_OUT"
