import 'package:flutter/material.dart';
import 'package:leave_management_app/theme/colors.dart';

class BottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemTapped;

  const BottomNavigation({
    Key? key,
    required this.selectedIndex,
    required this.onItemTapped,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: const <BottomNavigationBarItem>[
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add),
          label: 'Apply Leave',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history),
          label: 'Leave History',
        ),
      ],
      currentIndex: selectedIndex,
      selectedItemColor: AppColors.lPrimaryColor,
      onTap: onItemTapped,
    );
  }
}
