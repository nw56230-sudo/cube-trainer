import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import '../data/alg_library.dart';
import 'alg_check_screen.dart';
import 'case_picture.dart';
import 'components.dart';
import 'theme.dart';

enum _Tab {
  learn('Learn', Icons.school_outlined, Icons.school),
  practise('Practise', Icons.timer_outlined, Icons.timer),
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
  const AppShell({super.key, required this.library});

  final AlgLibrary library;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var _tab = _Tab.learn;

  void _open(int index) => setState(() => _tab = _Tab.values[index]);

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
                        // Inner pages open in here, so the tabs stay in place.
                        child: ExcludeFocusTraversal(
                          // The other pages have nothing to click yet.
                          excluding: _tab != _Tab.settings,
                          child: Navigator(
                            key: ValueKey(_tab),
                            // Opening a tab leaves the keyboard focus on the tabs.
                            onGenerateRoute: (_) => MaterialPageRoute<void>(
                              requestFocus: false,
                              builder: (_) => _page(),
                            ),
                          ),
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

  /// Learn, Practise and Stats only say what is coming; they are built next.
  Widget _page() => switch (_tab) {
    _Tab.learn => _NotBuiltYet(
      title: _tab.label,
      cube: _firstOf(AlgSet.pll),
      text:
          'Every PLL, OLL and F2L case goes here, with its picture, its algs '
          'and a tip for spotting it.',
    ),
    _Tab.practise => _NotBuiltYet(
      title: _tab.label,
      cube: _firstOf(AlgSet.oll),
      onlyTop: true,
      text:
          'Short drills of about five minutes go here. Space starts the '
          'timer, any key stops it.',
    ),
    _Tab.stats => _NotBuiltYet(
      title: _tab.label,
      cube: CubeState.solved(),
      text: 'Your times, your streak and your five weakest cases go here.',
    ),
    _Tab.settings => _Settings(widget.library),
  };

  CubeState _firstOf(AlgSet set) =>
      widget.library.cases.where((c) => c.set == set).firstOrNull?.pattern ??
      CubeState.solved();
}

class _NotBuiltYet extends StatelessWidget {
  const _NotBuiltYet({
    required this.title,
    required this.cube,
    required this.text,
    this.onlyTop = false,
  });

  final String title;
  final CubeState cube;
  final String text;
  final bool onlyTop;

  @override
  Widget build(BuildContext context) => PageColumn(
    title: title,
    children: [
      const SizedBox(height: Gap.m),
      Align(
        alignment: Alignment.centerLeft,
        child: CasePicture(
          cube,
          label: 'A cube from above',
          size: 168,
          onlyTop: onlyTop,
        ),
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
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AlgCheckScreen(library: library),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
