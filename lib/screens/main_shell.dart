import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'admin/admin_dashboard_screen.dart';
import 'admin/admin_products_screen.dart';
import 'admin/admin_users_screen.dart';
import 'buyer/explore_screen.dart';
import 'buyer/home_screen.dart';
import 'buyer/orders_screen.dart';
import 'seller/seller_dashboard_screen.dart';
import 'seller/seller_orders_screen.dart';
import 'seller/seller_products_screen.dart';
import 'shared/chat_list_screen.dart';
import 'shared/profile_screen.dart';

/// Kerangka navigasi bawah sesuai peran: Pembeli, Penjual, atau Administrator.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    late final List<Widget> pages;
    late final List<NavigationDestination> items;

    if (auth.isAdmin) {
      pages = const [
        AdminDashboardScreen(),
        AdminUsersScreen(),
        AdminProductsScreen(),
        ProfileScreen(),
      ];
      items = const [
        NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings),
            label: 'Dashboard'),
        NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Pengguna'),
        NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Moderasi'),
        NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil'),
      ];
    } else if (auth.isSeller) {
      pages = const [
        SellerDashboardScreen(),
        SellerProductsScreen(),
        SellerOrdersScreen(),
        ChatListScreen(),
        ProfileScreen(),
      ];
      items = const [
        NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard'),
        NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produk'),
        NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Pesanan'),
        NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat'),
        NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil'),
      ];
    } else {
      pages = const [
        HomeScreen(),
        ExploreScreen(),
        OrdersScreen(),
        ChatListScreen(),
        ProfileScreen(),
      ];
      items = const [
        NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda'),
        NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Jelajahi'),
        NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Pesanan'),
        NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat'),
        NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil'),
      ];
    }

    final safeIndex = _index >= pages.length ? 0 : _index;

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: items,
      ),
    );
  }
}
