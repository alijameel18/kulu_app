import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
// import 'package:toastification/toastification.dart';
import '../firebase_options.dart'; // Ensure your Firebase options file is here

class CreateManagerScreen extends StatefulWidget {
  const CreateManagerScreen({super.key, required String districtId, required String districtName});

  @override
  State<CreateManagerScreen> createState() => _CreateManagerScreenState();
}

class _CreateManagerScreenState extends State<CreateManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 🔥 SLUGGIFICATION: Converts "Moorthy Ram" to "mgr_moorthy_ram"
  String _generateMgrSlug(String name) {
    String slug = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    return "mgr_$slug";
  }

  // 📧 SMTP EMAIL LOGIC
  Future<void> _sendSMTPEmail(String email, String name, String password) async {
    String username = 'alijameel2325@gmail.com';
    String appPassword = 'gicw qynv gnkg znsp';
    final smtpServer = gmail(username, appPassword);

    final message = Message()
      ..from = Address(username, 'FinCore Finance')
      ..recipients.add(email)
      ..subject = 'Manager Credentials: $name'
      ..html = "<h3>Welcome to the leadership team, $name!</h3>"
          "<p>Your account is ready. Login ID: <b>$email</b><br>"
          "Temporary Password: <b>$password</b></p>";

    try {
      await send(message, smtpServer);
    } catch (e) {
      debugPrint("SMTP Error: $e");
    }
  }

  Future<void> _handleCreateManager() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // Captured values for Toast message
    String managerName = _nameController.text.trim();
    String managerEmail = _emailController.text.trim();

    FirebaseApp? tempApp;

    try {
      String mgrDocId = _generateMgrSlug(managerName);
      String password = _passwordController.text.trim();

      // 1. Initialize Secondary App (Prevents current user logout)
      tempApp = await Firebase.initializeApp(
        name: 'ManagerCreatorApp',
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 2. Create Auth Account
      UserCredential cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: managerEmail,
        password: password,
      );

      // 3. Save to Firestore with Sluggified ID
      await _db.collection('users').doc(mgrDocId).set({
        'uid': cred.user!.uid,
        'name': managerName,
        'email': managerEmail,
        'phone': _phoneController.text.trim(),
        'role': 'Branch Manager',
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Send SMTP
      await _sendSMTPEmail(managerEmail, managerName, password);

      if (mounted) {
        // 🔥 PREMIUM BOTTOM TOAST DESIGN (5 SECONDS)
        // toastification.show(
        //   context: context,
        //   type: ToastificationType.success,
        //   style: ToastificationStyle.minimal, // Clean Fintech Style
        //   autoCloseDuration: const Duration(seconds: 5), // Lock to 5 seconds
        //   alignment: Alignment.bottomCenter, // Moved to bottom
        //   title: Text("Registration Successful",
        //       style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14)),
        //   description: Text("Manager $managerName is now active. Credentials emailed.",
        //       style: GoogleFonts.plusJakartaSans(fontSize: 12)),
        //   icon: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
        //   margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 30),
        //   borderRadius: BorderRadius.circular(15),
        //   showProgressBar: true,
        // );

        // Clear Fields - Do not navigate to Dashboard
        _nameController.clear();
        _emailController.clear();
        _phoneController.clear();
        _passwordController.clear();
      }
    } catch (e) {
      // if (mounted) {
      //   toastification.show(
      //     context: context,
      //     type: ToastificationType.error,
      //     style: ToastificationStyle.minimal,
      //     autoCloseDuration: const Duration(seconds: 5),
      //     alignment: Alignment.bottomCenter,
      //     title: Text("Error", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
      //     description: Text(e.toString(), style: GoogleFonts.plusJakartaSans(fontSize: 12)),
      //   );
      // }
    } finally {
      if (tempApp != null) await tempApp.delete();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color navy = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: navy, size: 20),
            onPressed: () => Navigator.pop(context)
        ),
        title: Text("Create Manager",
            style: GoogleFonts.plusJakartaSans(color: navy, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: CircleAvatar(radius: 40, child: Icon(Icons.person_add_rounded, size: 30))),
              const SizedBox(height: 30),

              _buildLabel("Manager Full Name"),
              _buildTextField(_nameController, "e.g. Moorthy", Icons.badge_outlined),
              const SizedBox(height: 16),

              _buildLabel("Official Email"),
              _buildTextField(_emailController, "email@fincore.com", Icons.alternate_email, type: TextInputType.emailAddress),
              const SizedBox(height: 16),

              _buildLabel("Phone Number"),
              _buildTextField(_phoneController, "10-digit mobile", Icons.phone_android, type: TextInputType.phone),
              const SizedBox(height: 16),

              _buildLabel("Access Password"),
              _buildPasswordField(),

              const SizedBox(height: 40),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI WIDGETS ---

  Widget _buildLabel(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(t, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blueGrey)),
  );

  Widget _buildTextField(TextEditingController ctrl, String hint, IconData icon, {TextInputType type = TextInputType.text}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 20),
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      ),
      validator: (v) => v!.isEmpty ? "Required" : null,
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.lock_outline, size: 20),
        suffixIcon: IconButton(
            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, size: 20),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword)
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      ),
      validator: (v) => v!.length < 6 ? "Min 6 chars" : null,
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleCreateManager,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
            : Text("Create Manager", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }
}