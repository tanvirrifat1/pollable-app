import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'bottom_nav_controller.dart';
import 'custom_bottom_navigation_bar.dart';

/// Keeps the app's bottom panel on a screen pushed above the tab shell
/// (another user's profile, followers, following), at any depth.
///
/// Tapping an item drops every pushed screen and opens that tab; the screen's
/// own back arrow keeps working as before.
class InnerNavFrame extends StatelessWidget {
  final Widget child;

  const InnerNavFrame({super.key, required this.child});

  // How far the centre button sticks out above the bar.
  static const double _fabOverhang = 28;

  void _openTab(BuildContext context, BottomNavController nav, int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    nav.changeIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    // No tab shell to return to.
    if (!Get.isRegistered<BottomNavController>()) return child;
    final nav = Get.find<BottomNavController>();

    return Scaffold(
      // Stop the content above the centre button so nothing is hidden by it.
      body: Padding(
        padding: const EdgeInsets.only(bottom: _fabOverhang),
        child: child,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: BottomNavFab(
        onPressed: () => _openTab(context, nav, 2),
      ),
      bottomNavigationBar: CustomBottomNavigationBar(
        selectedIndex: nav.selectedIndex.value,
        onTap: (index) => _openTab(context, nav, index),
      ),
    );
  }
}
