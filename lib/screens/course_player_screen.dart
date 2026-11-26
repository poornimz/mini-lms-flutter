import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../services/local_db.dart';
import '../services/certificate_service.dart';

class CoursePlayerScreen extends StatefulWidget {
  final int courseId;
  final Map<String, dynamic> user;
  const CoursePlayerScreen({super.key, required this.courseId, required this.user});
  @override
  State<CoursePlayerScreen> createState() => _CoursePlayerScreenState();
}

class _CoursePlayerScreenState extends State<CoursePlayerScreen> {
  Map<String, dynamic>? _course;
  Map<String, dynamic>? _enrollment;
  Map<String, dynamic>? _activeLesson;
  VideoPlayerController? _videoCtrl;
  ChewieController? _chewieCtrl;
  bool _markedOnEnd = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final course = await LocalDb.getCourseById(widget.courseId);
    final enrollment = await LocalDb.enroll(widget.user['id'], widget.courseId);
    setState(() {
      _course = course;
      _enrollment = enrollment;
    });
    final lessons = course['lessons'] as List;
    if (lessons.isNotEmpty) {
      await _playLesson(lessons.first);
    }
  }

  Future<void> _playLesson(Map<String, dynamic> lesson) async {
    _chewieCtrl?.dispose();
    await _videoCtrl?.dispose();
    _markedOnEnd = false;

    final path = lesson['videoPath'] as String;
    final videoCtrl = path.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(path))
        : VideoPlayerController.file(File(path));

    await videoCtrl.initialize();

    videoCtrl.addListener(() {
      if (!_markedOnEnd &&
          videoCtrl.value.duration > Duration.zero &&
          videoCtrl.value.position >= videoCtrl.value.duration) {
        _markedOnEnd = true;
        _markComplete(lesson['id'] as int);
      }
    });

    final chewieCtrl = ChewieController(videoPlayerController: videoCtrl, autoPlay: true);
    if (mounted) {
      setState(() {
        _activeLesson = lesson;
        _videoCtrl = videoCtrl;
        _chewieCtrl = chewieCtrl;
      });
    }
  }

  Future<void> _markComplete(int lessonId) async {
    final updated = await LocalDb.markLessonComplete(widget.user['id'], widget.courseId, lessonId);
    if (mounted) setState(() => _enrollment = updated);
  }

  @override
  void dispose() {
    _chewieCtrl?.dispose();
    _videoCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_course == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final lessons = _course!['lessons'] as List;
    final completedIds = _enrollment != null
        ? List<int>.from(jsonDecode(_enrollment!['completedLessonIds'] as String))
        : <int>[];
    final pct = (_enrollment?['progressPercentage'] as int?) ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text(_course!['title'])),
      body: Column(
        children: [
          if (_chewieCtrl != null)
            AspectRatio(aspectRatio: 16 / 9, child: Chewie(controller: _chewieCtrl!))
          else
            const SizedBox(height: 180, child: Center(child: Text('No lessons uploaded yet'))),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_activeLesson != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(_activeLesson!['title'],
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      ElevatedButton(
                        onPressed: completedIds.contains(_activeLesson!['id'])
                            ? null
                            : () => _markComplete(_activeLesson!['id'] as int),
                        child: Text(completedIds.contains(_activeLesson!['id']) ? 'Completed ✓' : 'Mark Complete'),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                Text('Course Progress: $pct%'),
                LinearProgressIndicator(value: pct / 100),
                if (_enrollment?['isCompleted'] == 1) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                      onPressed: () => CertificateService.generateAndOpen(
                        studentName: widget.user['name'],
                        courseTitle: _course!['title'],
                        instructorName: _course!['instructorName'],
                        completedAtIso: _enrollment!['completedAt'] ?? '',
                        certificateId: _enrollment!['id'] as int,
                      ),
                      icon: const Icon(Icons.workspace_premium, color: Colors.black),
                      label: const Text('Download Certificate (PDF)', style: TextStyle(color: Colors.black)),
                    ),
                  ),
                ],
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              itemCount: lessons.length,
              itemBuilder: (_, i) {
                final l = lessons[i];
                final done = completedIds.contains(l['id']);
                return ListTile(
                  selected: _activeLesson?['id'] == l['id'],
                  title: Text('${i + 1}. ${l['title']}'),
                  trailing: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: done ? Colors.green : Colors.grey),
                  onTap: () => _playLesson(l),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}