import 'package:flutter/material.dart';
import 'student_profile_screen.dart';
import 'browse_supervisors_screen.dart';
import 'applications_screen.dart';
import '../services/auth_service.dart';

/// Student shell: tabs for Profile, Browse (match), and Applications,
/// matching the Student Module scope.
class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  int _index = 0;
  final _authService = AuthService();

  final _screens = const [
    StudentProfileScreen(),
    BrowseSupervisorsScreen(),
    ApplicationsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Browse'),
          BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Applications'),
        ],
      ),
    );
  }
}
