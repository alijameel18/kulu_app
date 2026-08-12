import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import your dashboards
import '../ABM/abm_dashboard.dart';
import '../branch/branch_manager_dashboard.dart';
import '../ceo/ceo_dashboard.dart';
import '../districts/district_manager_dashboard.dart';
import '../field_officer/field_officer_dashboard.dart';
import '../global_admin/global_admin_dashboard.dart';
import '../member/member_dashboard.dart';
import '../zonal/zonal_manager_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String selectedRole = 'Member';
  bool _isLoading = false;

  // Hardcoded Admin credentials
  final String _hardcodedGlobalAdminEmail = "admin@gmail.com";
  final String _hardcodedGlobalAdminPassword = "123456";

  final List<String> roles = [
    'Global Admin', 'CEO', 'Zonal Manager', 'District Manager',
    'Branch Manager', 'ABM', 'Field Officer', 'Member'
  ];

  Future<void> _handleLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError("Please fill all fields");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ---------------------------------------------------------
      // 1. HARDCODED GLOBAL ADMIN CHECK
      // ---------------------------------------------------------
      if (selectedRole == "Global Admin" &&
          email == _hardcodedGlobalAdminEmail &&
          password == _hardcodedGlobalAdminPassword) {
        _navigateToDashboard("Global Admin");
        return;
      }

      // ---------------------------------------------------------
      // 2. FIREBASE AUTHENTICATION (Sign In)
      // ---------------------------------------------------------
      UserCredential? userCredential;

      try {
        userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        // Handle Auth specific errors
        if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
          // Fallback: If Auth fails, check if user exists in Firestore manually
          // (Only for development/testing if you haven't created Auth users yet)
          // WARNING: This is less secure than proper Auth.
          bool manualAuthSuccess = await _checkFirestorePassword(email, password);
          if (manualAuthSuccess) {
            // If Firestore password matches, we proceed manually (without userCredential)
            print("⚠️ Auth failed but Firestore password matched. Proceeding manually.");
          } else {
            throw e; // Rethrow if both fail
          }
        } else {
          throw e;
        }
      }

      // ---------------------------------------------------------
      // 3. CHECK FIRESTORE ROLE
      // ---------------------------------------------------------
      QuerySnapshot userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        await _auth.signOut();
        _showError("Login Failed: Email not found in database.");
        setState(() => _isLoading = false);
        return;
      }

      // Get user data
      var doc = userQuery.docs.first;
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      // Verify Role
      String dbRole = data['role']?.toString() ?? "";

      // Case-insensitive comparison
      if (dbRole.toUpperCase() != selectedRole.toUpperCase()) {
        await _auth.signOut();
        _showError("Access Denied: You are registered as $dbRole, not $selectedRole.");
        setState(() => _isLoading = false);
        return;
      }

      // ---------------------------------------------------------
      // 4. SUCCESS
      // ---------------------------------------------------------
      _navigateToDashboard(dbRole);

    } on FirebaseAuthException catch (e) {
      String msg = "Authentication failed.";
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        msg = "Incorrect Password or Email.";
      } else if (e.code == 'user-not-found') {
        msg = "User does not exist in Authentication system.";
      } else if (e.code == 'too-many-requests') {
        msg = "Too many attempts. Try again later.";
      }
      _showError(msg);
    } catch (e) {
      _showError("Error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Helper: Checks password directly in Firestore (Development fallback)
  Future<bool> _checkFirestorePassword(String email, String password) async {
    try {
      final query = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        if (data['password'] == password) {
          return true;
        }
      }
    } catch (e) {
      print("Firestore fallback check failed: $e");
    }
    return false;
  }

  void _navigateToDashboard(String role) {
    if (!mounted) return;

    Widget dashboard;
    switch (role) {
      case "Global Admin": dashboard = const GlobalAdminDashboard(); break;
      case "CEO": dashboard = const CEODashboard(); break;
      case "Zonal Manager": dashboard = const ZonalManagerDashboard(); break;
      case "District Manager": dashboard = const DistrictManagerDashboard(); break;
      case "Branch Manager": dashboard = const BranchManagerDashboard(); break;
      case "ABM": dashboard = const ABMDashboard(); break;
      case "Field Officer": dashboard = const FieldOfficerDashboard(); break;
      case "Member": dashboard = const MemberDashboard(); break;
      default:
        _showError("Unknown role: $role");
        return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => dashboard),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Background Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.5,
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/img.png'),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.2),
                      const Color(0xFF0F172A).withOpacity(0.9),
                    ],
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Secure Access\nPortal.",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Login Form
          Positioned(
            top: size.height * 0.45,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      "Welcome Back",
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 25),

                    // Role Selector
                    _buildRoleDropdown(),
                    const SizedBox(height: 16),

                    _buildInputField(
                      _emailController,
                      "Email (User ID)",
                      Icons.alternate_email_rounded,
                    ),
                    const SizedBox(height: 16),
                    _buildInputField(
                      _passwordController,
                      "Password",
                      Icons.lock_outline_rounded,
                      isPassword: true,
                    ),
                    const SizedBox(height: 24),

                    // Login Button
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                          "Log In",
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedRole,
          isExpanded: true,
          items: roles
              .map((r) => DropdownMenuItem(
            value: r,
            child: Text(
              r,
              style: GoogleFonts.inter(color: const Color(0xFF0F172A)),
            ),
          ))
              .toList(),
          onChanged: (v) => setState(() => selectedRole = v!),
        ),
      ),
    );
  }

  Widget _buildInputField(
      TextEditingController controller,
      String hint,
      IconData icon,
      {bool isPassword = false}) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: Colors.grey),
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF64748B)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF0F172A), width: 2),
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
      style: GoogleFonts.inter(color: const Color(0xFF0F172A)),
    );
  }
}