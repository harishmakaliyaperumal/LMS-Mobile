import 'package:flutter/material.dart';
import 'package:leave_management_app/common/constants.dart';
import 'package:leave_management_app/features/leavecategories/addleave.dart';
import 'package:leave_management_app/features/leavecategories/leave_history.dart';
import 'package:leave_management_app/features/services/api_services.dart';
import 'package:leave_management_app/features/taskmodule/calendar_screen.dart';
import 'package:leave_management_app/features/taskmodule/taskhistroy.dart';
import 'package:leave_management_app/features/taskmodule/timesheet.dart';
import 'package:leave_management_app/features/userprofile/userdetails.dart';
import 'package:leave_management_app/theme/colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DrawBar extends StatelessWidget {
  final Map<String, dynamic> loginResponse;
  final String userId;
  final String gender;
  final Future<Map<String, dynamic>> leaveDataFuture;
  final Function refreshLeaveData;

  const DrawBar({
    Key? key,
    required this.loginResponse,
    required this.userId,
    required this.gender,
    required this.leaveDataFuture,
    required this.refreshLeaveData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isSmallScreen = mediaQuery.size.width < 600; // Adjust breakpoint as needed

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          DrawerHeader(
            decoration: BoxDecoration(
              color: AppColors.lPrimaryColor, // Background color
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo Image
                Image.asset(
                  AppConstants.logo,
                  height: isSmallScreen ? 60.0 : 80.0, // Adjust size for small screens
                  width: isSmallScreen ? 60.0 : 80.0, // Adjust size for small screens
                ),
                SizedBox(width: 16.0),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loginResponse['emp_name'] ?? 'User Name',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isSmallScreen ? 18.0 : 22.0, // Adjust font size for small screens
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4.0),
                    Text(
                      loginResponse['email'] ?? 'user@example.com',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: isSmallScreen ? 14.0 : 16.0, // Adjust font size for small screens
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.person),
            title: Text('User Profile'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Userdetails(userId: userId),
                ),
              );
            },
          ),
          ExpansionTile(
            leading: Icon(Icons.deblur_outlined),
            title: Text('Leave Management'),
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.add),
                title: Text('Apply Leave'),
                onTap: () async {
                  Map<String, dynamic> leaveData = await leaveDataFuture;
                  bool? result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddLeave(
                        leaveData: leaveData,
                        gender: gender,
                      ),
                    ),
                  );
                  if (result == true) {
                    refreshLeaveData();
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.history_edu_outlined),
                title: Text('Leave History'),
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  int? userId = prefs.getInt('userId');
                  if (userId != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LeaveHistoryPage(userId: userId.toString()), // Ensure userId is a String
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('User ID not found')),
                    );
                  }
                },
              ),
            ],
          ),
          ExpansionTile(
            leading: Icon(Icons.task_alt_outlined),
            title: Text('Task Management'),
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.task_outlined),
                title: Text('Add Task'),
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  int? userId = prefs.getInt('userId');
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CalendarScreen(userId: userId.toString()),
                    ),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.table_chart),
                title: Text('TimeSheet'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => Timesheet()),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.history),
                title: Text('Task History'),
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  int? userId = prefs.getInt('userId');
                  if (userId != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TaskHistory(userId: userId, apiService: ApiService()),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('User ID not found')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
