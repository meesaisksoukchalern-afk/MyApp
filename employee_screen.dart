import 'package:flutter/material.dart';
import 'package:persistent_bottom_nav_bar/persistent_bottom_nav_bar.dart';
import 'package:ticket_app/pages/employee_profile.dart';
import 'package:ticket_app/pages/employee_history.dart';
import 'package:ticket_app/pages/outtick.dart';
// Import LoginScreen

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({super.key});

  @override
  State<EmployeeScreen> createState() => _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  final PersistentTabController _controller = PersistentTabController(
    initialIndex: 0,
  );

  // Define screens for each tab
  List<Widget> _buildScreens() {
    return [
      const Outtick(),
      const EmployeeHistory(), // First screen
      const EmployeeProfile(), // Second screen
    ];
  }

  // Define items for the Bottom Navigation Bar
  List<PersistentBottomNavBarItem> _navBarsItems() {
    return [
      PersistentBottomNavBarItem(
        icon: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.home, size: 26),
            Text(
              "ໜ້າຫຼັກ",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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
            Icon(Icons.person_outline, size: 26),
            Text(
              "ໂປຣຟາຍ",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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
