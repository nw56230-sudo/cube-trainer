# Changelog

All notable changes to this project are documented here.
Format based on [Keep a Changelog](https://keepachangelog.com/).

## [Unreleased]
### Added
- Project scaffold (Flutter, Windows + Linux + iOS targets).
- 3x3 cube simulator (geometry-derived moves, all standard notation), notation parser, solved-state checks, unit tests.
- GitHub Actions CI: `flutter analyze` + `flutter test` on every push.
- Algorithm data for all 119 cases (21 PLL, 57 OLL, 41 F2L): 266 algs from J Perm and CubeSkills, each with its source page.
- Every alg is checked on the simulator at startup. Settings > Algorithm check shows the result, the broken algs and all cases.
- Unit tests for the data: completeness, duplicates, alternates, names, sources and single-move typos.
- App shell with four tabs (Learn, Practise, Stats, Settings): at the side of a wide window, at the bottom of a narrow one. Ctrl+1 to Ctrl+4 switch tabs.
- Dark, calm design in which only the cube stickers are bright, with the Inter font built in.
- Cube pictures for PLL and OLL, drawn by the simulator.
