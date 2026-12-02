#!/usr/bin/env node
"use strict";
// About.js: the facts the About overlay shows. They come from the repo's own
// files (manifest.json, LICENSE, the first commit), and the privacy text must
// match what the code actually touches. Offline; reads source files only.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const { execFileSync } = require("node:child_process");

const root = path.join(__dirname, "..");
const read = (name) => fs.readFileSync(path.join(root, name), "utf8");
function load(file) {
  const ctx = {};
  vm.createContext(ctx);
  vm.runInContext(read(file).replace(/^\.pragma library\s*$/m, ""), ctx);
  return ctx;
}
const About = load("About.js");
// Pattern checks on whole source files, with a short message on failure.
const has = (text, re, msg) => assert.ok(re.test(text), msg || `expected ${re}`);
const hasNot = (text, re, msg) => assert.ok(!re.test(text), msg || `unexpected ${re}`);

// --- version from manifest.json ---
const manifest = JSON.parse(read("manifest.json"));
assert.equal(About.manifestVersion(read("manifest.json")), manifest.version);
assert.match(About.manifestVersion(read("manifest.json")), /^\d+\.\d+\.\d+$/);
assert.equal(About.manifestVersion("not json"), "");
assert.equal(About.manifestVersion('{"version":"1.0 <b>"}'), "");
assert.equal(About.manifestVersion(""), "");
assert.equal(About.NAME, manifest.name);
assert.equal(manifest.author, "Nine Point Labs");
assert.equal(manifest.id, "ninepointlabs.update-arcade"); // installs depend on it
// The view reads both files from the plugin folder at run time.
const view = read("AboutView.qml");
has(view, /root\.pluginDir \+ "\/manifest\.json"/);
has(view, /root\.pluginDir \+ "\/LICENSE"/);

// --- license summary and text from LICENSE ---
const license = read("LICENSE");
assert.equal(About.licenseSummary(license), "MIT License, © 2026 Nine Point Labs");
const body = About.licenseBody(license);
assert.ok(body.startsWith("MIT License\n\nCopyright (c) 2026 Nine Point Labs\n\nPermission is hereby granted"));
assert.ok(body.includes('THE SOFTWARE IS PROVIDED "AS IS"'));
assert.ok(!body.includes("copy\nof"), "one line per paragraph");
assert.equal(body.split("\n\n").length, license.trim().split(/\n\s*\n/).length);
assert.equal(About.licenseSummary(""), "");

// --- install.sh and the QML tests ship every file About reads ---
for (const f of ["About.js", "AboutView.qml", "manifest.json", "LICENSE"]) {
  assert.ok(read("install.sh").includes(`"$src/${f}"`), `install.sh does not copy ${f}`);
  for (const t of ["tests/qml/run.sh", "tests/qml/behaviour.sh"]) assert.ok(read(t).includes(f), `${t} does not stage ${f}`);
}

// --- facts: Nine Point Labs, created date, support address ---
assert.equal(About.ORGANIZATION, "Nine Point Labs");
assert.equal(About.SUPPORT_EMAIL, "help@ninepointlabs.com");
const first = execFileSync("git", ["log", "--reverse", "--format=%ad", "--date=format:%B %Y"],
  { cwd: root, encoding: "utf8", env: { ...process.env, LC_ALL: "C" } }).split("\n")[0];
assert.equal(About.CREATED, first);
assert.equal(About.CREATED, "October 2026");

// --- versions, details and mailto ---
assert.equal(About.probedVersion((major, minor) => major === 6 && minor <= 11, 6), "6.11");
assert.equal(About.probedVersion((major, minor) => major === 0 && minor <= 3, 0), "0.3");
assert.equal(About.probedVersion(() => false, 6), "");
assert.equal(About.probedVersion(null, 6), "");
assert.equal(About.builtWith({ quickshell: "0.3", qt: "6.11", multimedia: true }), "Quickshell 0.3, Qt 6.11 and Qt Multimedia");
assert.equal(About.builtWith({ quickshell: "0.3", qt: "6.11", multimedia: false }), "Quickshell 0.3, Qt 6.11 (no Qt Multimedia, so no sound)");
assert.equal(About.builtWith(null), "Quickshell and Qt (no Qt Multimedia, so no sound)");
const details = About.details("0.1.3", { quickshell: "0.3", qt: "6.11", multimedia: true }, "Hyprland, wayland");
assert.equal(details, "Update Arcade 0.1.3\nQuickshell 0.3, Qt 6.11 and Qt Multimedia\nHyprland, wayland");
assert.equal(About.details("", null, ""), "Update Arcade unknown version\nQuickshell and Qt (no Qt Multimedia, so no sound)\nunknown desktop");
const url = About.mailto("0.1.3", details);
assert.ok(url.startsWith("mailto:help@ninepointlabs.com?subject=Update%20Arcade%200.1.3&body="));
assert.equal(decodeURIComponent(url.split("&body=")[1]), "\n\n--\n" + details);

