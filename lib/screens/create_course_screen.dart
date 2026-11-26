import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../services/local_db.dart';

class CreateCourseScreen extends StatefulWidget {
  const CreateCourseScreen({super.key});
  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _lessonTitleCtrl = TextEditingController();
  final _lessonDescCtrl = TextEditingController();
  final _videoUrlCtrl = TextEditingController();

  int? _courseId;
  String? _pickedFilePath;
  String? _pickedFileName;
  final List<String> _addedLessons = [];

  Future<void> _createCourse() async {
    final user = await LocalDb.getCurrentUser();
    if (user == null) return;
    final id = await LocalDb.createCourse(_titleCtrl.text, _descCtrl.text, user);
    setState(() => _courseId = id);
  }

  Future<void> _pickVideo() async {
    final files = await FilePicker.pickFiles(type: FileType.video);
    if (files.isNotEmpty && files.single.path != null) {
      final picked = files.single;
      final appDir = await getApplicationDocumentsDirectory();
      final videosDir = Directory('${appDir.path}/videos');
      if (!await videosDir.exists()) await videosDir.create(recursive: true);

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
      final savedFile = await File(picked.path!).copy(p.join(videosDir.path, fileName));

      setState(() {
        _pickedFilePath = savedFile.path;
        _pickedFileName = picked.name;
      });
    }
  }

  Future<void> _addLesson() async {
    final videoSource = _pickedFilePath ?? _videoUrlCtrl.text.trim();
    if (videoSource.isEmpty || _lessonTitleCtrl.text.trim().isEmpty) return;

    await LocalDb.addLesson(_courseId!, _lessonTitleCtrl.text, _lessonDescCtrl.text, videoSource);
    setState(() {
      _addedLessons.add(_lessonTitleCtrl.text.trim());
      _lessonTitleCtrl.clear();
      _lessonDescCtrl.clear();
      _videoUrlCtrl.clear();
      _pickedFilePath = null;
      _pickedFileName = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Course')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _courseId == null
            ? Column(
                children: [
                  TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Course Title')),
                  TextField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Course Description')),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _createCourse, child: const Text('Create Course & Add Lessons')),
                ],
              )
            : Column(
                children: [
                  TextField(controller: _lessonTitleCtrl, decoration: const InputDecoration(labelText: 'Lesson Title')),
                  TextField(controller: _lessonDescCtrl, decoration: const InputDecoration(labelText: 'Lesson Description')),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _pickVideo,
                    child: Text(_pickedFileName == null ? 'Pick Video From Phone (.mp4)' : 'Picked: $_pickedFileName'),
                  ),
                  const Text('OR'),
                  TextField(controller: _videoUrlCtrl, decoration: const InputDecoration(labelText: 'Paste MP4 Video URL (optional)')),
                  const SizedBox(height: 10),
                  ElevatedButton(onPressed: _addLesson, child: const Text('+ Add Lesson')),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _addedLessons.length,
                      itemBuilder: (_, i) => ListTile(title: Text('${i + 1}. ${_addedLessons[i]}')),
                    ),
                  ),
                  ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
                ],
              ),
      ),
    );
  }
}