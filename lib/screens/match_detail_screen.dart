import 'package:flutter/material.dart';
import '../services/matching_engine.dart';
import '../services/application_service.dart';
import '../services/supervisor_service.dart';
import '../services/student_service.dart';
import '../services/auth_service.dart';
import '../models/opportunity.dart';

/// UC-ST-05: View Match Detail and Apply (Appendix A.5). Shows the
/// feature-level match breakdown (explainability, per FR-4) and lets the
/// student apply with an auto-generated, editable cover letter.
class MatchDetailScreen extends StatefulWidget {
  final MatchResult result;
  const MatchDetailScreen({super.key, required this.result});

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  final _authService = AuthService();
  final _studentService = StudentService();
  final _supervisorService = SupervisorService();
  final _applicationService = ApplicationService();

  List<Opportunity> _opportunities = [];
  Opportunity? _selected;
  final _coverLetterController = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final opportunities =
        await _supervisorService.listMyOpportunities(widget.result.supervisor.id);
    final open = opportunities.where((o) => o.isOpen).toList();

    final userId = _authService.currentUser?.id;
    final student = userId != null ? await _studentService.getMyProfile(userId) : null;

    if (open.isNotEmpty && student != null) {
      _selected = open.first;
      _coverLetterController.text = _applicationService.generateCoverLetterDraft(
        studentName: student.fullName,
        researchInterest: student.researchInterest,
        skills: student.skills,
        opportunityTitle: open.first.title,
        supervisorName: widget.result.supervisor.fullName,
      );
    }

    setState(() {
      _opportunities = open;
      _loading = false;
    });
  }

  Future<void> _apply() async {
    final userId = _authService.currentUser?.id;
    final student = userId != null ? await _studentService.getMyProfile(userId) : null;
    if (student == null || _selected == null) return;

    await _applicationService.submitApplication(
      studentId: student.id,
      opportunityId: _selected!.id,
      coverLetter: _coverLetterController.text,
      matchPercent: widget.result.matchPercent,
      supervisorUserId: widget.result.supervisor.userId,
    );

    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Application submitted.')));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return Scaffold(
      appBar: AppBar(title: Text(result.supervisor.fullName)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                children: [
                  Text('${result.matchPercent.toStringAsFixed(1)}% match - ${result.tier}',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  const Text('Why this match:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  ...result.features.entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_featureLabel(e.key)),
                          Text((e.value * 100).toStringAsFixed(0) + '%'),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 32),
                  if (_opportunities.isEmpty)
                    const Text('This supervisor has no open positions right now.')
                  else ...[
                    DropdownButton<Opportunity>(
                      value: _selected,
                      isExpanded: true,
                      items: _opportunities
                          .map((o) => DropdownMenuItem(value: o, child: Text(o.title)))
                          .toList(),
                      onChanged: (o) => setState(() => _selected = o),
                    ),
                    const SizedBox(height: 12),
                    const Text('Cover letter (auto-generated, editable):'),
                    TextField(
                      controller: _coverLetterController,
                      maxLines: 10,
                      decoration: const InputDecoration(border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: _apply, child: const Text('Submit Application')),
                  ],
                ],
              ),
            ),
    );
  }

  String _featureLabel(String key) {
    const labels = {
      'tfidf_cosine': 'Research-field alignment',
      'jaccard_skills': 'Skill overlap',
      'cv_overlap': 'CV / domain overlap',
      'cgpa_ratio': 'CGPA fit',
      'pref_match': 'Preference match',
      'capacity_ratio': 'Supervisor availability',
    };
    return labels[key] ?? key;
  }
}
