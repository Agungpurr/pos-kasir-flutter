import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'customer_kiosk_screen.dart';
import 'customer_order_history_screen.dart';
import '../profile/user_profile_screen.dart';

class CustomerKioskMainScreen extends StatefulWidget {
  const CustomerKioskMainScreen({super.key});

  @override
  State<CustomerKioskMainScreen> createState() => _CustomerKioskMainScreenState();
}

class _CustomerKioskMainScreenState extends State<CustomerKioskMainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    CustomerKioskScreen(),
    CustomerOrderHistoryScreen(),
    UserProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        indicatorColor: AppColors.primary.withValues(alpha: 0.2),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded, color: AppColors.primary),
            label: 'Belanja',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: AppColors.primary),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
