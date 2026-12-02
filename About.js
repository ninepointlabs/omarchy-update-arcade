.pragma library
// Facts and text for the About view (AboutView.qml), kept out of QML so node
// can check them (tests/about.test.cjs).
//
// The version comes from manifest.json and the license from LICENSE at run
// time, so neither is copied here and neither can drift from the real file.

var NAME = "Update Arcade"
var TAGLINE = "Asteroids over the omarchy update terminal, while the update keeps running underneath."
var ORGANIZATION = "Nine Point Labs"
var CREATED = "October 2026" // first commit: 2026-10-20
var SUPPORT_EMAIL = "help@ninepointlabs.com"

// Must stay true to what the plugin does (tests/about.test.cjs checks the
// paths against Service.qml and bin/update-arcade-probe). No network code at
// all: the probe runs pgrep, hyprctl, jq and tail on this machine.
var PRIVACY = "No telemetry, no Nine Point Labs servers, and no network connections of its own. "
  + "The probe only looks at the local update: an omarchy-update process (pgrep), where its terminal "
  + "is (hyprctl; window titles never leave the probe) and the tail of /tmp/omarchy-update.log. "
  + "High scores and mute live in ~/.local/state/omarchy-update-arcade/state.json; during an update "
  + "a round in progress is kept in save.json in the same folder until the round is over."

// "0.1.3" from manifest.json's text, or "" when it can't be read.
function manifestVersion(text) {
  try {
    var v = JSON.parse(String(text || "")).version
    return typeof v === "string" && /^[0-9A-Za-z.+-]{1,32}$/.test(v) ? v : ""
  } catch (e) {
    return ""
  }
}

// "MIT License, © 2026 Nine Point Labs" from LICENSE's text: its first line
// plus its copyright line, as written there.
function licenseSummary(text) {
  var lines = String(text || "").split("\n")
  var name = ""
  var holder = ""
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim()
    if (line === "") continue
    if (name === "") name = line
    var m = /^Copyright\s+(?:\(c\)|©)\s*(.+)$/i.exec(line)
    if (m) { holder = "© " + m[1]; break }
  }
  return holder ? name + ", " + holder : name
}

// LICENSE with one line per paragraph, so it wraps to the view's width.
function licenseBody(text) {
  var paras = String(text || "").replace(/\r/g, "").split(/\n\s*\n/)
  var out = []
  for (var i = 0; i < paras.length; i++) {
    var p = paras[i].split(/\s+/).join(" ").trim()
    if (p !== "") out.push(p)
  }
  return out.join("\n\n")
}

// Highest minor version `has(major, minor)` accepts, as "major.minor"
// (Quickshell.hasVersion / hasQtVersion only answer yes or no), or "".
function probedVersion(has, major) {
  if (typeof has !== "function" || !has(major, 0)) return ""
  var minor = 0
  while (minor < 99 && has(major, minor + 1)) minor++
  return major + "." + minor
}

// { quickshell, qt, multimedia } -> "Quickshell 0.3, Qt 6.11 and Qt Multimedia".
// Qt Multimedia is optional (Sounds.qml); without it the game is silent.
function builtWith(v) {
  var out = []
  if (v && v.quickshell) out.push("Quickshell " + v.quickshell)
  if (v && v.qt) out.push("Qt " + v.qt)
  var base = out.length ? out.join(", ") : "Quickshell and Qt"
  return v && v.multimedia ? base + " and Qt Multimedia" : base + " (no Qt Multimedia, so no sound)"
}

// Version details to paste into a support email.
function details(version, v, desktop) {
  return NAME + " " + (version || "unknown version") + "\n"
    + builtWith(v) + "\n"
    + (desktop || "unknown desktop")
}

function mailto(version, detailText) {
  return "mailto:" + SUPPORT_EMAIL
    + "?subject=" + encodeURIComponent(NAME + " " + (version || ""))
    + "&body=" + encodeURIComponent("\n\n--\n" + detailText)
}

// The About key: F1, or ? (whatever keyboard layout types it).
function isAboutKey(key, text) {
  return key === 0x01000030 /* Qt.Key_F1 */ || key === 0x3f /* Qt.Key_Question */ || text === "?"
}

// Where About may open: the title and game-over screens, and a paused round.
// Never during initials entry (letters are initials there), the resume
// prompt, or unpaused play.
function canOpen(phase, paused, resumeOffered) {
  if (resumeOffered) return false
  return phase === "title" || phase === "over" || (phase === "playing" && paused === true)
}