// --- where About may open ---
assert.equal(About.isAboutKey(0x01000030, ""), true, "F1");
assert.equal(About.isAboutKey(0x3f, "?"), true);
assert.equal(About.isAboutKey(0x2f, "?"), true, "? on a layout that reports the slash key");
assert.equal(About.isAboutKey(0x41, "a"), false);
assert.equal(About.isAboutKey(0x20, " "), false);
assert.equal(About.canOpen("title", false, false), true);
assert.equal(About.canOpen("over", false, false), true);
assert.equal(About.canOpen("playing", true, false), true, "pause screen");
assert.equal(About.canOpen("playing", false, false), false, "not mid-flight");
assert.equal(About.canOpen("entry", false, false), false, "initials entry takes letters");
assert.equal(About.canOpen("entry", true, false), false);
assert.equal(About.canOpen("title", false, true), false, "resume prompt");
// Initials entry runs before the About key in Game.qml, so it can never get there.
const game = read("Game.qml");
const handler = game.slice(game.indexOf("function keyPressed("), game.indexOf("\n  }\n", game.indexOf("function keyPressed(")));
assert.ok(handler.indexOf("root.entryKey(event)") < handler.indexOf("About.isAboutKey"), "entry must take keys before About");
assert.ok(handler.indexOf("root.resumeOffer") < handler.indexOf("About.isAboutKey"));
has(handler, /^\s*if \(root\.aboutOpen\) \{ root\.aboutKey\(event\); return \}/m, "About gets every key while open");
has(game, /if \(!root\.paused && !root\.aboutOpen\) \{\n\s*Asteroids\.step/, "the game holds still under About");
has(game, /"SPACE to start   ·   F1 \/ \? about"/, "the title prompt names the key");
has(read("README.md"), /\| F1 \/ \? \| About/);

// --- privacy text matches the code ---
const P = About.PRIVACY;
assert.match(P, /No telemetry, no Nine Point Labs servers, and no network connections of its own/);
// State files: where Service.qml keeps them.
const service = read("Service.qml");
has(service, /\.local\/state"\)\s*\n\s*return base \+ "\/omarchy-update-arcade"/);
has(service, /root\.stateDir \+ "\/state\.json"/);
has(service, /root\.stateDir \+ "\/save\.json"/);
has(service, /highScores: root\.scoreTable, muted: root\.muted/);
assert.ok(P.includes("~/.local/state/omarchy-update-arcade/state.json"));
assert.ok(P.includes("save.json in the same folder"));
// The probe: pgrep, hyprctl and the update's own log, nothing else.
const probe = read("bin/update-arcade-probe");
has(probe, /^log=\/tmp\/omarchy-update\.log$/m);
assert.ok(P.includes("/tmp/omarchy-update.log"));
has(probe, /pgrep -u "\$\(id -u\)" -x omarchy-update/);
assert.ok(P.includes("omarchy-update process (pgrep)"));
assert.ok(P.includes("hyprctl"));
// No network anywhere in the plugin: no URLs, sockets, HTTP clients or downloaders.
const sources = ["Service.qml", "Game.qml", "Sounds.qml", "AboutView.qml", "Model.js", "Asteroids.js", "About.js", "bin/update-arcade-probe", "install.sh"];
for (const f of sources) {
  const code = read(f).split("\n").filter((l) => !/^\s*(\/\/|#)/.test(l)).join("\n");
  hasNot(code, /https?:\/\/|wss?:\/\/|XMLHttpRequest|WebSocket|Socket\s*\{|\bcurl\b|\bwget\b|\bnc\b|\/dev\/tcp/, f);
}
// The only external commands: the probe, mkdir, rm on the save, hyprctl focus.
const execs = [...(service + game + view).matchAll(/execDetached\(\["([^"]+)"/g)].map((m) => m[1]);
assert.deepEqual([...new Set(execs)].sort(), ["hyprctl", "mkdir", "rm"]);
// About itself runs nothing and writes nothing but the clipboard.
hasNot(view, /Process\s*\{|execDetached|setText\(/);

console.log("about ok");
