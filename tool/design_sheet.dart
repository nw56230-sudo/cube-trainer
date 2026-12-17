/// Every building block of the design on one page, to look at and compare.
/// Not part of the app. Run it with: flutter run -t tool/design_sheet.dart
library;

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/data/progress.dart';
import 'package:cube_trainer/main.dart';
import 'package:cube_trainer/ui/case_picture.dart';
import 'package:cube_trainer/ui/components.dart';
import 'package:cube_trainer/ui/theme.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final library = await loadAlgs(rootBundle);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: darkTheme(),
      home: Scaffold(body: _Sheet(library)),
    ),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet(this.library);

  final AlgLibrary library;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    Widget tile(String id, CaseStatus status) {
      final c = library.cases.singleWhere((c) => c.id == id);
      return SizedBox(
        width: 168,
        child: CaseTile(
          picture: CasePicture(
            c.set,
            CubeState.solvedBy(c.algs.first.moves),
            label: '${c.set.label} ${c.name}',
          ),
          name: c.name,
          title: c.title,
          status: status,
          onOpen: () {},
          onStatus: () {},
          onSelect: () {},
        ),
      );
    }

    Widget swatch(String name, Color color) => Column(
      spacing: Gap.xs,
      children: [
        Container(
          width: 88,
          height: 48,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.outlineVariant),
          ),
        ),
        Text(name, style: text.bodySmall),
      ],
    );

    return PageColumn(
      title: 'Design sheet',
      children: [
        for (final (heading, content) in <(String, Widget)>[
          (
            'Interface colours',
            Wrap(
              spacing: Gap.m,
              runSpacing: Gap.m,
              children: [
                swatch('Mat', colors.surface),
                swatch('Tabs', colors.surfaceContainerLowest),
                swatch('Card', colors.surfaceContainerLow),
                swatch('Selected', colors.secondaryContainer),
                swatch('Accent', colors.primary),
                swatch('Quiet text', colors.onSurfaceVariant),
                swatch('Error', colors.error),
              ],
            ),
          ),
          (
            'Sticker colours',
            Wrap(
              spacing: Gap.m,
              runSpacing: Gap.m,
              children: [
                swatch('Yellow', stickerColor(Face.u)),
                swatch('White', stickerColor(Face.d)),
                swatch('Green', stickerColor(Face.f)),
                swatch('Blue', stickerColor(Face.b)),
                swatch('Orange', stickerColor(Face.r)),
                swatch('Red', stickerColor(Face.l)),
                swatch('Hidden', hiddenSticker),
              ],
            ),
          ),
          (
            'Cases',
            Wrap(
              spacing: Gap.m,
              runSpacing: Gap.m,
              children: [
                tile('pll-t', CaseStatus.learned),
                tile('pll-ua', CaseStatus.learning),
                tile('pll-ga', CaseStatus.fresh),
                tile('oll-27', CaseStatus.learned),
                tile('oll-45', CaseStatus.learning),
                tile('oll-2', CaseStatus.fresh),
                tile('oll-edges-l', CaseStatus.fresh),
                tile('pll-corners-headlights', CaseStatus.fresh),
                tile('f2l-white-up-1', CaseStatus.fresh),
              ],
            ),
          ),
          ('Progress', const SetProgress(name: 'PLL', learned: 8, total: 21)),
          (
            'Algorithm and timer',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "R U R' U' R' F R2 U' R' U' (R U R') F'",
                  style: algStyle(context),
                ),
                Text('12.48', style: text.displayLarge),
              ],
            ),
          ),
          (
            'Buttons',
            Wrap(
              spacing: Gap.m,
              runSpacing: Gap.m,
              children: [
                FilledButton(
                  onPressed: () {},
                  child: const Text('Start drill'),
                ),
                OutlinedButton(
                  onPressed: () {},
                  child: const Text('Show moves'),
                ),
                const FilledButton(onPressed: null, child: Text('Start drill')),
              ],
            ),
          ),
          (
            'Text',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Page title', style: text.headlineMedium),
                Text('Section', style: text.titleLarge),
                Text('Case name', style: text.titleMedium),
                Text('Normal text, easy to read.', style: text.bodyMedium),
                Text('Small print', style: text.bodySmall),
              ],
            ),
          ),
        ]) ...[
          Text(heading, style: text.titleLarge),
          const SizedBox(height: Gap.m),
          content,
          const SizedBox(height: Gap.xl),
        ],
      ],
    );
  }
}
