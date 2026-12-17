# PLAN.md: Cube Trainer

A new session should read this file first, then continue at the first unchecked stage.

## Decisions so far
- Flutter 3.50.3 / Dart 3.14.3 at ~/dev/flutter. Project: ~/dev/cube-trainer. Org `com.nw56230`, app "Cube Trainer".
- Repo: github.com/nw56230-sudo/cube-trainer (public, MIT).
- Platforms: Linux (CachyOS) + Windows 10 first; iOS later (unsigned .ipa via GitHub Actions on macOS), keep iOS-compatible. Do not start iOS until asked.
- Packages: path_provider so far; file_picker, path and crypto when stage 8 needs them. Flutter's own `ChangeNotifier` + `ListenableBuilder` turned out to be enough, so no flutter_riverpod. No custom cube images: all drawn by the simulator via CustomPainter.
- Design (user, 2026-12-17; replaces the older "expressive, indigo" direction): dark theme first, calm and minimal (ADHD-friendly), cube sticker colours are the only bright colours. Details under "Design rules". The light theme from the original prompt comes after the dark look is approved.
- Keep the one-handed algs as alternates, labelled (user).
- Spell it "Practice" everywhere in the app (user), also where the prompt below says "Practise".
- Until stage 8 the progress file is in the app's own folder (Linux: ~/.local/share/com.nw56230.cube_trainer/progress.json).
- Default progress file from stage 8 on: Linux /mnt/media/CubeTrainer/progress.json (sda2, NTFS, approved). Windows: ask on first launch, remember.
- Playwright MCP failed to connect; use Playwright via npx on a test-only `flutter build web` (never shipped).
- Flutter is not on PATH in non-interactive shells: use `export PATH="$HOME/dev/flutter/bin:$PATH"`.

## Algorithm rules (from the user, apply to every stage)
- Only use algs from SpeedCubeDB, J Perm, CubeSkills, or the SpeedSolving wiki / AlgDB. Never make up, fix or tweak an alg. If one fails a check, mark it broken and report it. If there is no trusted source, leave it empty and report it as missing.
- Every alg stores its source (site + page URL). README lists the pages.
- In practice only J Perm and CubeSkills are used. SpeedCubeDB's robots.txt bans AI tools, so do not fetch it. The SpeedSolving wiki blocks automated access.

## Algorithm data: how it works
- `assets/algs.json`: `pattern` is read from the CubeSkills pictures, the main alg is J Perm's, so each case is checked across two sites. `test/data/answer_key.dart` holds a second set of pictures for checking the names.
- `AlgLibrary.parse` runs every alg on the simulator. Only algs that pass end up in `AlgCase.algs`; the rest go to `broken`. Use `problemWith` to check custom algs too.
- Case ids are saved in progress.json, so never change them.
- F2L names ("White up 1") follow the headings and order of J Perm's sheet. Neither sheet prints the usual F2L numbers.
- An alternate can start from a different angle than the main alg. Draw each picture with `CubeState.solvedBy(alg)` for the alg being shown.
- 124 cases = 119 (21 PLL, 57 OLL, 41 F2L) + 5 that only 2-look has (3 for the cross, 2 for the corners). The other 2-look cases are OLL 21 to 27 and the U, H and Z perms, so a status set in one place counts in both.
- The "how to recognise it" tips (`lib/core/cube/tips.dart`) are worked out from the picture, so they always fit the angle shown. A test makes sure no two cases of a set get the same tip.

## Learn tab: how it works
- `lib/data/learning_path.dart`: the four steps and their groups. `lib/data/progress.dart`: status, chosen alg and own algs per case, saved after every change (new file first, then rename). Each case has a `changed` time, for merging in stage 8. A damaged file is renamed and kept; a file from a newer version is left alone.
- Pages: `learn_screen.dart` (next case, steps) > `step_screen.dart` (cases in groups, selecting) > `case_screen.dart` (tip, status, algs, editor).
- Open inner pages with `pushPage` and put controls that must stay in view in `PageColumn.bottom`, so messages (`showNote`) float above them. Anything that changes many cases or deletes something gets an Undo.
- The move-by-move player is part of stage 6 ("After each case").

