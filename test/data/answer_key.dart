/// What every case name means, for checking `assets/algs.json`.
///
/// These come from different pictures than the patterns in that file (which
/// were read from the CubeSkills two-handed sheets), so a wrong label in either
/// one shows up as a mismatch.
library;

/// Where each piece goes. From the arrows on jperm.net/algs/pll, except the
/// G perms: J Perm draws no arrows for those, so they are from the pictures in
/// CubeSkills' one-handed PLL sheet.
const pllKey = {
  'Ua': 'UL>UF>UR',
  'Ub': 'UL>UR>UF',
  'Aa': 'UBL>UBR>UFL',
  'Ab': 'UBL>UFL>UFR',
  'H': 'UB<>UF UL<>UR',
  'Z': 'UB<>UR UL<>UF',
  'T': 'UBR<>UFR UL<>UR',
  'Ja': 'UBR<>UFR UB<>UR',
  'Jb': 'UBR<>UFR UR<>UF',
  'E': 'UBL<>UFL UBR<>UFR',
  'F': 'UBR<>UFR UB<>UF',
  'Ra': 'UBR<>UFR UB<>UL',
  'Rb': 'UBR<>UFR UL<>UF',
  'Y': 'UBL<>UFR UB<>UL',
  'V': 'UBL<>UFR UB<>UR',
  'Na': 'UBR<>UFL UL<>UR',
  'Nb': 'UBL<>UFR UL<>UR',
  'Ga': 'UFL>UBL>UBR UR>UB>UL',
  'Gb': 'UFL>UBR>UBL UR>UL>UB',
  'Gc': 'UFL>UBL>UBR UR>UB>UF',
  'Gd': 'UFL>UBL>UBR UF>UB>UL',
};

/// The case from above with its side stickers, back row first, for OLL 1 to 57.
/// From the pictures in CubeSkills' one-handed OLL sheet.
const ollKey = [
  '..Y.. Y...Y Y.Y.Y Y...Y ..Y..', // 1
  '..YY. Y.... Y.Y.Y Y.... ..YY.', // 2
  '.YY.. ....Y Y.Y.Y Y..Y. ..Y..', // 3
  '..Y.. Y..Y. Y.Y.Y ....Y .YY..', // 4
  '.YY.. ....Y Y.YY. Y.YY. .....', // 5
  '..... Y.YY. Y.YY. ....Y .YY..', // 6
  '.Y... ..Y.Y .YY.Y .Y... ..YY.', // 7
  '..YY. .Y... .YY.Y ..Y.Y .Y...', // 8
  '...Y. Y.Y.. .YY.Y ...Y. .YY..', // 9
  '.YY.. ...Y. .YY.Y Y.Y.. ...Y.', // 10
  '.YY.. ....Y Y.YY. .YY.. ...Y.', // 11
  '...Y. .YY.. Y.YY. ....Y .YY..', // 12
  '.YY.. ....Y .YYY. .Y... ..YY.', // 13
  '..YY. Y.... .YYY. ...Y. .YY..', // 14
  '.YY.. ....Y .YYY. Y..Y. ..Y..', // 15
  '..Y.. Y..Y. .YYY. ....Y .YY..', // 16
  '..YY. .Y... Y.Y.Y Y..Y. ..Y..', // 17
  '..Y.. .Y.Y. Y.Y.Y ..... .YYY.', // 18
  '..Y.. .Y.Y. Y.Y.Y Y...Y ..Y..', // 19
  '..Y.. .Y.Y. Y.Y.Y .Y.Y. ..Y..', // 20
  '.Y.Y. ..Y.. .YYY. ..Y.. .Y.Y.', // 21
  '...Y. Y.Y.. .YYY. Y.Y.. ...Y.', // 22
  '..... .YYY. .YYY. ..Y.. .Y.Y.', // 23
  '.Y... ..YY. .YYY. ..YY. .Y...', // 24
  '..... .YY.Y .YYY. ..YY. .Y...', // 25
  '..... Y.YY. .YYY. ..Y.Y .Y...', // 26
  '.Y... ..Y.Y .YYY. .YY.. ...Y.', // 27
  '..... .YYY. .YY.Y .Y.Y. ..Y..', // 28
  '..Y.. .Y.Y. .YY.Y Y.Y.Y .....', // 29
  '...Y. .YY.. Y.YY. .Y... ..YY.', // 30
  '.Y... ..YY. Y.YY. ...Y. .YY..', // 31
  '.YY.. ...Y. Y.YY. ..YY. .Y...', // 32
  '.YY.. ...Y. .YYY. ...Y. .YY..', // 33
  '..Y.. Y...Y .YYY. .Y.Y. ..Y..', // 34
  '..Y.. .Y..Y Y.YY. ..YY. .Y...', // 35
  '..Y.. .Y..Y .YY.Y ..YY. .Y...', // 36
  '..... .YY.Y .YY.Y ...Y. .YY..', // 37
  '.Y... ..YY. .YY.Y .Y..Y ..Y..', // 38
  '.YY.. ...Y. .YYY. .Y..Y ..Y..', // 39
  '..YY. .Y... .YYY. Y..Y. ..Y..', // 40
  '.Y.Y. ..Y.. .YY.Y .Y.Y. ..Y..', // 41
  '..Y.. .Y.Y. .YY.Y ..Y.. .Y.Y.', // 42
  '..Y.. .Y..Y .YY.Y .YY.Y .....', // 43
  '..Y.. Y..Y. Y.YY. Y.YY. .....', // 44
  '..Y.. Y..Y. .YYY. Y..Y. ..Y..', // 45
  '..... .YY.Y Y.Y.Y .YY.Y .....', // 46
  '.Y... ..Y.Y Y.YY. ....Y .YY..', // 47
  '...Y. Y.Y.. .YY.Y Y.... ..YY.', // 48
  '...Y. Y.Y.. Y.YY. Y.... ..YY.', // 49
  '..YY. Y.... Y.YY. Y.Y.. ...Y.', // 50
  '..YY. Y.... .YYY. Y.... ..YY.', // 51
  '.Y... ..Y.Y Y.Y.Y ..Y.Y .Y...', // 52
  '..Y.. Y...Y Y.YY. Y.Y.Y .....', // 53
  '..... Y.Y.Y Y.YY. Y...Y ..Y..', // 54
  '..... Y.Y.Y Y.Y.Y Y.Y.Y .....', // 55
  '..Y.. Y...Y .YYY. Y...Y ..Y..', // 56
  '..Y.. .Y.Y. .YYY. .Y.Y. ..Y..', // 57
];

