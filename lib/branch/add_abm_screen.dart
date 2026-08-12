import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

// Ensure your firebase_options.dart is imported correctly
import '../firebase_options.dart';

class AddAbmScreen extends StatefulWidget {
  final String branchId;
  final String branchName;

  const AddAbmScreen({
    super.key,
    required this.branchId,
    required this.branchName,
  });

  @override
  State<AddAbmScreen> createState() => _AddAbmScreenState();
}

class _AddAbmScreenState extends State<AddAbmScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _empIdController = TextEditingController();

  // State
  bool _isSubmitting = false;
  bool _sendInvite = true;

  // Theme Colors
  final Color navy = const Color(0xFF0F172A);
  final Color indigo = const Color(0xFF1E3A8A);
  final Color bgSlate = const Color(0xFFF8FAFC);
  final Color slateText = const Color(0xFF64748B);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _empIdController.dispose();
    super.dispose();
  }

  // 🔥 ID Generator: "Priya Sharma" -> "abm_priya_sharma"
  String _generateReadableId(String name) {
    if (name.isEmpty) return "abm_${DateTime.now().millisecondsSinceEpoch}";
    String slug = name.trim().toLowerCase().replaceAll(' ', '_');
    return "abm_$slug";
  }

  // ---------------------------------------------------------------------------
  // 🚀 LOGIC: CREATE ABM ACCOUNT
  // ---------------------------------------------------------------------------
  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    FirebaseApp? tempApp;

    try {
      String name = _nameController.text.trim();
      String email = _emailController.text.trim();
      String abmDocId = _generateReadableId(name);
      String tempPass = "welcome123";

      // 1. Initialize Secondary App (Prevents Logout of current Branch Manager)
      const String secondaryAppName = 'ABM_Register_Worker';
      try {
        tempApp = Firebase.app(secondaryAppName);
      } catch (e) {
        tempApp = await Firebase.initializeApp(
          name: secondaryAppName,
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      // 2. Create Firebase Auth User
      UserCredential cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: email,
        password: tempPass,
      );

      // 3. Save to Firestore 'users' collection
      await FirebaseFirestore.instance.collection('users').doc(abmDocId).set({
        'uid': cred.user?.uid ?? "",
        'name': name,
        'email': email,
        'phone': _phoneController.text.trim(),
        'empId': _empIdController.text.trim(),
        'role': 'ABM',
        'status': 'Active',
        'assignedBranchId': widget.branchId,
        'assignedBranchName': widget.branchName,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Send Credentials via SMTP (Non-blocking)
      if (_sendInvite) {
        _sendSMTPEmail(email, name, tempPass);
      }

      // 5. 🔥 SHOW SUCCESS DIALOG
      if (mounted) {
        _showSuccessDialog(name, email);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Error: ${e.toString()}"),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _sendSMTPEmail(String email, String name, String password) async {
    String username = 'alijameel2325@gmail.com';
    String appPassword = 'gicw qynv gnkg znsp';
    final smtpServer = gmail(username, appPassword);

    final message = Message()
      ..from = Address(username, 'FinCore HR')
      ..recipients.add(email)
      ..subject = 'ABM Account Details - ${widget.branchName}'
      ..html = "<h3>Welcome $name!</h3><p>Your ID: $email<br>Temporary Pass: $password</p>";

    try { await send(message, smtpServer); } catch (e) { debugPrint(e.toString()); }
  }

  // ---------------------------------------------------------------------------
  // 💎 UI DESIGN
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgSlate,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: navy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Add Assistant Manager",
            style: GoogleFonts.plusJakartaSans(color: navy, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER PROFILE PIC
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
                      child: Icon(Icons.person_add_alt_1_rounded, size: 40, color: indigo),
                    ),
                    const SizedBox(height: 12),
                    Text("Provisioning Access for ${widget.branchName}",
                        style: GoogleFonts.plusJakartaSans(fontSize: 13, color: slateText, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              _buildSectionLabel("Employee Details"),
              _buildField("Full Name", _nameController, Icons.badge_outlined),
              const SizedBox(height: 16),
              _buildField("Employee ID", _empIdController, Icons.fingerprint_rounded),

              const SizedBox(height: 32),

              _buildSectionLabel("Contact Information"),
              _buildField("Email Address", _emailController, Icons.alternate_email_rounded, isEmail: true),
              const SizedBox(height: 16),
              _buildField("Phone Number", _phoneController, Icons.phone_android_rounded, isPhone: true),

              const SizedBox(height: 32),

              // SMTP TOGGLE
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: SwitchListTile.adaptive(
                  activeColor: indigo,
                  title: Text("Send Credentials via SMTP", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: navy)),
                  subtitle: Text("Auto-email temporary password", style: GoogleFonts.plusJakartaSans(fontSize: 12)),
                  value: _sendInvite,
                  onChanged: (v) => setState(() => _sendInvite = v),
                ),
              ),

              const SizedBox(height: 48),

              // SUBMIT BUTTON
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                      : Text("Create ABM Account", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI HELPERS ---

  Widget _buildSectionLabel(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12, left: 4),
    child: Text(t, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.bold, color: slateText, letterSpacing: 0.5)),
  );

  Widget _buildField(String label, TextEditingController ctrl, IconData icon, {bool isEmail = false, bool isPhone = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextFormField(
        controller: ctrl,
        keyboardType: isEmail ? TextInputType.emailAddress : (isPhone ? TextInputType.phone : TextInputType.text),
        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: slateText, fontSize: 14),
          prefixIcon: Icon(icon, color: indigo, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(18),
        ),
        validator: (v) => (v == null || v.isEmpty) ? "Required" : null,
      ),
    );
  }

  // --- PREMIUM SUCCESS DIALOG ---

  void _showSuccessDialog(String name, String email) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 70, width: 70,
                decoration: const BoxDecoration(color: Color(0xFFDCFCE7), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF15803D), size: 45),
              ),
              const SizedBox(height: 20),
              Text("Account Created!", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: GoogleFonts.plusJakartaSans(fontSize: 13, color: slateText, height: 1.5),
                  children: [
                    const TextSpan(text: "Manager "),
                    TextSpan(text: name, style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
                    const TextSpan(text: " is ready. Login details sent to "),
                    TextSpan(text: email, style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Close Dialog
                    Navigator.pop(context); // Back to previous page
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: navy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: const Text("Done", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}