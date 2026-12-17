import 'package:flutter/material.dart';
import 'package:marketplace_app/screens/chats_screen.dart';
import 'package:marketplace_app/screens/home_screen.dart';
import 'package:marketplace_app/screens/profile_screen.dart';
import 'package:marketplace_app/screens/search_screen.dart';
import 'package:marketplace_app/screens/sell_screen.dart';
import 'package:marketplace_app/widgets/floating_tab_bar.dart';

/// Signed-in shopper root: four tab pages plus the floating bar.
/// The centre Sell button opens the full-screen listing form.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _items = [
    NavItem('Home', Icons.home_outlined, Icons.home),
    NavItem('Search', Icons.search, Icons.search),
    NavItem('Sell', Icons.add, Icons.add),
    NavItem('Chats', Icons.chat_bubble_outline, Icons.chat_bubble),
    NavItem('Profile', Icons.person_outline, Icons.person),
  ];
  static const _sellIndex = 2;
  // Bar index -> page index (the Sell button is not a page).
  static const _pageForBar = {0: 0, 1: 1, 3: 2, 4: 3};

  int _bar = 0;

  void _onTab(int i) {
    if (i == _sellIndex) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const SellScreen()));
      return;
    }
    setState(() => _bar = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _pageForBar[_bar] ?? 0,
            children: [
              HomeScreen(onSearchTap: () => setState(() => _bar = 1)),
              const SearchScreen(),
              const ChatsScreen(),
              const ProfileScreen(),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingTabBar(
              items: _items,
              index: _bar,
              onTap: _onTab,
              centerIndex: _sellIndex,
            ),
          ),
        ],
      ),
    );
  }
}