/// Corner place, side its white sticker is on, edge place, side its front-colour
/// sticker is on. From the pictures in J Perm's F2L sheet.
const f2lKey = {
  'White up 1': ('UFR', 'U', 'UL', 'U'),
  'White up 2': ('UFR', 'U', 'UB', 'B'),
  'White up 3': ('UFR', 'U', 'UB', 'U'),
  'White up 4': ('UFR', 'U', 'UL', 'L'),
  'White up 5': ('UFR', 'U', 'UF', 'U'),
  'White up 6': ('UFR', 'U', 'UR', 'R'),
  'White up 7': ('UFR', 'U', 'UR', 'U'),
  'White up 8': ('UFR', 'U', 'UF', 'F'),
  'Top colours differ 1': ('UFR', 'R', 'UB', 'U'),
  'Top colours differ 2': ('UFR', 'F', 'UL', 'L'),
  'Top colours differ 3': ('UFR', 'R', 'UL', 'U'),
  'Top colours differ 4': ('UFR', 'F', 'UB', 'B'),
  'Top colours differ 5': ('UFR', 'R', 'UF', 'U'),
  'Top colours differ 6': ('UFR', 'F', 'UR', 'R'),
  'Top colours differ 7': ('UFR', 'R', 'UR', 'U'),
  'Top colours differ 8': ('UFR', 'F', 'UF', 'F'),
  'Top colours match 1': ('UFR', 'R', 'UF', 'F'),
  'Top colours match 2': ('UFR', 'F', 'UR', 'U'),
  'Top colours match 3': ('UFR', 'R', 'UB', 'B'),
  'Top colours match 4': ('UFR', 'F', 'UL', 'U'),
  'Top colours match 5': ('UFR', 'F', 'UB', 'U'),
  'Top colours match 6': ('UFR', 'R', 'UL', 'L'),
  'Top colours match 7': ('UFR', 'F', 'UF', 'U'),
  'Top colours match 8': ('UFR', 'R', 'UR', 'R'),
  'Edge in slot 1': ('UFR', 'R', 'FR', 'F'),
  'Edge in slot 2': ('UFR', 'F', 'FR', 'F'),
  'Edge in slot 3': ('UFR', 'R', 'FR', 'R'),
  'Edge in slot 4': ('UFR', 'F', 'FR', 'R'),
  'Edge in slot 5': ('UFR', 'U', 'FR', 'F'),
  'Edge in slot 6': ('UFR', 'U', 'FR', 'R'),
  'Corner in slot 1': ('DFR', 'R', 'UR', 'U'),
  'Corner in slot 2': ('DFR', 'F', 'UF', 'F'),
  'Corner in slot 3': ('DFR', 'F', 'UR', 'U'),
  'Corner in slot 4': ('DFR', 'R', 'UF', 'F'),
  'Corner in slot 5': ('DFR', 'D', 'UR', 'U'),
  'Corner in slot 6': ('DFR', 'D', 'UF', 'F'),
  'Both in slot 1': ('DFR', 'R', 'FR', 'F'),
  'Both in slot 2': ('DFR', 'F', 'FR', 'F'),
  'Both in slot 3': ('DFR', 'R', 'FR', 'R'),
  'Both in slot 4': ('DFR', 'F', 'FR', 'R'),
  'Both in slot 5': ('DFR', 'D', 'FR', 'R'),
};

/// The first looks of 2-look OLL and PLL, from what their names mean: which
/// edges are already right, and which corners trade places.
const ollEdgesKey = {'Dot Shape': '', 'L-Shape': 'UF UR', 'I-Shape': 'UB UF'};
const pllCornersKey = {'Headlights': 'UBL<>UFL', 'Diagonal': 'UFL<>UBR'};

/// J Perm's names for the corner cases of 2-look OLL, each with the alg next to
/// that name on jperm.net/algs/2look/oll.
const nicknameKey = {
  'H': "R U R' U R U' R' U R U2 R'",
  'Pi': "R U2 (R2 U' R2 U' R2) U2 R",
  'U': "R2 D R' U2 R D' R' U2 R'",
  'T': "r U R' U' r' F R F'",
  'L': "F R' F' r U R U' r'",
  'Antisune': "R U2 R' U' R U' R'",
  'Sune': "R U R' U R U2 R'",
};
