import 'package:flutter/material.dart';
import 'package:leave_management_app/theme/colors.dart';

AppBar buildAppBar(BuildContext context, String empName, VoidCallback logoutCallback) {
  return AppBar(
    backgroundColor: AppColors.lPrimaryColor,
    title: Text(
      empName,
      style: TextStyle(
        fontSize: 24, // You can change this to 24.sp if you're using screen adaptation
        fontWeight: FontWeight.bold,
        color: AppColors.lBackgroundColor, // Properly use the background color here
      ),
    ),
    leading: Builder(
      builder: (context) {
        return IconButton(
          icon: const Icon(Icons.menu),
          color: Colors.white,
          onPressed: () {
            Scaffold.of(context).openDrawer();
          },
        );
      },
    ),
    actions: [
      PopupMenuButton<String>(
        icon: Icon(Icons.more_vert, color: Colors.white),
        onSelected: (value) {
          switch (value) {
            case 'useremail':
            // Handle user email action
              break;
            case 'changepassword':
            // Handle forgot password action
              break;
            case 'logout':
              logoutCallback();
              break;
          }
        },
        itemBuilder: (BuildContext context) {
          return {'User Email', 'Change Password', 'Logout'}.map((String choice) {
            return PopupMenuItem<String>(
              value: choice.toLowerCase().replaceAll(' ', ''),
              child: Text(
                choice,
                style: TextStyle(color: Colors.white),),

            );
          }).toList();
        },
        color: AppColors.lPrimaryColor,
      ),

    ],
  );
}
