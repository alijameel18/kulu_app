import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

// ⚠️ IMPORTANT: Import this. If you get an error here, run 'flutterfire configure' in terminal
// import '../firebase_options.dart';

class CreateCEOScreen extends StatefulWidget {
  const CreateCEOScreen({super.key});

  @override
  State<CreateCEOScreen> createState() => _CreateCEOScreenState();
}

class _CreateCEOScreenState extends State<CreateCEOScreen> {
  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  // State for toggles
  bool _sendEmailInvite = true;
  bool _require2FA = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text("Create CEO Account",
            style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        height: 100, width: 100,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                        ),
                        child: const Icon(Icons.person, size: 50, color: Color(0xFF94A3B8)),
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Color(0xFF0F172A), shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text("Upload Profile Picture", style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Form Fields
            _buildInputLabel("Full Name"),
            _buildTextField(controller: _nameController, hint: "e.g. Rajesh Kumar", icon: Icons.person_outline),
            const SizedBox(height: 16),

            _buildInputLabel("Email Address"),
            _buildTextField(controller: _emailController, hint: "ceo@fincore.com", icon: Icons.email_outlined),
            const SizedBox(height: 16),

            _buildInputLabel("Phone Number"),
            _buildTextField(controller: _phoneController, hint: "+91 98765 43210", icon: Icons.phone_outlined),
            const SizedBox(height: 32),

            Text("Security & Access", style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
            const SizedBox(height: 16),

            _buildInputLabel("Temporary Password"),
            _buildTextField(controller: _passwordController, hint: "••••••••", icon: Icons.lock_outline, isPassword: true),
            const SizedBox(height: 20),

            _buildSwitchTile(
              title: "Send Login Details via Email",
              subtitle: "The CEO will receive an email to set up their account.",
              value: _sendEmailInvite,
              onChanged: (v) => setState(() => _sendEmailInvite = v),
            ),
            const Divider(height: 24),
            _buildSwitchTile(
              title: "Require Two-Factor Auth (2FA)",
              subtitle: "Force 2FA on first login for extra security.",
              value: _require2FA,
              onChanged: (v) => setState(() => _require2FA = v),
            ),

            const SizedBox(height: 40),

            // 4. ACTION BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleCreateAndSend,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                  shadowColor: const Color(0xFF0F172A).withOpacity(0.4),
                ),
                child: _isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text("Create CEO Account", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🚀 LOGIC: FIREBASE + SMTP (WITH CUSTOM ID)
  // ---------------------------------------------------------------------------
  Future<void> _handleCreateAndSend() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty || _nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields"), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isLoading = true);

    FirebaseApp? tempApp;
    bool emailSent = false;
    String? errorMessage;

    try {
      // 1. Initialize Secondary App
      try {
        tempApp = await Firebase.initializeApp(
          name: 'tempApp_${DateTime.now().millisecondsSinceEpoch}',
          options: Firebase.app().options,
        );
      } catch (e) {
        tempApp = Firebase.app('tempApp');
      }

      // 2. Create User in Auth
      UserCredential userCredential = await FirebaseAuth.instanceFor(app: tempApp!).createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      String authUid = userCredential.user!.uid;

      // 3. GENERATE CUSTOM READABLE ID
      // Input: "Rajesh Kumar" -> Output: "ceo_rajesh_kumar"
      String cleanName = _nameController.text.trim().toLowerCase().replaceAll(' ', '_');
      String customDocId = "ceo_$cleanName";

      // 4. Save to Firestore with Custom ID
      await FirebaseFirestore.instance.collection('users').doc(customDocId).set({
        'uid': authUid, // 👈 Save the real Auth UID inside so we can find it later
        'docId': customDocId,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'role': 'CEO',
        'createdAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'requires2FA': _require2FA,
        'createdBy': FirebaseAuth.instance.currentUser?.uid ?? 'Admin',
      });

      // 5. Send Email
      if (_sendEmailInvite) {
        String username = 'alijameel2325@gmail.com';
        String password = 'gicw qynv gnkg znsp';

        final smtpServer = gmail(username, password);
        final message = Message()
          ..from = Address(username, 'FinCore Admin')
          ..recipients.add(_emailController.text.trim())
          ..subject = 'Welcome to FinCore - CEO Access'
          ..html = '''
            <h3>Welcome, ${_nameController.text}!</h3>
            <p>Your CEO account has been created.</p>
            <p><b>Login ID:</b> ${_emailController.text}</p>
            <p><b>Password:</b> ${_passwordController.text}</p>
            <br><p>Please login to the dashboard.</p>
          ''';

        try {
          await send(message, smtpServer);
          emailSent = true;
        } catch (e) {
          print("Email Error: $e");
        }
      }

      if (mounted) _showSuccessDialog(emailSent);

    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') errorMessage = "This email is already registered.";
      else if (e.code == 'weak-password') errorMessage = "Password is too weak.";
      else if (e.code == 'invalid-email') errorMessage = "Invalid email format.";
      else errorMessage = "Auth Error: ${e.message}";

    } catch (e) {
      errorMessage = "Error: $e";
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
      if (mounted) {
        setState(() => _isLoading = false);
        if (errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage), backgroundColor: Colors.red));
        }
      }
    }
  }

  void _showSuccessDialog(bool emailSent) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: Colors.green, size: 32),
            ),
            const SizedBox(height: 20),
            Text("CEO Account Created!", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Text(
                emailSent
                    ? "Credentials sent to ${_emailController.text}"
                    : "Account created (Email failed to send)",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: Colors.grey)
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text("Done", style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF475569))),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSwitchTile({required String title, required String subtitle, required bool value, required Function(bool) onChanged}) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, color: const Color(0xFF1E293B))),
              const SizedBox(height: 4),
              Text(subtitle, style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12)),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF0F172A),
        ),
      ],
    );
  }
}