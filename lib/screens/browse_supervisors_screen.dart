import 'package:flutter/material.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/student_service.dart';
import '../services/supervisor_service.dart';
import '../services/matching_engine.dart';
import 'match_detail_screen.dart';

/// UC-ST-04: Browse and Match Supervisors (Appendix A.4). Runs the
/// three-stage on-device matching pipeline and displays a ranked,
/// explainable list grouped by tier.
class BrowseSupervisorsScreen extends StatefulWidget {
  const BrowseSupervisorsScreen({super.key});

  @override
  State<BrowseSupervisorsScreen> createState() => _BrowseSupervisorsScreenState();
}

class _BrowseSupervisorsScreenState extends State<BrowseSupervisorsScreen> {
  final _authService = AuthService();
  final _studentService = StudentService();
  final _supervisorService = SupervisorService();
  final _engine = MatchingEngine();

  List<MatchResult> _results = [];
  bool _loading = true;
  bool _eligibleOnly = false;
  bool _fundedOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _engine.loadModel();
    final userId = _authService.currentUser?.id;
    if (userId == null) return;

    final student = await _studentService.getMyProfile(userId);
    if (student == null) {
      setState(() => _loading = false);
      return;
    }

    final supervisors = await _supervisorService.listAcceptingSupervisors();
    final ranked = _engine.rankSupervisors(student, supervisors);
    setState(() {
      _results = ranked;
      _loading = false;
    });
  }

  List<MatchResult> get _filtered => _results.where((r) {
        if (_fundedOnly && !r.supervisor.fundingAvailable) return false;
        return true; // _eligibleOnly is implicit: ineligible results are
        // already excluded by rankSupervisors()
      }).toList();

  Color _tierColor(String tier) {
    switch (tier) {
      case 'Excellent':
        return Colors.green;
      case 'Strong':
        return Colors.lightGreen;
      case 'Good':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: const Text('Browse Supervisors')),
      body: Column(
        children: [
          Row(
            children: [
              FilterChip(
                label: const Text('Funded only'),
                selected: _fundedOnly,
                onSelected: (v) => setState(() => _fundedOnly = v),
              ),
            ],
          ),
          Expanded(
            child: _filtered.isEmpty
                ? const Center(child: Text('No eligible supervisors found.'))
                : ListView.builder(
                    itemCount: _filtered.length,
                    itemBuilder: (context, index) {
                      final result = _filtered[index];
                      return ListTile(
                        title: Text(result.supervisor.fullName),
                        subtitle: Text(result.supervisor.domains.join(', ')),
                        trailing: Chip(
                          label: Text(
                              '${result.matchPercent.toStringAsFixed(0)}% - ${result.tier}'),
                          backgroundColor:
                              _tierColor(result.tier).withOpacity(0.2),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MatchDetailScreen(result: result),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
