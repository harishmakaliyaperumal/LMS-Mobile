import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:leave_management_app/features/auth/widgets/build_bottomnavigation_bar.dart';
import 'package:leave_management_app/features/auth/widgets/drawbar.dart';
import 'package:leave_management_app/common/app_bar.dart';
import 'package:leave_management_app/features/leavecategories/addleave.dart';
import 'package:leave_management_app/features/leavecategories/leave_history.dart';
import 'package:leave_management_app/features/auth/loginscreen.dart';
import 'package:leave_management_app/features/services/api_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  late Map<String, dynamic> loginResponse;
  late Future<Map<String, dynamic>> leaveDataFuture;
  ApiService apiService = ApiService();


  Future<Map<String, dynamic>> getLeaveData() async {
    final prefs = await SharedPreferences.getInstance();
    int? userId = prefs.getInt('userId');
    if (userId != null) {
      return await apiService.fetchLeaveBalance(userId.toString());
    } else {
      throw Exception('User ID not found');
    }
  }

  @override
  void initState() {
    super.initState();
    loginResponse = Get.arguments;
    leaveDataFuture = getLeaveData();

  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      leaveDataFuture = getLeaveData();
    });
  }

  void refreshLeaveData() {
    setState(() {
      leaveDataFuture = getLeaveData();
    });
  }

  void _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    Get.offAll(LoginScreen());
  }

  // Future<void> _loadGender() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   setState(() {
  //     gender = prefs.getString('user_gender'); // Retrieve the gender
  //   });
  // }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isSmallScreen = mediaQuery.size.width < 600;
    final empName = loginResponse['emp_name'] ?? 'User';
    final userId = loginResponse['user_id']?.toString() ?? 'User';
    final gender = loginResponse['gender'] ?? 'User';

    return Scaffold(
      appBar: buildAppBar(context, empName, _logout),
      drawer: DrawBar(
        loginResponse: loginResponse,
        userId: userId,
        gender: gender,
        leaveDataFuture: leaveDataFuture,
        refreshLeaveData: refreshLeaveData,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: leaveDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (snapshot.hasData) {
            final data = snapshot.data!;
            if (data.containsKey('error') && data['error'] == true) {
              return Center(child: Text(data['message']));  // Display error message
            }
            return _getPageContent(_selectedIndex, data);
          } else {
            return Center(child: Text('No data found'));
          }
        },
      ),

      bottomNavigationBar: BottomNavigation(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }

  Widget _getPageContent(int index, Map<String, dynamic> leaveData) {
    switch (index) {
      case 0:
        return DashboardHome(leaveData: leaveData,gender: loginResponse['gender'] ?? '',);
      case 1:
        return AddLeave(
          leaveData: leaveData,
          gender: loginResponse['gender'] ?? '',
          // onLeaveApplied: refreshLeaveData, // Add this callback
        );
      case 2:
        return LeaveHistoryPage(userId: loginResponse['user_id'].toString());
      default:
        return DashboardHome(leaveData: leaveData,gender: loginResponse['gender'] ?? '',);
    }
  }
}

class DashboardHome extends StatelessWidget {
  final Map<String, dynamic> leaveData;
  final String gender;


  DashboardHome({required this.leaveData,required this.gender});


  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isSmallScreen = mediaQuery.size.width < 600;

    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            child: Row(
              children: [
                Text(
                  'Leave Categories',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16.0 : 18.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.0),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 14.0,
              mainAxisSpacing: 14.0,
              children: [
                CategoryItem(
                  title: 'Earned Leave',
                  text: leaveData['earned_leave']?.toString() ?? '0',
                  onTap: () {},
                ),
                CategoryItem(
                  title: 'Sick Leave',
                  text: leaveData['sick_leave']?.toString() ?? '0',
                  onTap: () {
                    // Handle Sick Leave action
                  },
                ),
                CategoryItem(
                  title: 'Optional Holiday',
                  text: leaveData['optional_leave']?.toString() ?? '0',
                  onTap: () {
                    // Handle Optional Leave action
                  },
                ),
                if (gender == 'F')
                  CategoryItem(
                    title: 'Maternity Leave',
                    text: leaveData['maternity_leave']?.toString() ?? '0',
                    onTap: () {},
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryItem extends StatelessWidget {
  final String title;
  final String text;
  final VoidCallback onTap;

  CategoryItem({required this.title, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 5,
      margin: EdgeInsets.all(8.0),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8.0),
              Text(
                text,
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
