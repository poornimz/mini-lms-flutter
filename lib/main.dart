import 'package:flutter/material.dart';
import 'services/local_db.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final user = await LocalDb.getCurrentUser();
  runApp(MiniLmsApp(isLoggedIn: user != null));
}

class MiniLmsApp extends StatelessWidget {
  final bool isLoggedIn;
  const MiniLmsApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini LMS',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: isLoggedIn ? const DashboardScreen() : const LoginScreen(),
    );
  }
}