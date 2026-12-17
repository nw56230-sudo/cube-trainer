import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import '../data/alg_library.dart';
import '../data/learning_path.dart';
import '../data/progress.dart';
import 'case_picture.dart';
import 'components.dart';
import 'theme.dart';

/// Sets the status of one case, with a small cheer for a new one learned.
void changeStatus(
  BuildContext context,
  Progress progress,
  AlgCase c,
  CaseStatus status,
) {
  final before = progress.setStatus([c.id], status);
  if (before.isNotEmpty && status == CaseStatus.learned) {
    showNote(context, '+1 learned: ${c.title}');
  }
}

/// One case: how to recognise it, its status and the algs that solve it.
class CaseScreen extends StatefulWidget {
  const CaseScreen({
    super.key,
    required this.step,
    required this.index,
    required this.progress,
  });

  final LearningStep step;

  /// Which case of [step] to open first.
  final int index;

  final Progress progress;

  @override
  State<CaseScreen> createState() => _CaseScreenState();
}

class _CaseScreenState extends State<CaseScreen> {
  late var _index = widget.index;

  @override
  Widget build(BuildContext context) {
    final cases = widget.step.cases;
    final c = cases[_index];
    return ListenableBuilder(
      listenable: widget.progress,
      builder: (context, _) => PageColumn(
        title: c.title,
        bottom: _walk(cases),
        children: [
          _Recognise(c, widget.progress),
          const SizedBox(height: Gap.l),
          _Algs(c, widget.progress),
        ],
      ),
    );
  }

  /// To the case before and after this one.
  Widget _walk(List<AlgCase> cases) => BottomPanel(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Gap.m,
      runSpacing: Gap.s,
      children: [
        Text(
          '${_index + 1} of ${cases.length}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            OutlinedButton(
              onPressed: _index == 0 ? null : () => setState(() => _index--),
              child: const Text('Previous'),
            ),
            if (_index + 1 < cases.length)
              FilledButton(
                onPressed: () => setState(() => _index++),
                child: Text('Next: ${cases[_index + 1].title}'),
              )
            else
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
          ],
        ),
      ],
    ),
  );
}

class _Recognise extends StatelessWidget {
  const _Recognise(this.c, this.progress);

  final AlgCase c;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final cube = progress.pictureOf(c);
    return PictureAndText(
      picture: CasePicture(c.set, cube, label: c.title, size: 200),
      children: [
        ReadingText(caseTip(c.set, cube)),
        const SizedBox(height: Gap.m),
        SegmentedButton<CaseStatus>(
          showSelectedIcon: false,
          segments: [
            for (final s in CaseStatus.values)
              ButtonSegment(
                value: s,
                icon: Icon(s.icon),
                // Never breaks a word in two on a phone.
                label: FittedBox(fit: BoxFit.scaleDown, child: Text(s.label)),
              ),
          ],
          selected: {progress.statusOf(c.id)},
          onSelectionChanged: (picked) =>
              changeStatus(context, progress, c, picked.single),
        ),
      ],
    );
  }
}

/// The algs to choose from, and a place to add your own.
class _Algs extends StatefulWidget {
  const _Algs(this.c, this.progress);

  final AlgCase c;
  final Progress progress;

  @override
  State<_Algs> createState() => _AlgsState();
}

class _AlgsState extends State<_Algs> {
  bool _editing = false;

  /// What the editor started from, or null for a new alg.
  CaseAlg? _from;

  AlgCase get _case => widget.c;
  Progress get _progress => widget.progress;

