# Status

## 2026-12-02: About screen (branch `feat/about-screen`)

Shipped a Dogear-style About overlay, ported the way omarchy-spotify did it.

- `About.js` holds the facts (name, tagline, Nine Point Labs, Created
  October 2026, help@ninepointlabs.com, privacy text) and the helpers
  (manifest version, license summary/body, Built with, version details,
  mailto, which key opens About and where).
- `AboutView.qml` is a QML overlay laid over the canvas in `Game.qml`, in the
  game's theme colors: header with the ship icon, name, tagline and version;
  Made by, Created, License (Read it / Hide, scrollable license), Support
  (Email, Copy), Privacy, Built with; Copy version details and Close (Esc).
  Version and license are read from `manifest.json` and `LICENSE` at run time.
- Keys: F1 or ? on the title, game-over and pause screens. Never during
  initials entry, the resume prompt or unpaused play, and never while the
  game is hidden. While About is up the game is frozen (no steps, no sound)
  and Esc, F1 or ? close About only; arrows/PgUp/PgDn/Home/End scroll it.
  Shift on its own no longer resumes a paused round, so Shift+/ reaches About.
- Documented on the title prompt line, the game-over and pause prompts, and
  the README controls table. `install.sh` copies the two new files.
- Tests: `tests/about.test.cjs` (run by `tests/model.test.cjs` too), an About
  scenario in `tests/qml/behaviour.sh`, and a freeze check in `tests/qml/run.sh`.

No version bump, tag or release. No CI in this repo; the PR stays open for review.
