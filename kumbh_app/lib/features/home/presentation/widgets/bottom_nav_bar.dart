import 'package:flutter/material.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onItemSelected;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
  });

  static const Color activeColor = Color(0xFFEA580C);
  static const Color inactiveColor = Color(0xFF6B655F);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFECE7DE), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // 0 - Home
              _NavBarItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: l10n?.home ?? 'Home',
                isSelected: currentIndex == 0,
                onTap: () => onItemSelected(0),
              ),

              // 1 - Explore
              _NavBarItem(
                icon: Icons.search_rounded,
                activeIcon: Icons.search_rounded,
                label: l10n?.explore ?? 'Explore',
                isSelected: currentIndex == 1,
                onTap: () => onItemSelected(1),
              ),

              // 2 - SOS (Center Prominent Circular Button)
              _CenterSosButton(
                isSelected: currentIndex == 2,
                label: l10n?.sos ?? 'SOS',
                onTap: () => onItemSelected(2),
              ),

              // 3 - Map
              _NavBarItem(
                icon: Icons.map_outlined,
                activeIcon: Icons.map,
                label: l10n?.map ?? 'Map',
                isSelected: currentIndex == 3,
                onTap: () => onItemSelected(3),
              ),

              // 4 - More
              _NavBarItem(
                icon: Icons.more_horiz_rounded,
                activeIcon: Icons.more_horiz_rounded,
                label: l10n?.more ?? 'More',
                isSelected: currentIndex == 4,
                onTap: () => onItemSelected(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppBottomNavBar.activeColor : AppBottomNavBar.inactiveColor;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: AppBottomNavBar.activeColor.withValues(alpha: 0.1),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 26,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterSosButton extends StatelessWidget {
  final bool isSelected;
  final String label;
  final VoidCallback onTap;

  const _CenterSosButton({
    required this.isSelected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF95A1E),
                    Color(0xFFE64A19),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE64A19).withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Center(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
