import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../firebase_options.dart';

class AppColors {
  static const Color primaryDark = Color(0xFF1A1F3D);
  static const Color primaryAccent = Color(0xFF4C51C6);
  static const Color background = Color(0xFFF5F6FA);
  static const Color textDark = Color(0xFF2D3142);
  static const Color textGrey = Color(0xFF9E9E9E);
}

class CreateDMScreen extends StatefulWidget {
  const CreateDMScreen({Key? key, required String districtId, required String districtName}) : super(key: key);

  @override
  _CreateDMScreenState createState() => _CreateDMScreenState();
}

class _CreateDMScreenState extends State<CreateDMScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _generateSlug(String name) => "dm_${name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_')}";

  // 📧 OPTIMIZED: Background SMTP execution (Non-blocking)
  void _sendSMTPEmailInBackground(String recipientEmail, String managerName, String password) {
    // We don't await this in the main flow to avoid making the user wait 3-5 seconds
    Future.microtask(() async {
      String username = 'alijameel2325@gmail.com';
      String appPassword = 'gicw qynv gnkg znsp';
      final smtpServer = gmail(username, appPassword);

      final message = Message()
        ..from = Address(username, 'FinCore Management')
        ..recipients.add(recipientEmail)
        ..subject = 'District Manager Account Registered'
        ..html = '''
        <div style="font-family: sans-serif; padding: 20px; color: #333; border: 1px solid #eee; border-radius: 12px;">
          <h2 style="color: #1A1F3D;">Registration Successful</h2>
          <p>Dear <b>$managerName</b>,</p>
          <p>Your profile is registered. Details below:</p>
          <p><b>Login Email:</b> $recipientEmail</p>
          <p><b>Password:</b> $password</p>
          <p>Territory assignment is pending.</p>
        </div>
      ''';

      try {
        await send(message, smtpServer);
      } catch (e) {
        debugPrint("Background SMTP Error: $e");
      }
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    FirebaseApp? tempApp;
    const String secondaryAppName = 'DM_CREATOR';

    try {
      String readableId = _generateSlug(_nameController.text);
      String email = _emailController.text.trim();
      String password = _passwordController.text.trim();

      // 1. Faster Initialization: Check if already initialized
      try {
        tempApp = Firebase.app(secondaryAppName);
      } catch (e) {
        tempApp = await Firebase.initializeApp(
          name: secondaryAppName,
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      // 2. Create Auth Account
      UserCredential cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 3. Save User Profile to 'users' collection
      await _db.collection('users').doc(readableId).set({
        'uid': cred.user!.uid,
        'name': _nameController.text.trim(),
        'email': email,
        'phone': _phoneController.text.trim(),
        'role': 'District Manager',
        'status': 'Active',
        'isAllocated': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Trigger Email in Background (Does NOT block the UI)
      _sendSMTPEmailInBackground(email, _nameController.text.trim(), password);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Success: Manager Profile Created"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, color: AppColors.textDark), onPressed: () => Navigator.pop(context)),
        title: const Text("Register District Manager", style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: CircleAvatar(radius: 50, backgroundColor: Colors.white, child: Icon(Icons.person_add_rounded, size: 50, color: AppColors.primaryAccent))),
              const SizedBox(height: 30),

              _buildSectionTitle("Personal Information"),
              const SizedBox(height: 15),
              _buildTextField(controller: _nameController, label: "Full Name", icon: Icons.person_outline),
              const SizedBox(height: 15),
              _buildTextField(controller: _phoneController, label: "Phone Number", icon: Icons.phone_outlined, inputType: TextInputType.phone),
              const SizedBox(height: 15),
              _buildTextField(controller: _emailController, label: "Email Address", icon: Icons.email_outlined, inputType: TextInputType.emailAddress),

              const SizedBox(height: 30),
              _buildSectionTitle("Security"),
              const SizedBox(height: 15),
              _buildTextField(controller: _passwordController, label: "Set Temporary Password", icon: Icons.lock_outline, isPassword: true),

              const SizedBox(height: 40),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String t) => Text(t, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryDark));

  Widget _buildTextField({required TextEditingController controller, required String label, required IconData icon, bool isPassword = false, TextInputType inputType = TextInputType.text}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.shade200)),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: inputType,
        decoration: InputDecoration(prefixIcon: Icon(icon, color: AppColors.primaryAccent), labelText: label, border: InputBorder.none, contentPadding: const EdgeInsets.all(16)),
        validator: (v) => v!.isEmpty ? "Required field" : null,
      ),
    );
  }

  Widget _buildSubmitButton() => SizedBox(
    width: double.infinity, height: 58,
    child: ElevatedButton(
      onPressed: _isLoading ? null : _submitForm,
      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), elevation: 0),
      child: _isLoading ? const SizedBox(height: 25, width: 25, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)) : const Text("Register Manager", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
    ),
  );
}