import 'package:flutter/material.dart';
import 'package:persistent_bottom_nav_bar/persistent_bottom_nav_bar.dart';
import 'package:ticket_app/components/home_owner.dart';
import 'package:ticket_app/components/owner_history.dart';
import 'package:ticket_app/components/owner_profile.dart';


class OwnerScreen extends StatefulWidget {
  const OwnerScreen({super.key});

  @override
  State<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends State<OwnerScreen> {
  final PersistentTabController _controller = PersistentTabController(initialIndex: 0);

  // Define screens for each tab
  List<Widget> _buildScreens() {
    return [
      const Home_owner(),
    //  const Outtick(),
      // const Employee(),
      const OwnerHistory(),
      const OwnerProfile(),
    ];
  }

  // Define items for the Bottom Navigation Bar
   List<PersistentBottomNavBarItem> _navBarsItems() {
    return [
      PersistentBottomNavBarItem(
        icon: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.home_outlined, size: 26),
            Text(
              "ໜ້າຫຼັກ",
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        activeColorPrimary: Colors.red,
        inactiveColorPrimary: Colors.grey,
      ),
      PersistentBottomNavBarItem(
        icon: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.history, size: 26),
            Text(
              "ເບິ່ງປະຫັວດ",
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        activeColorPrimary: Colors.red,
        inactiveColorPrimary: Colors.grey,
      ),
      PersistentBottomNavBarItem(
        icon: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.person, size: 26),
            Text(
              "ໂປຣຟາຍ",
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        activeColorPrimary: Colors.red,
        inactiveColorPrimary: Colors.grey,
      ),
    ];
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Optional Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white,
                  Colors.lightBlueAccent,
                ],
              ),
            ),
          ),
          // PersistentTabView with custom navbar
          PersistentTabView(
            context,
            controller: _controller,
            screens: _buildScreens(),
            items: _navBarsItems(),
            navBarStyle: NavBarStyle.style8, // Simple vertical stack style
            backgroundColor: Colors.white, // Navbar background color
          ),
        ],
      ),
    );
  }
}
