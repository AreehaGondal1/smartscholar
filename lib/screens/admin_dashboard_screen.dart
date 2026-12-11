import 'package:flutter/material.dart';
import '../services/admin_service.dart';

/// Administrator Dashboard (Appendix A.8): user list and aggregate
/// platform statistics (UC-AD-01, UC-AD-02).
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _adminService = AdminService();
  Map<String, int>? _stats;
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stats = await _adminService.getPlatformStatistics();
    final users = await _adminService.listUsers();
    setState(() {
      _stats = stats;
      _users = users;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: const Text('Administrator Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Platform Statistics', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _stats!.entries
                .map((e) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text('${e.value}',
                                style: Theme.of(context).textTheme.headlineMedium),
                            Text(e.key),
                          ],
                        ),
                      ),
                    ))
                .toList(),
          ),
          const Divider(height: 32),
          Text('Registered Users', style: Theme.of(context).textTheme.titleLarge),
          ..._users.map((u) => ListTile(
                title: Text(u['user_id'] as String),
                trailing: Chip(label: Text(u['role'] as String)),
              )),
        ],
      ),
    );
  }
}
