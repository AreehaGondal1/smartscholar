import 'package:flutter/material.dart';
import '../models/application.dart';
import '../models/opportunity.dart';
import '../services/auth_service.dart';
import '../services/supervisor_service.dart';

/// Supervisor Dashboard (Appendix A.7): post positions, review ranked
/// applicants (UC-SV-03), and decide on them (UC-SV-04).
class SupervisorDashboardScreen extends StatefulWidget {
  const SupervisorDashboardScreen({super.key});

  @override
  State<SupervisorDashboardScreen> createState() => _SupervisorDashboardScreenState();
}

class _SupervisorDashboardScreenState extends State<SupervisorDashboardScreen> {
  final _authService = AuthService();
  final _supervisorService = SupervisorService();

  List<Opportunity> _opportunities = [];
  String? _supervisorId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = _authService.currentUser?.id;
    if (userId == null) return;
    final supervisor = await _supervisorService.getMyProfile(userId);
    if (supervisor == null) {
      setState(() => _loading = false);
      return;
    }
    _supervisorId = supervisor.id;
    final opportunities = await _supervisorService.listMyOpportunities(supervisor.id);
    setState(() {
      _opportunities = opportunities;
      _loading = false;
    });
  }

  Future<void> _postNewPosition(BuildContext context) async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Post Research Position'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: descController, decoration: const InputDecoration(labelText: 'Description')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (_supervisorId == null) return;
              await _supervisorService.postOpportunity(Opportunity(
                id: '',
                supervisorId: _supervisorId!,
                title: titleController.text,
                description: descController.text,
              ));
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: const Text('Supervisor Dashboard')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _postNewPosition(context),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: _opportunities.length,
        itemBuilder: (context, index) {
          final opportunity = _opportunities[index];
          return ExpansionTile(
            title: Text(opportunity.title),
            subtitle: Text(opportunity.isOpen ? 'Open' : 'Closed'),
            children: [
              FutureBuilder<List<Application>>(
                future: _supervisorService.listApplicantsFor(opportunity.id),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    );
                  }
                  final applicants = snapshot.data!;
                  if (applicants.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No applicants yet.'),
                    );
                  }
                  return Column(
                    children: applicants
                        .map((a) => ListTile(
                              title: Text('Applicant (match ${a.matchPct?.toStringAsFixed(0)}%)'),
                              subtitle: Text('Status: ${a.status}'),
                              trailing: PopupMenuButton<String>(
                                onSelected: (decision) async {
                                  await _supervisorService.decideOnApplicant(
                                    applicationId: a.id,
                                    decision: decision,
                                    supervisorId: _supervisorId!,
                                    studentId: a.studentId,
                                  );
                                  setState(() {});
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'shortlisted', child: Text('Shortlist')),
                                  PopupMenuItem(value: 'accepted', child: Text('Accept')),
                                  PopupMenuItem(value: 'rejected', child: Text('Reject')),
                                ],
                              ),
                            ))
                        .toList(),
                  );
                },
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () async {
                      await _supervisorService.setOpportunityOpen(
                          opportunity.id, !opportunity.isOpen);
                      _load();
                    },
                    child: Text(opportunity.isOpen ? 'Close position' : 'Reopen position'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
