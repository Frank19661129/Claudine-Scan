import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const FrankScanApp());
}

class FrankScanApp extends StatelessWidget {
  const FrankScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FrankScan',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0066CC),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}