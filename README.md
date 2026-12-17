# Cube Trainer

A native speedcubing algorithm trainer for 3x3: full PLL (21), OLL (57) and F2L (41).
Built with Flutter for Windows and Linux (iOS later). Offline, no accounts, no ads.

Status: early development. See [PLAN.md](PLAN.md).

## Where the algorithms come from

Every alg is copied word for word from one of these pages. The data file,
[assets/algs.json](assets/algs.json), stores the page for each alg.

| Site | Page | Algs |
|---|---|---|
| J Perm | [PLL Algorithms](https://jperm.net/algs/pll) | 36 |
| J Perm | [OLL Algorithms](https://jperm.net/algs/oll) | 75 |
| J Perm | [2-Look OLL](https://jperm.net/algs/2look/oll) | 6 |
| J Perm | [2-Look PLL](https://jperm.net/algs/2look/pll) | 2 |
| J Perm | [Best F2L Algorithms (PDF)](https://drive.google.com/file/d/1nzAXYUWZJ6H2wIOXaHdWXep3W57tArbR/view), linked from [his F2L page](https://jperm.net/3x3/cfop/f2l) | 69 |
| J Perm | [One-Handed PLL](https://jperm.net/algs/oh/pll) | 1 |
| J Perm | [One-Handed OLL](https://jperm.net/algs/oh/oll) | 3 |
| CubeSkills | [PLL Algorithms (PDF)](https://www.cubeskills.com/uploads/pdf/tutorials/pll-algorithms.pdf) | 16 |
| CubeSkills | [OLL Algorithms (PDF)](https://www.cubeskills.com/uploads/pdf/tutorials/oll-algorithms.pdf) | 32 |
| CubeSkills | [F2L Algorithms (PDF)](https://www.cubeskills.com/uploads/pdf/tutorials/f2l.pdf) | 29 |
| CubeSkills | [One-Handed OLL Algorithms (PDF)](https://www.cubeskills.com/uploads/pdf/tutorials/onehanded-oll-algorithms.pdf) | 5 |

The main alg of each case is the first one J Perm lists that passes the checks.
One-handed pages are only used when the two-handed ones have no second alg.

## How they are checked

Each alg runs on the built-in cube simulator, in the unit tests and every time
the app starts. It has to solve the case shown in CubeSkills' picture of that
case, without disturbing anything else. The tests also check that:

- the cases are exactly the 21 PLL, 57 OLL and 41 F2L that a real cube can
  show, with no duplicates, plus the 5 extra ones of 2-look OLL and PLL
- every alternate solves the same case as its main alg
- every name matches a second, separate picture of that case
- one wrong, missing or swapped move in any alg is noticed

An alg that fails is never corrected or used. It goes on the
"Broken algs" list under Settings > Algorithm check.

## Known gaps

- 2 broken algs, both in J Perm's F2L sheet (the first two "both in slot"
  cases). As printed they solve the back-left slot instead of the front-right
  one. Both cases have other algs that work.
- 25 cases have a main alg but no different second alg on these pages: T;
  OLL 6, 7, 16, 22, 28, 33, 35, 38, 40, 41, 45, 46, 48, 57; 7 F2L cases; and
  Dot Shape, Headlights and Diagonal in 2-look.

## Run it from source

With [Flutter](https://docs.flutter.dev/get-started) 3.50 or newer:

```
flutter pub get
flutter test
flutter run -d linux     # on Windows: flutter run -d windows
```

License: MIT

## Font

[Inter](https://rsms.me/inter/) by The Inter Project Authors, under the
[SIL Open Font License](assets/fonts/Inter-LICENSE.txt).
