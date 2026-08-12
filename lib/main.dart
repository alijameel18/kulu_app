import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Ensure these files exist in your project folders
import 'ABM/abm_dashboard.dart';
import 'View/login_page.dart';
import 'branch/branch_manager_dashboard.dart';
import 'dashboard/role_based_dashboard.dart';
import 'districts/district_manager_dashboard.dart';
import 'field_officer/field_officer_dashboard.dart';
import 'firebase_options.dart';
import 'global_admin/global_admin_dashboard.dart';
import 'ceo/ceo_dashboard.dart';
import 'member/member_dashboard.dart';
import 'zonal/zonal_manager_dashboard.dart';

// Initialize app
Future<void> initializeApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('Firebase initialized successfully');
}

void main() async {
  await initializeApp();
  runApp(const FinCoreApp());
}

class FinCoreApp extends StatelessWidget {
  const FinCoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kulu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        primaryColor: const Color(0xFF0F172A), // Dark Navy
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          prefixIconColor: const Color(0xFF64748B),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF0F172A), width: 1.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            foregroundColor: Colors.white,
            elevation: 8,
            shadowColor: const Color(0xFF0F172A).withOpacity(0.3),
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}