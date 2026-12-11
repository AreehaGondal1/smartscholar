import 'package:flutter/material.dart';
import 'services/supabase_service.dart';
import 'screens/role_select_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/student_home_screen.dart';
import 'screens/supervisor_dashboard_screen.dart';
import 'screens/admin_dashboard_screen.dart';

/// SmartScholar: AI-Enabled Academic Recruitment Platform
///
/// Rebuilt from the SDP-II project report after the original source was
/// lost with the development laptop. This reconstruction follows the
/// report's architecture (Chapter 4), data model (4.5-4.6), and AI
/// matching engine (5.3) as closely as the documentation allows.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const SmartScholarApp());
}

class SmartScholarApp extends StatelessWidget {
  const SmartScholarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartScholar',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark, // report: "consistent dark theme across all screens"
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const RoleSelectScreen(),
        '/login': (context) {
          final role = ModalRoute.of(context)?.settings.arguments as String? ?? 'student';
          return LoginScreen(role: role);
        },
        '/register': (context) => const RegisterScreen(),
        '/student-home': (context) => const StudentHomeScreen(),
        '/supervisor-home': (context) => const SupervisorDashboardScreen(),
        '/admin-home': (context) => const AdminDashboardScreen(),
      },
    );
  }
}
