import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// One scrolling column, centred and never too wide to read. A page opened
/// from another one gets a back button in front of its title.
class PageColumn extends StatelessWidget {
  const PageColumn({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: LayoutBuilder(
      builder: (context, window) => ListView(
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

/// How well a case is known.
enum CaseStatus {
  // Told apart by shape, so no bright colours are needed.
  fresh('New', Icons.circle_outlined),
  learning('Learning', Icons.contrast),
  learned('Learned', Icons.check_circle);

  const CaseStatus(this.label, this.icon);

  final String label;
  final IconData icon;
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
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(status.icon, size: 16, color: color),
        Text(
          status.label,
          style: theme.textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

/// A case you can open: its picture, name and status. All of it is clickable.
class CaseTile extends StatelessWidget {
  const CaseTile({
    super.key,
    required this.picture,
    required this.name,
    required this.status,
    required this.onTap,
  });

  final Widget picture;
  final String name;
  final CaseStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Gap.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            picture,
            const SizedBox(height: 12),
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            StatusMark(status),
          ],
        ),
      ),
    ),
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
        Row(
          children: [
            Expanded(child: Text(name, style: text.titleSmall)),
            Text('$learned of $total learned', style: text.bodySmall),
          ],
        ),
        LinearProgressIndicator(
          value: total == 0 ? 0 : learned / total,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
          semanticsLabel: '$name learned',
        ),
      ],
    );
  }
}
