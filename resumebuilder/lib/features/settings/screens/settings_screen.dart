import 'package:flutter/material.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: const Center(
        child: Text(
          'Settings Screen\n(To be implemented)',
          textAlign: TextAlign.center,
          style: AppTheme.h4,
        ),
      ),
    );
  }
}