  void _edit(CaseAlg? alg) {
    // A message could cover the editor.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    setState(() {
      _editing = true;
      _from = alg;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final algs = _progress.algsOf(_case);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            algs.length == 1 ? 'Alg' : 'Pick the alg you use',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: Gap.s),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: RadioGroup<String>(
            groupValue: _progress.algOf(_case)?.text,
            onChanged: (text) =>
                _progress.choose(_case, algs.firstWhere((a) => a.text == text)),
            child: Column(children: [for (final a in algs) _row(a)]),
          ),
        ),
        const SizedBox(height: Gap.m),
        if (_editing)
          _AlgEditor(
            key: ValueKey(_from),
            c: _case,
            from: _from,
            progress: _progress,
            onClose: () => setState(() => _editing = false),
          )
        else
          OutlinedButton(
            onPressed: () => _edit(null),
            child: const Text('Add your own alg'),
          ),
      ],
    );
  }

  Widget _row(CaseAlg alg) {
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return RadioListTile<String>(
      value: alg.text,
      enabled: !alg.isBroken,
      contentPadding: const EdgeInsets.fromLTRB(Gap.s, Gap.xs, Gap.s, Gap.xs),
      title: Text(alg.text, style: algStyle(context)),
      subtitle: alg.isBroken
          ? Text(
              alg.reason!,
              style: quiet?.copyWith(color: theme.colorScheme.error),
            )
          : Text(_origin(alg), style: quiet),
      secondary: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _edit(alg),
            tooltip: alg.isOwn ? 'Edit' : 'Edit a copy',
            icon: const Icon(Icons.edit_outlined),
          ),
          if (alg.isOwn)
            IconButton(
              onPressed: () {
                final before = _progress.deleteAlg(_case, alg);
                setState(() => _editing = false);
                showNote(
                  context,
                  'Alg deleted',
                  undo: () => _progress.restore(before),
                );
              },
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
    );
  }

  String _origin(CaseAlg alg) => alg.isOwn
      ? alg.source.title
      : alg.source.title.contains('One-Handed')
      ? 'One-handed, ${alg.source.site}'
      : alg.source.site;
}

/// Types in an alg. The simulator checks it on every key, and only an alg that
/// solves the case can be saved.
class _AlgEditor extends StatefulWidget {
  const _AlgEditor({
    super.key,
    required this.c,
    required this.from,
    required this.progress,
    required this.onClose,
  });

  final AlgCase c;
  final CaseAlg? from;
  final Progress progress;
  final VoidCallback onClose;

  @override
  State<_AlgEditor> createState() => _AlgEditorState();
}

class _AlgEditorState extends State<_AlgEditor> {
  late final _text = TextEditingController(text: widget.from?.text);

  // "autofocus" would not take the focus away from the button just used.
  final _focus = FocusNode();

  /// The alg to replace: only your own ones can change.
  CaseAlg? get _old => widget.from?.isOwn ?? false ? widget.from : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final problem = widget.progress.addAlg(
      widget.c,
      _text.text,
      insteadOf: _old,
    );
    if (problem == null) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: _text,
      builder: (context, value, _) {
        final empty = value.text.trim().isEmpty;
        final problem = widget.progress.problemWithAlg(
          widget.c,
          value.text,
          insteadOf: _old,
        );
        final good = problem == null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Gap.m,
          children: [
            TextField(
              controller: _text,
              focusNode: _focus,
              autocorrect: false,
              enableSuggestions: false,
              smartQuotesType: SmartQuotesType.disabled,
              style: algStyle(context),
              // Keeps the answer and the buttons below it in view too.
              scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 160),
              decoration: const InputDecoration(labelText: 'Your alg'),
              onSubmitted: (_) => _save(),
            ),
            if (empty)
              const ReadingText(
                "Write it like R U R' U'. The app checks that it solves this "
                'case.',
              )
            else
              Semantics(
                liveRegion: true,
                child: Row(
                  spacing: Gap.s,
                  children: [
                    Icon(
                      good ? Icons.check_circle : Icons.error_outline,
                      color: good ? colors.onSurface : colors.error,
                    ),
                    Expanded(
                      child: Text(problem ?? 'Solves ${widget.c.title}.'),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: Gap.s,
              runSpacing: Gap.s,
              children: [
                FilledButton(
                  onPressed: good ? _save : null,
                  child: const Text('Save alg'),
                ),
                OutlinedButton(
                  onPressed: widget.onClose,
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
