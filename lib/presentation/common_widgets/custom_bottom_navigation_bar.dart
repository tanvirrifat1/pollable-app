import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../config/colors.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final void Function(int) onTap;

  const CustomBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      color: context.colorScheme.secondaryContainer,
      child: SizedBox(
        height: 60.h,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home_outlined, Icons.home_filled, "Home", context),
            _buildNavItem(1, Icons.search, Icons.search, "Search", context),
            const SizedBox(width: 40),
            _buildNavItem(3, Icons.chat_bubble_outline, Icons.chat_bubble, "Messages", context),
            _buildNavItem(4, Icons.person_2_outlined, Icons.person_2, "Profile", context),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int id,
      IconData icon,
      IconData iconSelected,
      String label,
      BuildContext context,
      ) {
    final bool isActive = selectedIndex == id;

    return InkWell(
      splashColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: context.colorScheme.secondaryContainer,
      onTap: () => onTap(id),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isActive)
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (Rect bounds) {
                return const LinearGradient(
                  colors: [gradientBlue, gradientPurple],
                ).createShader(bounds);
              },
              child: Icon(iconSelected),
            )
          else
            Icon(icon, color: Colors.grey),

          if (isActive)
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (Rect bounds) {
                return const LinearGradient(
                  colors: [gradientBlue, gradientPurple],
                ).createShader(bounds);
              },
              child: Text(
                label,
                style: context.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            Text(
              label,
              style: context.textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
        ],
      ),
    );
  }
}

/// The centre "create poll" button that sits in the bar's notch.
class BottomNavFab extends StatelessWidget {
  final VoidCallback onPressed;

  const BottomNavFab({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [gradientBlue, gradientPurple],
        ),
      ),
      child: FloatingActionButton(
        onPressed: onPressed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(
          Icons.add,
          size: 30,
          color: Colors.white,
        ),
      ),
    );
  }
}
