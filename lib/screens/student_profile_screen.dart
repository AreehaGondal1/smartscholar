import 'package:flutter/material.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/student_service.dart';

/// UC-ST-01 / UC-ST-02: Create / Update Student Profile, with a live
/// profile-strength meter (Appendix A.3).
class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _studentService = StudentService();
  final _authService = AuthService();

  final _nameController = TextEditingController();
  final _cgpaController = TextEditingController();
  final _interestController = TextEditingController();
  final _areasController = TextEditingController(); // comma-separated
  final _skillsController = TextEditingController(); // comma-separated
  String _degree = 'MPhil';
  Student? _existing;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = _authService.currentUser?.id;
    if (userId != null) {
      final profile = await _studentService.getMyProfile(userId);
      if (profile != null) {
        _existing = profile;
        _nameController.text = profile.fullName;
        _cgpaController.text = profile.cgpa.toString();
        _interestController.text = profile.researchInterest;
        _areasController.text = profile.researchAreas.join(', ');
        _skillsController.text = profile.skills.join(', ');
        _degree = profile.degreeSought;
      }
    }
    setState(() => _loading = false);
  }

  int get _liveProfileStrength => Student.computeProfileStrength(
        researchInterest: _interestController.text,
        researchAreas: _splitCsv(_areasController.text),
        skills: _splitCsv(_skillsController.text),
        cvUrl: _existing?.cvUrl,
        transcriptUrl: _existing?.transcriptUrl,
        studentIdUrl: _existing?.studentIdUrl,
      );

  List<String> _splitCsv(String text) =>
      text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Future<void> _save() async {
    final userId = _authService.currentUser?.id;
    if (userId == null) return;

    final student = Student(
      id: _existing?.id ?? '',
      userId: userId,
      fullName: _nameController.text.trim(),
      email: _authService.currentUser?.email ?? '',
      cgpa: double.tryParse(_cgpaController.text) ?? 0,
      researchInterest: _interestController.text.trim(),
      researchAreas: _splitCsv(_areasController.text),
      skills: _splitCsv(_skillsController.text),
      degreeSought: _degree,
      university: 'International Islamic University Islamabad',
      cvUrl: _existing?.cvUrl,
      transcriptUrl: _existing?.transcriptUrl,
      studentIdUrl: _existing?.studentIdUrl,
    );

    if (_existing == null) {
      await _studentService.createProfile(student);
    } else {
      await _studentService.updateProfile(student);
    }

    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile saved.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            LinearProgressIndicator(value: _liveProfileStrength / 100),
            const SizedBox(height: 4),
            Text('Profile strength: $_liveProfileStrength%'),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _cgpaController,
              decoration: const InputDecoration(labelText: 'CGPA (0-4)'),
              keyboardType: TextInputType.number,
            ),
            DropdownButton<String>(
              value: _degree,
              items: const [
                DropdownMenuItem(value: 'MPhil', child: Text('MPhil')),
                DropdownMenuItem(value: 'PhD', child: Text('PhD')),
              ],
              onChanged: (v) => setState(() => _degree = v ?? 'MPhil'),
            ),
            TextField(
              controller: _interestController,
              decoration: const InputDecoration(
                  labelText: 'Research interest (free text)'),
              maxLines: 3,
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _areasController,
              decoration: const InputDecoration(
                  labelText: 'Research areas (comma-separated)'),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _skillsController,
              decoration:
                  const InputDecoration(labelText: 'Skills (comma-separated)'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _save, child: const Text('Save Profile')),
          ],
        ),
      ),
    );
  }
}
