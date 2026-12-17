import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/progress.dart';
import 'theme.dart';

/// One scrolling column, centred and never too wide to read. A page opened
/// from another one gets a back button in front of its title.
class PageColumn extends StatelessWidget {
  const PageColumn({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
  });

  final String title;
  final List<Widget> children;

  /// Controls that stay in view, see [BottomPanel].
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: bottom,
    body: LayoutBuilder(
      builder: (context, window) => ListView(
        // A page that turns into another one starts at the top again.
        key: ValueKey(title),
        padding: EdgeInsets.symmetric(
          horizontal: max(Gap.m, (window.maxWidth - contentWidth) / 2),
          vertical: window.maxWidth < 600 ? Gap.l : Gap.xl,
        ),
        children: [
          Row(
            spacing: Gap.s,
            children: [
              if (Navigator.canPop(context)) const BackButton(),
              Expanded(
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    title,
                    key: const ValueKey('page title'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.l),
          ...children,
        ],
      ),
    ),
  );
}

/// Opens [page] inside the tab. It shows its own messages, so they float above
/// its [PageColumn.bottom].
void pushPage(BuildContext context, Widget page) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => ScaffoldMessenger(child: page)));

/// A picture with text next to it, or below it where that is too narrow.
class PictureAndText extends StatelessWidget {
  const PictureAndText({
    super.key,
    required this.picture,
    required this.children,
  });

  final Widget picture;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
      return area.maxWidth < 560
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Gap.m,
              children: [picture, text],
            )
          : Row(
              spacing: Gap.l,
              children: [
                picture,
                Expanded(child: text),
              ],
            );
    },
  );
}

/// Controls that stay at the bottom of a page, in line with its column.
class BottomPanel extends StatelessWidget {
  const BottomPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLowest,
    child: Center(
      heightFactor: 1,
      child: Container(
        width: contentWidth + 2 * Gap.m,
        padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 12),
        child: child,
      ),
    ),
  );
}

/// Text to read, kept to a comfortable line length.
class ReadingText extends StatelessWidget {
  const ReadingText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Text(text),
    ),
  );
}

/// Told apart by shape, so no bright colours are needed.
extension StatusIcon on CaseStatus {
  IconData get icon => switch (this) {
    CaseStatus.fresh => Icons.circle_outlined,
    CaseStatus.learning => Icons.contrast,
    CaseStatus.learned => Icons.check_circle,
  };
}

class StatusMark extends StatelessWidget {
  const StatusMark(this.status, {super.key});

  final CaseStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = status == CaseStatus.fresh
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurface;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(status.icon, size: 16, color: color),
        Flexible(
          child: Text(
            status.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// A case on a step page. The upper part opens it, the lower part changes its
/// status. While cases are being selected, all of it selects.
class CaseTile extends StatelessWidget {
  const CaseTile({
    super.key,
    required this.picture,
    required this.name,
    required this.title,
    required this.status,
    required this.onOpen,
    required this.onStatus,
    required this.onSelect,
    this.selected,
  });

  final Widget picture;

  /// Short, because the group above it says the rest.
  final String name;

  /// The full name, for screen readers.
  final String title;

  final CaseStatus status;
  final VoidCallback onOpen;
  final VoidCallback onStatus;
  final VoidCallback onSelect;

  /// Null when no cases are being selected.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selecting = selected != null;
    final top = Padding(
      padding: const EdgeInsets.fromLTRB(Gap.s, Gap.m, Gap.s, Gap.xs),
      child: Column(
        children: [
          ExcludeSemantics(child: picture),
          const SizedBox(height: Gap.s),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
    final bottom = SizedBox(
      height: 48,
      width: double.infinity,
      child: Center(child: StatusMark(status)),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: selected ?? false ? theme.colorScheme.secondaryContainer : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: selected ?? false
            ? BorderSide(color: theme.colorScheme.onSurface, width: 2)
            : BorderSide.none,
      ),
      child: selecting
          ? Semantics(
              checked: selected,
              label: '$title, ${status.label}',
              excludeSemantics: true,
              onTap: onSelect,
              child: InkWell(
                onTap: onSelect,
                child: Column(children: [top, bottom]),
              ),
            )
          : Column(
              children: [
                Semantics(
                  button: true,
                  label: title,
                  excludeSemantics: true,
                  onTap: onOpen,
                  child: InkWell(
                    onTap: onOpen,
                    onLongPress: onSelect,
                    child: top,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Status of $title: ${status.label}',
                  excludeSemantics: true,
                  onTap: onStatus,
                  child: InkWell(onTap: onStatus, child: bottom),
                ),
              ],
            ),
    );
  }
}

/// A short message at the bottom that goes away by itself.
void showNote(BuildContext context, String text, {VoidCallback? undo}) {
  final wide = MediaQuery.sizeOf(context).width >= 600;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        width: wide ? 340 : null,
        persist: false,
        duration: Duration(seconds: undo == null ? 3 : 6),
        action: undo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: undo),
      ),
    );
}

class LearnedBar extends StatelessWidget {
  const LearnedBar({
    super.key,
    required this.name,
    required this.learned,
    required this.total,
  });

  final String name;
  final int learned;
  final int total;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: total == 0 ? 0 : learned / total,
    minHeight: 8,
    borderRadius: BorderRadius.circular(4),
    semanticsLabel: name,
  );
}

/// How much of a set is learned.
class SetProgress extends StatelessWidget {
  const SetProgress({
    super.key,
    required this.name,
    required this.learned,
    required this.total,
  });

  final String name;
  final int learned;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Gap.s,
      children: [
        LearnedBar(name: name, learned: learned, total: total),
        Text('$learned of $total learned', style: text.bodySmall),
      ],
    );
  }
}
