import 'package:flutter/material.dart';
import '../services/local_db.dart';
import 'login_screen.dart';
import 'create_course_screen.dart';
import 'course_player_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _courses = [];
  Map<int, Map<String, dynamic>> _enrollments = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await LocalDb.getCurrentUser();
    final courses = await LocalDb.getAllCourses();
    final enrollments = user != null ? await LocalDb.getMyEnrollmentsMap(user['id']) : <int, Map<String, dynamic>>{};
    if (mounted) {
      setState(() {
        _user = user;
        _courses = courses;
        _enrollments = enrollments;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mini LMS (${_user?['name'] ?? ''})'),
        actions: [
          if (_user?['role'] == 'instructor')
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Create Course',
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateCourseScreen()));
                _load();
              },
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await LocalDb.logout();
              if (!context.mounted) return;
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _courses.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _user?['role'] == 'instructor'
                          ? 'No courses yet. Tap + at the top right to create your first course!'
                          : 'No courses available yet. Register as an Instructor to add courses.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _courses.length,
                  itemBuilder: (_, i) {
                    final course = _courses[i];
                    final courseId = course['id'] as int;
                    final lessons = course['lessons'] as List;
                    final enrollment = _enrollments[courseId];
                    final pct = (enrollment?['progressPercentage'] as int?) ?? 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(course['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text(course['description']),
                            const SizedBox(height: 8),
                            Text('${lessons.length} Lessons • Instructor: ${course['instructorName']}',
                                style: const TextStyle(color: Colors.grey)),
                            const SizedBox(height: 10),
                            if (enrollment != null) ...[
                              LinearProgressIndicator(value: pct / 100),
                              const SizedBox(height: 4),
                              Text('$pct% Completed'),
                              const SizedBox(height: 8),
                            ],
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () async {
                                  if (enrollment == null) {
                                    await LocalDb.enroll(_user!['id'], courseId);
                                  }
                                  if (!context.mounted) return;
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CoursePlayerScreen(
                                        courseId: courseId,
                                        user: _user!,
                                      ),
                                    ),
                                  );
                                  _load();
                                },
                                child: Text(enrollment != null ? 'Continue Learning' : 'Enroll Now'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}