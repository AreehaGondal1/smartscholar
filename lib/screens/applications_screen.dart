import 'package:flutter/material.dart';
import '../models/application.dart';
import '../services/auth_service.dart';
import '../services/student_service.dart';
import '../services/application_service.dart';

/// UC-ST-06: Track Applications and Chat (Appendix A.6). Status updates
/// arrive in realtime via Supabase channels.
class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  final _authService = AuthService();
  final _studentService = StudentService();
  final _applicationService = ApplicationService();
  Stream<List<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final userId = _authService.currentUser?.id;
    if (userId == null) return;
    final student = await _studentService.getMyProfile(userId);
    if (student == null) return;
    setState(() => _stream = _applicationService.watchMyApplications(student.id));
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'shortlisted':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Applications')),
      body: _stream == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final applications =
                    snapshot.data!.map((r) => Application.fromJson(r)).toList();
                if (applications.isEmpty) {
                  return const Center(child: Text('No applications yet.'));
                }
                return ListView.builder(
                  itemCount: applications.length,
                  itemBuilder: (context, index) {
                    final app = applications[index];
                    return ListTile(
                      title: Text('Application #${app.id.substring(0, 8)}'),
                      subtitle: Text(
                          'Match: ${app.matchPct?.toStringAsFixed(0) ?? '-'}%'),
                      trailing: Chip(
                        label: Text(app.status),
                        backgroundColor: _statusColor(app.status).withOpacity(0.2),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
