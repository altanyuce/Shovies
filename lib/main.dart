import 'package:flutter/material.dart';
import 'src/app.dart';
import 'src/core/theme/app_theme.dart';

void main() {
  runApp(const ShoviesApp());
}

class ShoviesApp extends StatelessWidget {
  const ShoviesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Shovies',
      theme: AppTheme.dark(),
      home: const AppShell(),
    );
  }
}
