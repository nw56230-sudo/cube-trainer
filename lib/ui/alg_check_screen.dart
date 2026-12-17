import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import '../data/alg_library.dart';

/// Result of the startup check: what passed, what is broken, and every case
/// with its algs and where they came from.
class AlgCheckScreen extends StatelessWidget {
  const AlgCheckScreen({super.key, required this.library});

  final AlgLibrary library;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, window) => ListView(
            padding: EdgeInsets.symmetric(
              horizontal: max(16, (window.maxWidth - 760) / 2),
              vertical: 24,
            ),
            children: [
              _Summary(library),
              const SizedBox(height: 24),
              _BrokenAlgs(library.broken),
              const SizedBox(height: 8),
              for (final set in AlgSet.values)
                _SetCard(set, [...library.cases.where((c) => c.set == set)]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.library);

  final AlgLibrary library;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = library.cases.length;
    final ready = library.cases.where((c) => c.algs.isNotEmpty).length;
    final passed = library.cases.fold(0, (sum, c) => sum + c.algs.length);
    final good = ready == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cube Trainer', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Row(
          spacing: 12,
          children: [
            Icon(
              good ? Icons.verified : Icons.error_outline,
              size: 32,
              color: good ? theme.colorScheme.primary : theme.colorScheme.error,
            ),
            Expanded(
              child: Text(
                '$ready of $total cases ready',
                style: theme.textTheme.headlineMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('$passed algs passed the simulator check'),
      ],
    );
  }
}

class _BrokenAlgs extends StatelessWidget {
  const _BrokenAlgs(this.broken);

  final List<(AlgCase, CaseAlg)> broken;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              broken.isEmpty
                  ? 'No broken algs'
                  : 'Broken algs (${broken.length})',
              style: text.titleLarge,
            ),
            if (broken.isNotEmpty)
              const Text('Kept as printed, never used in lessons or drills.'),
            for (final (c, alg) in broken)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${c.set.label}: ${c.name}', style: text.titleSmall),
                  _Alg(alg),
                  Text(alg.reason!),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SetCard extends StatelessWidget {
  const _SetCard(this.set, this.cases);

  final AlgSet set;
  final List<AlgCase> cases;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(set.label),
        subtitle: Text('${cases.length} cases'),
        shape: const Border(), // no divider lines when open
        expandedAlignment: Alignment.centerLeft,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [for (final c in cases) _Case(c)],
      ),
    );
  }
}

class _Case extends StatelessWidget {
  const _Case(this.algCase);

  final AlgCase algCase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(algCase.name, style: theme.textTheme.titleLarge),
          Text(algCase.group, style: muted),
          for (final (i, alg) in algCase.algs.indexed) _Alg(alg, main: i == 0),
          if (algCase.algs.length == 1)
            Text('No different alg on the trusted sites', style: muted),
        ],
      ),
    );
  }
}

class _Alg extends StatelessWidget {
  const _Alg(this.alg, {this.main = false});

  final CaseAlg alg;
  final bool main;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            alg.text,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: main ? FontWeight.w700 : null,
            ),
          ),
          Text(
            '${alg.source.site}, ${alg.source.title}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