## Design rules
- Idea: the interface is the dark mat, the cube is the only coloured thing on it. `test/ui/theme_test.dart` fails if an interface colour gets bright, text gets smaller than 13 or contrast gets too low.
- All colours, sizes and spacing are in `lib/ui/theme.dart`; shared parts in `lib/ui/components.dart`; cube pictures in `lib/ui/case_picture.dart`. See everything at once with `flutter run -t tool/design_sheet.dart`.
- The greyed indigo accent is only for the one main button, progress bars and small marks. Errors are muted rose.
- Status is told by shape plus a word, not colour: New = empty ring, Learning = half-filled, Learned = tick.
- One left-aligned column, 720 wide at most; reading text 480. Tabs at the side from 600 px, at the bottom below that. Targets 48 px or more. No decorative motion, no small labels above headings, no cards inside cards.
- Inner pages open inside the tab (the tabs stay visible) using `PageColumn`, which adds the back button.
- Keyboard: Ctrl/Cmd + 1 to 4 switch tabs; plain digits stay free for Recognition mode. Tabs remember the page you were on; choosing the open tab again goes back to its first page. `lib/ui/shell.dart` skips pages without controls when pressing Tab (`ExcludeFocusTraversal`): when a tab is built, include it there.
- Screenshots: copy the project to a temp folder, `flutter create --platforms=web .`, `flutter build web --no-web-resources-cdn`, then Playwright at 1280x800 and 390x844. No `web/` folder in the repo.

## Stages
- [x] 1. Scaffold + repo
- [x] 2. Simulator + tests (lib/core/cube, test/core). CI workflow added early (analyze + test on every push)
- [x] 3. Alg data + checks (assets/algs.json, lib/data, test/data)
- [x] 4. Design system + app shell (lib/ui). The check result and broken algs are under Settings > Algorithm check. Wait for the user's OK on the look before stage 5
- [x] 5. Learn tab (also: F2L picture, 2-look sets, tips). Wait for the user's OK before stage 6
- [ ] 6. Practice modes
- [ ] 7. Stats
- [ ] 8. Settings + sync
- [ ] 9. Packaging
- [ ] 10. GitHub Actions + first release

After each stage: say what was built, what to test and how; screenshots (UI stages) + critique; commit and push.

## Original prompt

Build a speedcubing algorithm trainer as a REAL native app (not a web page, not something that opens in a browser), using Flutter (Dart). One codebase for Windows, Linux and, later, iOS. Build the PC versions first. Do not start iOS until I ask, but keep everything iOS-compatible now.

### Already set up
Flutter 3.50.3 / Dart 3.14.3 at ~/dev/flutter, on PATH in fish and zsh (login shell fish). Analytics off. Linux build tools installed (cmake, ninja, clang, pkgconf, gtk3, xz, fuse2); GitHub CLI logged in. If a build fails, tell the exact package to install. Plugins/MCPs: Context7, Playwright, Frontend Design, Impeccable, UI UX Pro Max, Taste, Figma. OK to use /mnt/media/CubeTrainer/ for progress.json. Figma: no link, design without it.

### Project details
Folder ~/dev/cube-trainer. GitHub user nw56230-sudo, public repo cube-trainer (create with gh). Default progress file Linux: /mnt/media/CubeTrainer/progress.json (create folder if missing). Windows: ask on first launch (same drive, different letter); remember it.

### Tools to use
- Context7: look up CURRENT Flutter, Dart and package docs before using any API/package. Never guess an API. Target Flutter 3.50.3.
- UI UX Pro Max: design system (colours, type scale, spacing, components) for Flutter desktop + mobile.
- Taste, Impeccable, Frontend Design: apply their principles and critique checklists to Flutter widgets; don't generate web code.
- Playwright: visual checks via a TEST-ONLY `flutter build web` (never shipped); click through each screen, screenshots at desktop and phone sizes, fix layout problems. If MCP isn't connected, run Playwright through npx.

### Platforms
Windows 10 and Linux (CachyOS, Arch-based) dual-boot PC; both builds work and look the same. Windows: portable build (folder with .exe) plus optional installer. Linux: AppImage (no install) plus a .desktop file so it appears in the app menu. iOS later: unsigned .ipa built by GitHub Actions on a macOS runner, sideloaded with AltStore/Sideloadly. Avoid packages that don't support iOS (check with Context7).

### Shared progress between Windows and Linux
progress.json lives on the shared NTFS drive. Path changeable in Settings and remembered separately per OS. Write safely (temp file, then rename), keep the last 5 backups. If the file changed since loaded (e.g. from the other OS), reload it; never overwrite newer progress. If the drive is read-only (Windows Fast Startup) or missing, show a clear message explaining why and how to fix it, keep progress in a local fallback file until the drive is back, then merge.

