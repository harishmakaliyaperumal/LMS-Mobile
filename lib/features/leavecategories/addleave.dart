import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:leave_management_app/features/services/api_services.dart';
// import 'package:leave_management_app/theme/colors.dart';

class AddLeave extends StatefulWidget {
  final Map<String, dynamic> leaveData;
  final String gender;

  const AddLeave({
    super.key,
    required this.leaveData,
    required this.gender,
  });

  @override
  _AddLeaveState createState() => _AddLeaveState();
}

class _AddLeaveState extends State<AddLeave> {
  final _formKey = GlobalKey<FormState>();
  DateTime? _fromDate;
  DateTime? _toDate;

  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _fromDateController = TextEditingController();
  final TextEditingController _toDateController = TextEditingController();
  String? _selectedCategory;
  String? _selectedLeaveDuration;
  Map<String, String> _leaveTypeDisplay = {};
  Map<String, String> _leaveTypeBackend = {};
  List<Map<String, dynamic>> _holidayOptions = [];

  final Map<String, String> _leaveDurations = {
    'Full Day': 'full_day',
    'FN': 'FN',
    'AN': 'AN',
  };
  bool _isLoading = false;
  String? _selectedHolidayOrTesting;



  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _retrieveGenderAndInitializeLeaveTypes();

  }

  int _wordCount(String text) {
    return text.trim().split(RegExp(r'\s+')).length; // Count the words
  }

  String _limitWords(String text, int limit) {
    List<String> words = text.trim().split(RegExp(r'\s+'));
    if (words.length <= limit) {
      return text;
    }
    return words.sublist(0, limit).join(' ');
  }


  Future<void> _retrieveGenderAndInitializeLeaveTypes() async {
    String gender = widget.gender;
    bool isFemale = gender == 'F';

    setState(() {
      _leaveTypeDisplay = {
        'Earned Leave': widget.leaveData['earned_leave']?.toString() ?? '0',
        'Sick Leave': widget.leaveData['sick_leave']?.toString() ?? '0',
        'Optional Holiday': widget.leaveData['optional_leave']?.toString() ?? '0',
        if (isFemale)
          'Maternity Leave':
          widget.leaveData['maternity_leave']?.toString() ?? '0',
        'Loss Of Pay': widget.leaveData['loss_of_pay']?.toString() ?? '0',
        'Work From Home': widget.leaveData['work_from_home']?.toString() ?? '0',
      };

      _leaveTypeBackend = {
        'Earned Leave': 'earned_leave',
        'Sick Leave': 'sick_leave',
        'Optional Holiday': 'optional_leave',
        if (isFemale) 'Maternity Leave': 'maternity_leave',
        'Loss Of Pay': 'loss_of_pay',
        'Work From Home': 'work_from_home',
      };
    });
  }

  Future<void> _fetchAndSetOptionalHolidayOptions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final List<dynamic> response = await _apiService.fetchOptionalLeaveData(widget.leaveData['user_id'].toString());

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      setState(() {
        _holidayOptions = response.map((holiday) {
          final holidayDate = DateTime.parse(holiday['date']);
          final isToday = holidayDate.isAtSameMomentAs(today);
          final isPastDate = holidayDate.isBefore(today);

          return {
            'value': holiday['date'],
            'display': '${_formatDate(holiday['date'])} (${holiday['description']})',
            'isEnabled': isToday || !isPastDate,
          };
        }).toList();

        _holidayOptions.insert(0, {
          'value': '',
          'display': 'Select', // Display "Select" by default
          'isEnabled': true, // Keep it enabled for default selection
        });

        // Set the default selection to "Select"
        _selectedHolidayOrTesting = 'Select';

        // Ensure the date fields are cleared for the default option
        _fromDateController.text = '';
        _toDateController.text = '';


        // Set default selection to the first enabled option, if any
        final firstEnabledOption = _holidayOptions.firstWhere(
              (option) => option['isEnabled'] == true,
          orElse: () => _holidayOptions.isNotEmpty ? _holidayOptions.first : <String, dynamic>{},
        );

        _selectedHolidayOrTesting = firstEnabledOption['display'] as String?;

        if (_selectedHolidayOrTesting != null) {
          final selectedOption = _holidayOptions.firstWhere(
                (option) => option['display'] == _selectedHolidayOrTesting,
            orElse: () => <String, dynamic>{},
          );
          _fromDateController.text = selectedOption['value'] as String? ?? '';
          _toDateController.text = selectedOption['value'] as String? ?? '';
        }
      });
    } catch (e) {
      print('Error fetching optional holiday options: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching optional holiday options: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Helper function to format the date to "DD-MM-YYYY"
  String _formatDate(String dateString) {
    try {
      DateTime parsedDate = DateTime.parse(dateString);
      return DateFormat('dd-MM-yyyy').format(parsedDate); // Change format for display
    } catch (e) {
      print('Date parsing error: $e');
      return dateString;
    }
  }

  void _resetFormFields() {
    setState(() {
      _selectedLeaveDuration = null;
      _selectedHolidayOrTesting = null;
      _fromDateController.clear();
      _toDateController.clear();
      _reasonController.clear();
    });
  }

  Future<void> _applyLeave() async {
    if (_formKey.currentState!.validate()) {


      if (_selectedHolidayOrTesting == 'Select' ||
          _holidayOptions.any((option) => option['display'] == _selectedHolidayOrTesting && !option['isEnabled'])) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please select a valid holiday.')),
        );
        return;
      }


      if (_selectedCategory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please select a leave type.')),
        );
        return;
      }

      int earnedLeave = double.tryParse(widget.leaveData['earned_leave']?.toString() ?? '0')?.toInt() ?? 0;
      int sickLeave = double.tryParse(widget.leaveData['sick_leave']?.toString() ?? '0')?.toInt() ?? 0;

      // Check if Loss Of Pay is selected
      if (_selectedCategory == 'Loss Of Pay') {
        if (earnedLeave > 0 || sickLeave > 0) {
          _showLossOfPayPopup('Loss of Pay can only be applied if Sick and Earned leave balances are 0.');
          return;
        }
      }

      DateTime fromDateTime = DateTime.parse(_fromDateController.text);
      DateTime toDateTime = DateTime.parse(_toDateController.text);


      // Check if the selected dates are weekends
      bool isWeekend(DateTime date) {
        return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
      }

      if (isWeekend(fromDateTime) || isWeekend(toDateTime)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Weekend dates cannot be selected as start or end dates.')),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final response = await _apiService.addleave(
          widget.leaveData['user_id'].toString(),
          _selectedCategory == 'Optional Holiday' ? _fromDateController.text : _fromDateController.text,
          _selectedCategory == 'Optional Holiday' ? _toDateController.text : _toDateController.text,
          _selectedCategory == 'Optional Holiday' ? '1.0' : _calculateTotalDays().toString(),
          _selectedCategory == 'Optional Holiday' || _selectedCategory == 'Maternity Leave' ? 'Full Day' : (_selectedLeaveDuration ?? 'Full Day'),
          _selectedCategory == 'Optional Holiday' ? 'optional_leave' : _selectedCategory?.toLowerCase().replaceAll(' ', '_') ?? 'earned_leave',
          _selectedCategory == 'Optional Holiday' ? 'Optional Leave' : _reasonController.text,
        );

        if (response != null && response['success'] == true) {
          Map<String, dynamic>? leaveBalance = response['leave_balance'];

          setState(() {
            if (leaveBalance != null) {
              widget.leaveData.addAll(leaveBalance);
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response['message'] ?? 'Leave applied successfully')),


          );

          _resetForm();

        }else if (response != null && response['message'] == 'Insufficient leave balance.') {
          // Show snackbar for insufficient leave balances
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response['message'])),
          );
        }
        else {
          throw Exception(response?['message'] ?? 'Failed to apply leave');
        }
      } catch (e) {
        print('Error applying leave: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error applying leave: $e')),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  void _resetForm() {
    setState(() {
      _selectedCategory = null;
      _selectedLeaveDuration = null;
      _selectedHolidayOrTesting = null;
      _fromDateController.clear();
      _toDateController.clear();
      _reasonController.clear();
    });
  }

  void _showLossOfPayPopup(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Cannot Apply Loss of Pay'),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime now = DateTime.now();
    final DateTime defaultFirstDate = now.subtract(Duration(days: 30));
    final DateTime defaultLastDate = now.add(Duration(days: 90));

    // Set allowed date ranges based on selected leave type
    final DateTime firstAllowedDate = _selectedCategory == 'Maternity Leave' ? DateTime(2000) : defaultFirstDate;
    final DateTime lastAllowedDate = _selectedCategory == 'Maternity Leave' ? DateTime(2100) : defaultLastDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: firstAllowedDate,
      lastDate: lastAllowedDate,
    );

    if (picked != null) {
      setState(() {
        final displayFormat = DateFormat('yyyy-MM-dd');
        if (isFromDate) {
          _fromDate = picked;
          _fromDateController.text = displayFormat.format(picked);

          // Automatically set the To Date to 180 days later for Maternity Leave, including weekends
          if (_selectedCategory == 'Maternity Leave') {
            _toDate = _fromDate!.add(Duration(days: 179)); // 179 days to include the start date
            _toDateController.text = displayFormat.format(_toDate!);
          } else if (_selectedLeaveDuration == 'FN' || _selectedLeaveDuration == 'AN') {
            _toDate = _fromDate;
            _toDateController.text = displayFormat.format(_fromDate!);
          }
        } else {
          if (_selectedCategory != 'Maternity Leave') {
            if (picked.isBefore(_fromDate ?? DateTime.now())) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('To Date should be after From Date.')),
              );
            } else {
              _toDate = picked;
              _toDateController.text = displayFormat.format(picked);
            }
          }
        }
      });
    }
  }


  double _calculateTotalDays() {

    if (_fromDate != null && _toDate != null) {
      if (_selectedCategory == 'Maternity Leave') {
        return 180.0; // Always return 180 days for Maternity Leave
      }


      int daysDifference = _toDate!.difference(_fromDate!).inDays + 1;

      int weekdays = 0;
      for (int i = 0; i < daysDifference; i++) {
        DateTime currentDate = _fromDate!.add(Duration(days: i));
        if (currentDate.weekday >= DateTime.monday && currentDate.weekday <= DateTime.friday) {
          weekdays++;
        }
      }

      double totalDays = weekdays * (_selectedLeaveDuration == 'Full Day' ? 1.0 : 0.5);
      return totalDays;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(

        title: Center(child: Text('Leave Apply')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Container(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Text(
                    //   'Apply for Leave',
                    //   style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    // ),
                    // SizedBox(height: 16),
                    _buildDropdownField(
                      labelText: 'Leave Type',
                      hintText: 'Select',
                      value: _selectedCategory,
                      items: _leaveTypeDisplay.keys.toList(),
                      onChanged: (value) {
                        setState(() {
                          // Reset all form fields when leave type changes
                          _resetFormFields();

                          _selectedCategory = value;
                          if (_selectedCategory == 'Optional Holiday') {
                            _triggerApiOrLogicForLeaveType(value);
                          }
                          if (_selectedCategory == 'Maternity Leave') {
                            _selectedLeaveDuration = 'Full Day';
                          }
                        });
                      },
                    ),
                    SizedBox(height: 16),
                    if (_selectedCategory != 'Optional Holiday' && _selectedCategory != 'Maternity Leave')
                      _buildDropdownField(
                        labelText: 'Leave Duration',
                        hintText: 'Select',
                        value: _selectedLeaveDuration,
                        items: _leaveDurations.keys.toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedLeaveDuration = value;
                          });
                        },
                      ),
                    if (_selectedCategory == 'Optional Holiday') ...[
                      SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedHolidayOrTesting,
                        hint: Text('Select'),
                        items: _holidayOptions.map<DropdownMenuItem<String>>((holiday) {
                          return DropdownMenuItem<String>(
                            value: holiday['display'] as String,
                            child: Text(
                              holiday['display'] as String,
                              style: TextStyle(
                                color: holiday['isEnabled'] as bool ? null : Colors.grey,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          final selectedOption = _holidayOptions.firstWhere(
                                (option) => option['display'] == value,
                            orElse: () => <String, dynamic>{},
                          );
                          if (selectedOption['isEnabled'] as bool? ?? false) {
                            setState(() {
                              _selectedHolidayOrTesting = value;
                              _fromDateController.text = selectedOption['value'] as String? ?? '';
                              _toDateController.text = selectedOption['value'] as String? ?? '';
                            });
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Optional Holiday',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    SizedBox(height: 16),
                    if (_selectedCategory != 'Optional Holiday')
                      TextFormField(
                        controller: _fromDateController,
                        decoration: InputDecoration(
                          labelText: 'From Date',
                          border: OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(Icons.calendar_today),
                            onPressed: () => _selectDate(context, true),
                          ),
                        ),
                        readOnly: true,
                        validator: (value) => value!.isEmpty ? 'Please select a from date' : null,
                      ),
                    SizedBox(height: 16),
                    if (_selectedCategory != 'Optional Holiday')
                      TextFormField(
                        controller: _toDateController,
                        decoration: InputDecoration(
                          labelText: 'To Date',
                          border: OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(Icons.calendar_today),
                            onPressed: _selectedCategory == 'Maternity Leave' ? null : () => _selectDate(context, false),
                          ),
                        ),
                        readOnly: true,
                        validator: (value) => value!.isEmpty ? 'Please select a to date' : null,
                      ),
                    SizedBox(height: 16),
                    if (_selectedCategory != 'Optional Holiday')
                      TextFormField(
                        controller: _reasonController,
                        decoration: InputDecoration(
                          labelText: 'Reason',
                          hintText: 'Reason for Leave',
                          contentPadding: EdgeInsets.symmetric(vertical: 15, horizontal: 10), // Add padding to create box model
                          border: OutlineInputBorder(), // Add a border to make it a box
                        ),
                        maxLines: 3, // Adjust height of the box for better visibility
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Reason is required';
                          }
                          if (_wordCount(value) > 200) {
                            return 'Maximum of 200 words allowed';
                          }
                          return null;
                        },
                        onChanged: (value) {
                          if (_wordCount(value) > 200) {
                            _reasonController.text = _limitWords(value, 200); // Limit to 200 words
                            _reasonController.selection = TextSelection.fromPosition(
                              TextPosition(offset: _reasonController.text.length),
                            );
                          }
                        },
                      ),

                    SizedBox(height: 16),
                    Center(
                      child: ElevatedButton(
                        onPressed: _applyLeave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF013457), // Set custom background color
                          padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15), // Optional: Add padding for better appearance
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10), // Optional: Rounded corners
                          ),
                        ),
                        child: _isLoading
                            ? CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white), // Ensure loader is white
                        )
                            : Text(
                          'Submit',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),

                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }




  Widget _buildDropdownField({
    required String labelText,
    required String hintText,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      hint: Text(hintText),
      onChanged: onChanged,
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      decoration: InputDecoration(
        labelText: labelText,
        border: OutlineInputBorder(),
      ),
    );
  }

  void _triggerApiOrLogicForLeaveType(String? leaveType) {
    if (leaveType == 'Optional Holiday') {
      _fetchAndSetOptionalHolidayOptions();
    }
  }

}
