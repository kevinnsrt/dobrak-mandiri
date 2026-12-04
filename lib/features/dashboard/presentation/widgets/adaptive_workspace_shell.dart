import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/widgets/stelliform_logo.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/widgets/dashboard_profile_menu.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/widgets/theme_toggle_button.dart';
import 'package:flutter/material.dart';

/// Definisi satu tab tujuan pada ruang kerja berbasis peran.
class WorkspaceDestination {
  const WorkspaceDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.body,
    this.pageTitle,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget body;
  final String? pageTitle;
}

/// Shell navigasi persisten adaptif (`NavigationBar` pada layar sempit, `NavigationRail` pada tablet/landscape).
class AdaptiveWorkspaceShell extends StatefulWidget {
  const AdaptiveWorkspaceShell({
    super.key,
    required this.brandTitle,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.actions = const [],
  });

  final String brandTitle;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<WorkspaceDestination> destinations;
  final List<Widget> actions;

  @override
  State<AdaptiveWorkspaceShell> createState() => _AdaptiveWorkspaceShellState();
}

class _AdaptiveWorkspaceShellState extends State<AdaptiveWorkspaceShell> {
  late final Set<int> _activatedIndices = {widget.selectedIndex};

  @override
  void didUpdateWidget(covariant AdaptiveWorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _activatedIndices.add(widget.selectedIndex);
  }

  Widget _buildTabStack() {
    return IndexedStack(
      index: widget.selectedIndex,
      children: [
        for (var i = 0; i < widget.destinations.length; i++)
          _activatedIndices.contains(i)
              ? widget.destinations[i].body
              : const SizedBox.shrink(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final activeDest = widget.destinations[widget.selectedIndex];
    final currentTitle = activeDest.pageTitle ?? widget.brandTitle;
    final scaled14 = MediaQuery.textScalerOf(context).scale(14);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 720 ||
            (constraints.maxWidth >= 560 && constraints.maxHeight < 440);
        final isExtendedRail =
            constraints.maxWidth >= 1080 && scaled14 < 20;

        if (useRail) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: c.cardBg,
                      border: Border(right: BorderSide(color: c.hairline)),
                    ),
                    child: LayoutBuilder(
                      builder: (railCtx, railConstraints) {
                        return SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: railConstraints.maxHeight,
                            ),
                            child: IntrinsicHeight(
                              child: NavigationRail(
                                selectedIndex: widget.selectedIndex,
                                onDestinationSelected:
                                    widget.onDestinationSelected,
                                extended: isExtendedRail,
                                labelType: isExtendedRail
                                    ? NavigationRailLabelType.none
                                    : NavigationRailLabelType.all,
                                minWidth: 76,
                                leading: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    12,
                                    12,
                                    8,
                                  ),
                                  child: isExtendedRail
                                      ? ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 224,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const StelliformLogo(
                                                size: 34,
                                                semanticLabel:
                                                    'Logo STELLIFORM PT Dobrak Mandiri',
                                              ),
                                              const SizedBox(width: 10),
                                              Flexible(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      AppConstants.companyName,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: c.brandText,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      widget.brandTitle,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: c.ink,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : const StelliformLogo(
                                          size: 34,
                                          semanticLabel:
                                              'Logo STELLIFORM PT Dobrak Mandiri',
                                        ),
                                ),
                                destinations: widget.destinations
                                    .map(
                                      (d) => NavigationRailDestination(
                                        icon: Icon(d.icon),
                                        selectedIcon: Icon(d.selectedIcon),
                                        label: Text(d.label),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: c.cardBg,
                            border: Border(
                              bottom: BorderSide(color: c.hairline),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppConstants.companyName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: c.mutedInk,
                                      ),
                                    ),
                                    Text(
                                      currentTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: c.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...widget.actions,
                              const ThemeToggleButton(),
                              const DashboardProfileMenu(),
                            ],
                          ),
                        ),
                        Expanded(child: _buildTabStack()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.companyName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.mutedInk,
                  ),
                ),
                Text(
                  currentTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ],
            ),
            actions: [
              ...widget.actions,
              const ThemeToggleButton(),
              const DashboardProfileMenu(),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: _buildTabStack(),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.hairline)),
            ),
            child: NavigationBar(
              selectedIndex: widget.selectedIndex,
              onDestinationSelected: widget.onDestinationSelected,
              labelBehavior: scaled14 >= 20
                  ? NavigationDestinationLabelBehavior.onlyShowSelected
                  : NavigationDestinationLabelBehavior.alwaysShow,
              destinations: widget.destinations
                  .map(
                    (d) => NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      },
    );
  }
}
