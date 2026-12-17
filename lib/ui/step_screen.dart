import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import '../data/alg_library.dart';
import '../data/learning_path.dart';
import '../data/progress.dart';
import 'case_picture.dart';
import 'case_screen.dart';
import 'components.dart';
import 'theme.dart';

/// All cases of one step, in groups. Each has its status, which changes with
/// one click, for one case or for all the selected ones.
class StepScreen extends StatefulWidget {
  const StepScreen({super.key, required this.step, required this.progress});

  final LearningStep step;
  final Progress progress;

  @override
  State<StepScreen> createState() => _StepScreenState();
}

class _StepScreenState extends State<StepScreen> {
  final _selected = <String>{};

  LearningStep get _step => widget.step;
  Progress get _progress => widget.progress;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _progress,
    builder: (context, _) => PageColumn(
      title: _step.title,
      bottom: _selected.isEmpty
          ? null
          : _SelectionBar(
              count: _selected.length,
              onStatus: _setSelected,
              onClose: () => setState(_selected.clear),
            ),
      children: [
        SetProgress(
          name: _step.title,
          learned: _step.cases
              .where((c) => _progress.statusOf(c.id) == CaseStatus.learned)
              .length,
          total: _step.cases.length,
        ),
        if (_step.habits.isNotEmpty) ...[
          const SizedBox(height: Gap.l),
          _Habits('Good ${_step.title} habits', _step.habits),
        ],
        for (final group in _step.groups) ...[
          const SizedBox(height: Gap.l),
          _groupHeader(group),
          const SizedBox(height: Gap.s),
          _TileGrid([for (final c in group.cases) _tile(c, group)]),
        ],
      ],
    ),
  );

  Widget _groupHeader(CaseGroup group) {
    final ids = [for (final c in group.cases) c.id];
    final all = _selected.containsAll(ids);
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(
              group.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          TextButton(
            onPressed: () => setState(
              () => all ? _selected.removeAll(ids) : _selected.addAll(ids),
            ),
            child: Text(all ? 'Deselect all' : 'Select all'),
          ),
        ],
      ),
    );
  }

  Widget _tile(AlgCase c, CaseGroup group) {
    final status = _progress.statusOf(c.id);
    // F2L names repeat the name of the group.
    final short = c.name.replaceFirst('${group.title} ', '');
    final twoLook = _step.cases.any((other) => other.set == AlgSet.ollEdges);
    return CaseTile(
      picture: CasePicture(c.set, _progress.pictureOf(c), label: c.title),
      name: twoLook ? c.nickname ?? short : short,
      title: c.title,
      status: status,
      selected: _selected.isEmpty ? null : _selected.contains(c.id),
      onOpen: () => pushPage(
        context,
        CaseScreen(
          step: _step,
          index: _step.cases.indexOf(c),
          progress: _progress,
        ),
      ),
      onSelect: () =>
          setState(() => _selected.remove(c.id) ? null : _selected.add(c.id)),
      onStatus: () {
        const all = CaseStatus.values;
        changeStatus(
          context,
          _progress,
          c,
          all[(status.index + 1) % all.length],
        );
      },
    );
  }

  void _setSelected(CaseStatus status) {
    final before = _progress.setStatus(_selected, status);
    final n = _selected.length;
    setState(_selected.clear);
    showNote(
      context,
      '$n case${n == 1 ? '' : 's'} set to ${status.label}',
      undo: () => _progress.restore(before),
    );
  }
}

/// As many columns as fit, all of the same width.
class _TileGrid extends StatelessWidget {
  const _TileGrid(this.tiles);

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      const gap = 12.0, narrowest = 136.0;
      final columns = ((area.maxWidth + gap) / (narrowest + gap)).floor();
      final width = (area.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          // Grouped, so Tab goes from a case to its status, not to the next one.
          for (final t in tiles)
            SizedBox(
              // So rounding can't push the last one down a row.
              width: width - .01,
              child: FocusTraversalGroup(child: t),
            ),
        ],
      );
    },
  );
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.onStatus,
    required this.onClose,
  });

  final int count;
  final void Function(CaseStatus) onStatus;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => BottomPanel(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Gap.m,
      runSpacing: Gap.s,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                '$count selected',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            IconButton(
              onPressed: onClose,
              tooltip: 'Cancel selection',
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            for (final status in CaseStatus.values)
              OutlinedButton(
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
                onPressed: () => onStatus(status),
                child: Text(status.label),
              ),
          ],
        ),
      ],
    ),
  );
}

class _Habits extends StatelessWidget {
  const _Habits(this.title, this.habits);

  final String title;
  final List<String> habits;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      title: Text(title),
      shape: const Border(), // no divider lines when open
      expandedAlignment: Alignment.centerLeft,
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.s),
      children: [
        for (final habit in habits)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.s),
            child: ReadingText(habit),
          ),
      ],
    ),
  );
}
