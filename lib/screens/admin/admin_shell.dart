import 'package:flutter/material.dart';
import 'package:marketplace_app/screens/admin/admin_listings_screen.dart';
import 'package:marketplace_app/screens/admin/admin_overview_screen.dart';
import 'package:marketplace_app/screens/admin/admin_reports_screen.dart';
import 'package:marketplace_app/screens/admin/admin_settings_screen.dart';
import 'package:marketplace_app/screens/admin/admin_users_screen.dart';
import 'package:marketplace_app/widgets/floating_tab_bar.dart';

/// Admin console root: Overview, Listings, Users, Reports, Settings.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  static const _items = [
    NavItem('Overview', Icons.dashboard_outlined, Icons.dashboard),
    NavItem('Listings', Icons.format_list_bulleted, Icons.format_list_bulleted),
    NavItem('Users', Icons.person_outline, Icons.person),
    NavItem('Reports', Icons.flag_outlined, Icons.flag),
    NavItem('Settings', Icons.settings_outlined, Icons.settings),
  ];

  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _tab,
            children: [
              AdminOverviewScreen(onReview: () => setState(() => _tab = 1)),
              const AdminListingsScreen(),
              const AdminUsersScreen(),
              const AdminReportsScreen(),
              const AdminSettingsScreen(),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingTabBar(
              items: _items,
              index: _tab,
              onTap: (i) => setState(() => _tab = i),
            ),
          ),
        ],
      ),
    );
  }
}
