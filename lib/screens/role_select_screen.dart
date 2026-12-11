import 'package:flutter/material.dart';

/// Entry point: role-matched sign-in, as described in the report
/// ("Registration and role-matched sign-in", Scope 1.4.1).
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SmartScholar')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('AI-Enabled Academic Recruitment Platform',
                style: TextStyle(fontSize: 18)),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/login', arguments: 'student'),
              child: const Text('I am a Student'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/login', arguments: 'supervisor'),
              child: const Text('I am a Supervisor'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/login', arguments: 'admin'),
              child: const Text('Administrator Login'),
            ),
          ],
        ),
      ),
    );
  }
}