### GitHub
Clean public repo: sensible folder layout, Flutter .gitignore, README.md with screenshots (taken with Playwright), LICENSE (MIT), CHANGELOG.md. Actions: (1) every push: tests + `flutter analyze`; (2) on a version tag (v1.0.0): build Windows and Linux (later iOS) and attach to a GitHub Release. Explain git as you go: what each command does and why. When I need to type something myself, say which app (Konsole on CachyOS, PowerShell on Windows).

### Who it's for
A 3x3 solver averaging ~20 seconds who uses 2-look OLL/PLL and wants to learn full PLL (21 cases), full OLL (57) and better F2L (41 cases). They have ADHD: short sessions, uncluttered screen, quick visible wins. Teach as well as drill: each case shows a one-line "how to recognise it" tip.

### Accuracy (most important)
Write a 3x3 cube simulator in Dart with unit tests. Use it to: (1) verify every algorithm (in tests AND at startup): applying the inverse to a solved cube and then the alg must restore it, and OLL/PLL algs must leave F2L untouched. Show failures in a visible "broken algs" list. (2) Draw every case picture from the simulator (top view plus side stickers for OLL/PLL, a 3D-style view for F2L). No hand-drawn images. Use standard notation (R U R' U2, x/y/z, M, r, f, etc.) and parse it robustly. Ship well-known, commonly used algs (J Perm / SpeedCubeDB style): 1 main alg plus 1-2 alternates per case, stored in a data file, not hard-coded in the UI.

### Learning path
1) Finish 2-look OLL/PLL if not known. 2) Full PLL, easiest wins first: U, A, H, Z, T, J, then the rest. 3) F2L: all 41 cases plus good habits. 4) Full OLL, grouped by shape (dots, lines, Ls, Ps, Ws, etc.). Each case has a status (New / Learning / Learned) that changes with one click. Every group has select all / deselect all.

### Practice modes
- Recognition: show a case picture, pick its name from 4 options, instant feedback.
- Execution: show a scramble that sets up the case. Hold space (or touch) to start; ANY key, click or touch stops the timer. Record time per case.
- Chained F2L: scramble with the cross solved where I solve 2-4 pairs in a row, to train look-ahead.
- Angles and colours: random AUF pre-turns, and an optional colour-neutral mode (random cross colour).
- F2L focus mode: grey out every sticker except the target pair.

### Spaced repetition
Missed or slow cases come back sooner; easy ones later. Each session builds itself from due cases plus the weakest cases. Default session 10 cases (~5 minutes), changeable.

### After each case
Keep the previous case on screen (picture, alg used, alternates, my time) until the next case starts. "Show me move by move" button that animates the alg on the simulator.

### Custom algs
Edit any case's alg or add my own. The simulator checks it before saving; if it doesn't solve the case, say so clearly.

### Stats (always one click away)
Per case: average, best, success rate, last practised. Per set: % learned with progress bar. "Weakest 5" list with a "drill these" button. Daily streak and total cases practised.

### Motivation
Small, adult wins: "+1 learned", streaks, progress bars filling up. No ads, accounts or sign-up. Works fully offline.

### Design
Clean and modern, dark and light theme, using the design system chosen with UI UX Pro Max. Big click and touch targets. One main action per screen. Tabs: Learn, Practise, Stats, Settings. Resizable window that also works at phone size, ready for iOS. Keyboard shortcuts on PC.

### Settings
Progress file location, session length, inspection on/off, hide timer while solving, sticker colours, show/hide tips, reset progress (with in-app confirmation), export/import progress.

### How to work
1) Short plan first (folder layout, packages checked with Context7, design system, GitHub Actions) and wait for OK. [DONE, approved]
2) Build in stages: scaffold + repo, simulator and tests, alg data and checks, design system and app shell, Learn tab, Practise modes, Stats, Settings and sync, packaging, GitHub Actions and first release.
3) After each UI stage, Playwright screenshots (desktop and phone sizes), critique with Impeccable/Taste rules, fix the top issues.
4) After each stage, tell me in plain words what you built, what to test and exactly how, then commit and push with a clear message.
5) Keep a PLAN.md in the repo with this prompt and stage progress.

### Done means
All 21 PLL, 57 OLL and 41 F2L cases present and every alg passes the simulator tests. A tagged GitHub release has a working Windows build and a working Linux AppImage. Progress made on Windows shows up on CachyOS and the reverse. Screenshots of every screen pass a design critique with no major issues. The codebase builds for iOS later without a rewrite.
