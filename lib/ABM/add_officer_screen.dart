import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import '../firebase_options.dart'; // Ensure this path is correct

class AddOfficerScreen extends StatefulWidget {
  // 🔥 DATA PASSED FROM DASHBOARD (To prevent Null Errors)
  final String branchId;
  final String branchName;

  const AddOfficerScreen({
    super.key,
    required this.branchId,
    required this.branchName,
  });

  @override
  State<AddOfficerScreen> createState() => _AddOfficerScreenState();
}

class _AddOfficerScreenState extends State<AddOfficerScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Controllers
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _routeController = TextEditingController();

  bool _sendCredentials = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 🔥 Matches your DB: Converts "Rajesh Verma" to "fo_rajesh_verma"
  String _generateSlug(String name) {
    String slug = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    return "fo_$slug";
  }

  // 📧 SMTP EMAIL LOGIC
  Future<void> _sendSMTPEmail(String email, String name, String password) async {
    String username = 'alijameel2325@gmail.com';
    String appPassword = 'gicw qynv gnkg znsp';

    final smtpServer = gmail(username, appPassword);
    final message = Message()
      ..from = Address(username, 'FinCore HR')
      ..recipients.add(email)
      ..subject = 'Welcome to the Team: Field Officer Account Created'
      ..html = '''
        <div style="font-family: sans-serif; padding: 20px; border: 1px solid #eee; border-radius: 12px;">
          <h2 style="color: #4338CA;">Congratulations, $name!</h2>
          <p>You have been officially registered as a <b>Field Officer</b> for <b>${widget.branchName}</b>.</p>
          <div style="background-color: #f8fafc; padding: 15px; border-radius: 8px; margin: 20px 0;">
            <p><b>Login ID:</b> $email</p>
            <p><b>Password:</b> $password</p>
          </div>
          <p>Please log in to the application to begin your field activities.</p>
        </div>
      ''';

    try {
      await send(message, smtpServer);
    } catch (e) {
      debugPrint("SMTP Error: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // 🚀 LOGIC: CREATE ACCOUNT & SAVE TO FIRESTORE
  // ---------------------------------------------------------------------------
  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    FirebaseApp? tempApp;

    try {
      String readableDocId = _generateSlug(_nameController.text);
      String email = _emailController.text.trim();
      String password = _passwordController.text.trim();

      // 1. Initialize Secondary App (CRITICAL: Prevents Logout of the Manager)
      tempApp = await Firebase.initializeApp(
        name: 'OfficerCreator_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 2. Create Firebase Auth Account via Secondary App
      UserCredential cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 3. Save to 'users' collection (Matching your exact screenshot fields)
      await _db.collection('users').doc(readableDocId).set({
        'uid': cred.user!.uid,
        'name': _nameController.text.trim(),
        'email': email,
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'assignedArea': _routeController.text.trim(), // 🔥 NEW FIELD SAVED HERE
        'role': 'Field Officer',
        'assignedBranchId': widget.branchId,
        'assignedBranchName': widget.branchName,
        'status': 'Active',
        'cash_in_hand': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Trigger SMTP
      if (_sendCredentials) {
        await _sendSMTPEmail(email, _nameController.text.trim(), password);
      }

      if (mounted) _showSuccess(readableDocId);

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (tempApp != null) await tempApp.delete();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color navy = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.close, color: Colors.black87), onPressed: () => Navigator.pop(context)),
        title: Text("New Officer Registration", style: GoogleFonts.plusJakartaSans(color: navy, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 30),

              _buildSectionLabel("Assignment"),
              _buildInfoCard("Assigning to Branch", widget.branchName, Icons.business),

              const SizedBox(height: 24),
              _buildSectionLabel("Officer Details"),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    _buildField("Full Name", _nameController, Icons.person_outline),
                    const Divider(),
                    _buildField("Phone", _phoneController, Icons.phone_outlined, isPhone: true),
                    const Divider(),
                    _buildField("Email ID", _emailController, Icons.email_outlined, isEmail: true),
                    const Divider(),
                    _buildField("Set Password", _passwordController, Icons.lock_outline, isPass: true),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              _buildSectionLabel("Address"),
              _buildLargeField("Residential Address", _addressController),

              const SizedBox(height: 32),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildHeader() => Center(child: CircleAvatar(radius: 50, backgroundColor: Colors.white, child: Icon(Icons.person_add_rounded, size: 40, color: Colors.indigo.shade400)));

  Widget _buildSectionLabel(String t) => Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(t.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)));

  Widget _buildInfoCard(String l, String v, IconData i) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFE0E7FF), borderRadius: BorderRadius.circular(12)), child: Row(children: [Icon(i, color: Colors.indigo), const SizedBox(width: 12), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: const TextStyle(fontSize: 10, color: Colors.indigo)), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))])]));

  Widget _buildField(String l, TextEditingController c, IconData i, {bool isPhone = false, bool isEmail = false, bool isPass = false}) {
    return TextFormField(
      controller: c, obscureText: isPass && _obscurePassword,
      keyboardType: isPhone ? TextInputType.phone : (isEmail ? TextInputType.emailAddress : TextInputType.text),
      decoration: InputDecoration(
          labelText: l, prefixIcon: Icon(i, size: 20), border: InputBorder.none,
          suffixIcon: isPass ? IconButton(icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscurePassword = !_obscurePassword)) : null
      ),
      validator: (v) => v!.isEmpty ? "Required" : null,
    );
  }


  Widget _buildLargeField(String l, TextEditingController c) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: TextField(controller: c, maxLines: 2, decoration: InputDecoration(hintText: l, border: InputBorder.none)));

  Widget _buildSubmitButton() => SizedBox(width: double.infinity, height: 58, child: ElevatedButton(onPressed: _isLoading ? null : _handleCreate, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Confirm Registration", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))));

  void _showSuccess(String id) => showDialog(context: context, builder: (ctx) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), content: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.check_circle, color: Colors.green, size: 60), const SizedBox(height: 20), const Text("Onboarding Done!", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), Text("ID: $id"), const SizedBox(height: 24), SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text("Done")))])));
}