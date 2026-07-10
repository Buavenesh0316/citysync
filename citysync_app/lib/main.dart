import 'package:flutter/material.dart';
import 'screens/login.dart';

void main() {
  runApp(const CitySyncApp());
}

class CitySyncApp extends StatelessWidget {
  const CitySyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CitySync',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060D1F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF3B82F6),
          secondary: Color(0xFF7C3AED),
        ),
      ),
      home: const LoginPage(),
    );
  }
}