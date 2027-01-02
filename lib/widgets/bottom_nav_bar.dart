import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class MonetaBottomNav extends StatelessWidget {
  final int currentIndex; // 0 Beranda, 1 Riwayat, 2 Alokasi, 3 Setelan

  const MonetaBottomNav({super.key, required this.currentIndex});
  

  void _go(int index) {
    final route = _items[index].route;

    if (route == AppRoutes.setelan) {
      Get.toNamed(route);
      return;
    }

    if (currentIndex == 3 && Get.previousRoute == route) {
      Get.back();
      return;
    }

    Get.offNamed(route);
  }

  static const _items = <_NavItem>[
    _NavItem('Beranda', Icons.dashboard_rounded, AppRoutes.dashboard),
    _NavItem('Riwayat', Icons.history_rounded, AppRoutes.riwayat),
    _NavItem('Alokasi', Icons.assignment_rounded, AppRoutes.alokasi),
    _NavItem('Setelan', Icons.settings_rounded, AppRoutes.setelan),
  ];

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      padding: EdgeInsets.zero,
      height: 68,
      child: Row(
        children: [
          _tile(0),
          _tile(1),
          const SizedBox(width: 72), // space buat FAB
          _tile(2),
          _tile(3),
        ],
      ),
    );
  }

  Widget _tile(int index) {
    final item = _items[index];
    final active = index == currentIndex;
    final color = active ? AppColors.brandPrimary : AppColors.textMuted;
    return Expanded(
      child: InkWell(
        onTap: active ? null : () => _go(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: active ? AppColors.brandPrimary : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final String route;
  const _NavItem(this.label, this.icon, this.route);
}

class MonetaFab extends StatelessWidget {
  const MonetaFab({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: FloatingActionButton(
        heroTag: null,
        onPressed: () => Get.toNamed(AppRoutes.pencatatan),
        backgroundColor: AppColors.brandPrimary,
        foregroundColor: AppColors.brandOnPrimary,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }
}