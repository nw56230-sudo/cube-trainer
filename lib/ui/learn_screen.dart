import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import '../data/alg_library.dart';
import '../data/learning_path.dart';
import '../data/progress.dart';
import 'case_picture.dart';
import 'case_screen.dart';
import 'components.dart';
import 'step_screen.dart';
import 'theme.dart';

/// The Learn tab: the next case to learn, and the steps of the learning path.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key, required this.library, required this.progress});

  final AlgLibrary library;
  final Progress progress;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  late final _path = learningPath(widget.library);

  Progress get _progress => widget.progress;

  int _learned(LearningStep step) => step.cases
      .where((c) => _progress.statusOf(c.id) == CaseStatus.learned)
      .length;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _progress,
    builder: (context, _) => PageColumn(
      title: 'Learn',
      children: [
        _next(),
        const SizedBox(height: Gap.xl),
        for (final step in _path)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.s),
            child: _StepRow(
              step,
              learned: _learned(step),
              onOpen: () => pushPage(
                context,
                StepScreen(step: step, progress: _progress),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _next() {
    for (final step in _path) {
      for (final (i, c) in step.cases.indexed) {
        if (_progress.statusOf(c.id) == CaseStatus.learned) continue;
        final twoLook = step == _path.first;
        return _NextCase(
          c,
          _progress.pictureOf(c),
          onOpen: () => pushPage(
            context,
            CaseScreen(step: step, index: i, progress: _progress),
          ),
          onKnown: twoLook && _learned(step) == 0 ? () => _know(step) : null,
        );
      }
    }
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Gap.s,
      children: [
        _Heading('You know every case'),
        ReadingText('Keep them fresh with a few minutes in Practice.'),
      ],
    );
  }

  void _know(LearningStep step) {
    final before = _progress.setStatus([
      for (final c in step.cases) c.id,
    ], CaseStatus.learned);
    showNote(
      context,
      '${step.cases.length} cases set to Learned',
      undo: () => _progress.restore(before),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

class _NextCase extends StatelessWidget {
  const _NextCase(this.c, this.cube, {required this.onOpen, this.onKnown});

  final AlgCase c;
  final CubeState cube;
  final VoidCallback onOpen;

  /// Skips 2-look OLL and PLL. Null when that makes no sense any more.
  final VoidCallback? onKnown;

  @override
  Widget build(BuildContext context) {
    return PictureAndText(
      picture: CasePicture(c.set, cube, label: c.title, size: 168),
      children: [
        _Heading('Next: ${c.title}'),
        const SizedBox(height: Gap.s),
        ReadingText(caseTip(c.set, cube)),
        const SizedBox(height: Gap.m),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            FilledButton(
              onPressed: onOpen,
              child: const Text('Learn this case'),
            ),
            if (onKnown != null)
              OutlinedButton(
                onPressed: onKnown,
                child: const Text('I already know 2-look'),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(this.step, {required this.learned, required this.onOpen});

  final LearningStep step;
  final int learned;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = '$learned of ${step.cases.length}';
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: '${step.title}, $count learned',
        hint: step.about,
        excludeSemantics: true,
        onTap: onOpen,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(Gap.m),
            child: Row(
              spacing: Gap.m,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(step.title, style: theme.textTheme.titleMedium),
                      Text(
                        step.about,
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Gap.s),
                      Row(
                        children: [
                          Expanded(
                            child: LearnedBar(
                              name: step.title,
                              learned: learned,
                              total: step.cases.length,
                            ),
                          ),
                          // All the same width, so the bars are too.
                          SizedBox(
                            width: MediaQuery.textScalerOf(context).scale(64),
                            child: Text(
                              count,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
