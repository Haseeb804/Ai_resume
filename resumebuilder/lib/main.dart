import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';
import 'package:smart_resume_builder/core/services/firebase_service.dart';
import 'package:smart_resume_builder/core/services/api_service.dart';
import 'package:smart_resume_builder/features/onboarding/screens/onboarding_screen.dart';
import 'package:smart_resume_builder/features/auth/screens/auth_screen.dart';
import 'package:smart_resume_builder/features/dashboard/screens/dashboard_screen.dart';
import 'package:smart_resume_builder/features/profile/screens/profile_screen.dart';
import 'package:smart_resume_builder/features/resume_builder/screens/resume_builder_screen.dart';
import 'package:smart_resume_builder/features/templates/screens/templates_screen.dart';
import 'package:smart_resume_builder/features/suggestions/screens/suggestions_screen.dart';
import 'package:smart_resume_builder/features/settings/screens/settings_screen.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyDjiVGfDxp8_RUaNce4soR_0rawZtM1miM",
        authDomain: "rentelease-77e8b.firebaseapp.com",
        projectId: "rentelease-77e8b",
        storageBucket: "rentelease-77e8b.firebasestorage.app",
        messagingSenderId: "502330410824",
        appId: "1:502330410824:web:1377840b0d2db9499b557d",
        measurementId: "G-8MN03GCQXP",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }
  
  // Initialize Hive
  await Hive.initFlutter();
  
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final GoRouter _router = GoRouter(
    initialLocation: '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/resume-builder',
        builder: (context, state) => const ResumeBuilderScreen(),
      ),
      GoRoute(
        path: '/templates',
        builder: (context, state) => const TemplatesScreen(),
      ),
      GoRoute(
        path: '/suggestions',
        builder: (context, state) => const SuggestionsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => FirebaseService()),
        ChangeNotifierProvider(create: (_) => ApiService()),
      ],
      child: MaterialApp.router(
        title: 'Smart Resume Builder',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}