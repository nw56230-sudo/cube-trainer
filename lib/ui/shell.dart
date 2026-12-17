import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import '../data/alg_library.dart';
import '../data/progress.dart';
import 'alg_check_screen.dart';
import 'case_picture.dart';
import 'components.dart';
import 'learn_screen.dart';
import 'theme.dart';

enum _Tab {
  learn('Learn', Icons.school_outlined, Icons.school),
  practice('Practice', Icons.timer_outlined, Icons.timer),
  stats('Stats', Icons.bar_chart_outlined, Icons.bar_chart),
  settings('Settings', Icons.settings_outlined, Icons.settings);

  const _Tab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The frame around every screen: four tabs, at the side of a wide window and
/// at the bottom of a narrow one. Ctrl (or Cmd) with 1 to 4 switches tabs.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.library, required this.progress});

  final AlgLibrary library;
  final Progress progress;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var _tab = _Tab.learn;

  /// The tabs opened so far. Each keeps its pages, so you come back to where
  /// you were.
  final _pages = <_Tab, GlobalKey<NavigatorState>>{_Tab.learn: GlobalKey()};

  void _open(int index) {
    final tab = _Tab.values[index];
    if (tab == _tab) {
      _pages[tab]?.currentState?.popUntil((page) => page.isFirst);
    }
    setState(() {
      _tab = tab;
      _pages.putIfAbsent(tab, GlobalKey.new);
    });
  }

  @override
  Widget build(BuildContext context) {
    const keys = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ];
    return CallbackShortcuts(
      bindings: {
        for (final (i, key) in keys.indexed) ...{
          SingleActivator(key, control: true): () => _open(i),
          SingleActivator(key, meta: true): () => _open(i),
        },
      },
      child: Focus(
        // Only here to hear the shortcuts, so the Tab key passes over it.
        autofocus: true,
        skipTraversal: true,
        child: LayoutBuilder(
          builder: (context, window) {
            final wide = window.maxWidth >= 600;
            final theme = Theme.of(context);
            // The selected tab already has a background, so the one with the
            // keyboard focus needs a clearly lighter one.
            final tabTheme = theme.copyWith(
              focusColor: theme.colorScheme.primary.withValues(alpha: .5),
            );
            return Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    if (wide)
                      Theme(
                        data: tabTheme,
                        child: FocusTraversalGroup(
                          child: NavigationRail(
                            minWidth: 96,
                            groupAlignment: -1,
                            labelType: NavigationRailLabelType.all,
                            selectedIndex: _tab.index,
                            onDestinationSelected: _open,
                            destinations: [
                              for (final t in _Tab.values)
                                NavigationRailDestination(
                                  padding: const EdgeInsets.only(top: Gap.m),
                                  icon: Icon(t.icon),
                                  selectedIcon: Icon(t.selectedIcon),
                                  label: Text(t.label),
                                ),
                            ],
                          ),
                        ),
                      ),
                    Expanded(
                      // A page hides everything drawn before it from screen
                      // readers. The container keeps that inside this area, so
                      // the tabs can still be found.
                      child: Semantics(
                        container: true,
                        child: Column(
                          children: [
                            _Problem(widget.progress),
                            Expanded(
                              child: IndexedStack(
                                index: _tab.index,
                                sizing: StackFit.expand,
                                children: [
                                  for (final t in _Tab.values) _area(t),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: wide
                  ? null
                  : Theme(
                      data: tabTheme,
                      child: FocusTraversalGroup(
                        child: NavigationBar(
                          selectedIndex: _tab.index,
                          onDestinationSelected: _open,
                          destinations: [
                            for (final t in _Tab.values)
                              NavigationDestination(
                                icon: Icon(t.icon),
                                selectedIcon: Icon(t.selectedIcon),
                                label: t.label,
                              ),
                          ],
                        ),
                      ),
                    ),
            );
          },
        ),
      ),
    );
  }

  /// The pages of [tab]. Inner pages open in here too, so the tabs stay in
  /// place.
  Widget _area(_Tab tab) {
    final key = _pages[tab];
    if (key == null) return const SizedBox();
    return ExcludeFocus(
      excluding: tab != _tab,
      child: ExcludeFocusTraversal(
        // These have nothing to click yet.
        excluding: tab == _Tab.practice || tab == _Tab.stats,
        child: Navigator(
          key: key,
          // Opening a tab leaves the keyboard focus on the tabs.
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            requestFocus: false,
            builder: (_) => ScaffoldMessenger(child: _page(tab)),
          ),
        ),
      ),
    );
  }

  /// Practice and Stats only say what is coming; they are built next.
  Widget _page(_Tab tab) => switch (tab) {
    _Tab.learn => LearnScreen(
      library: widget.library,
      progress: widget.progress,
    ),
    _Tab.practice => _NotBuiltYet(
      title: tab.label,
      cube: _firstOf(AlgSet.oll),
      set: AlgSet.oll,
      text:
          'Short drills of about five minutes go here. Space starts the '
          'timer, any key stops it.',
    ),
    _Tab.stats => _NotBuiltYet(
      title: tab.label,
      cube: CubeState.solved(),
      text: 'Your times, your streak and your five weakest cases go here.',
    ),
    _Tab.settings => _Settings(widget.library),
  };

  CubeState _firstOf(AlgSet set) =>
      widget.library.cases.where((c) => c.set == set).firstOrNull?.pattern ??
      CubeState.solved();
}

/// Says what is wrong with loading or saving progress, on every page.
class _Problem extends StatelessWidget {
  const _Problem(this.progress);

  final Progress progress;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: progress,
    builder: (context, _) {
      final problem = progress.problem;
      if (problem == null) return const SizedBox();
      final colors = Theme.of(context).colorScheme;
      return Semantics(
        container: true,
        liveRegion: true,
        child: ColoredBox(
          color: colors.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(Gap.m),
            child: Row(
              spacing: 12,
              children: [
                Icon(Icons.error_outline, color: colors.error),
                Expanded(child: Text(problem)),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _NotBuiltYet extends StatelessWidget {
  const _NotBuiltYet({
    required this.title,
    required this.cube,
    required this.text,
    this.set = AlgSet.pll,
  });

  final String title;
  final CubeState cube;
  final String text;
  final AlgSet set;

  @override
  Widget build(BuildContext context) => PageColumn(
    title: title,
    children: [
      const SizedBox(height: Gap.m),
      Align(
        alignment: Alignment.centerLeft,
        child: CasePicture(set, cube, label: 'A cube from above', size: 168),
      ),
      const SizedBox(height: Gap.l),
      ReadingText(text),
    ],
  );
}

class _Settings extends StatelessWidget {
  const _Settings(this.library);

  final AlgLibrary library;

  @override
  Widget build(BuildContext context) {
    final total = library.cases.length;
    final ready = library.cases.where((c) => c.algs.isNotEmpty).length;
    final broken = library.broken.length;
    return PageColumn(
      title: _Tab.settings.label,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            minTileHeight: 72,
            title: const Text('Algorithm check'),
            subtitle: Text(
              '$ready of $total cases ready, $broken broken '
              'alg${broken == 1 ? '' : 's'}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => pushPage(context, AlgCheckScreen(library: library)),
          ),
        ),
      ],
    );
  }
}
