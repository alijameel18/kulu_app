import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

// Ensure this path matches your project structure
import '../firebase_options.dart';

class CreateZonalManagerScreen extends StatefulWidget {
  const CreateZonalManagerScreen({super.key});

  @override
  State<CreateZonalManagerScreen> createState() => _CreateZonalManagerScreenState();
}

class _CreateZonalManagerScreenState extends State<CreateZonalManagerScreen> {
  // Input Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  // Selection State
  String? _selectedZoneId;
  String? _selectedZoneName;

  bool _isSubmitting = false;
  bool _sendEmailInvite = true;

  // Design Colors
  final Color primaryNavy = const Color(0xFF0F172A);
  final Color accentIndigo = const Color(0xFF6366F1);
  final Color slateBG = const Color(0xFFF8FAFC);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // 🔥 HELPER: Turns "Vikram Singh" into "zm_vikram_singh"
  String _generateReadableId(String name) {
    String slug = name.trim().toLowerCase().replaceAll(' ', '_');
    return "zm_$slug";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: slateBG,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: primaryNavy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Appoint Zonal Manager",
            style: GoogleFonts.plusJakartaSans(color: primaryNavy, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderWidget(),
            const SizedBox(height: 32),

            _buildLabel("Select Regional Zone"),
            _buildZoneDropdown(),

            const SizedBox(height: 24),

            _buildLabel("Personal Information"),
            _buildTextField(_nameController, "Full Name", Icons.person_outline_rounded),
            const SizedBox(height: 16),
            _buildTextField(_emailController, "Email Address", Icons.alternate_email_rounded),
            const SizedBox(height: 16),
            _buildTextField(_phoneController, "Phone Number", Icons.phone_android_rounded),

            const SizedBox(height: 32),

            _buildToggleOption(),

            const SizedBox(height: 40),

            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildHeaderWidget() {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: accentIndigo.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(Icons.verified_user_outlined, size: 40, color: accentIndigo),
          ),
          const SizedBox(height: 12),
          Text("Official Appointment of Zonal Leadership",
              style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: primaryNavy)),
  );

  Widget _buildZoneDropdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('zones').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LinearProgressIndicator();
        var zones = snapshot.data!.docs;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedZoneId,
              hint: const Text("Choose Target Zone"),
              isExpanded: true,
              items: zones.map((doc) {
                return DropdownMenuItem(
                  value: doc.id,
                  onTap: () => _selectedZoneName = doc['name'],
                  child: Text(doc['name']),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedZoneId = val),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String hint, IconData icon) {
    return TextField(
      controller: ctrl,
      style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      ),
    );
  }

  Widget _buildToggleOption() {
    return SwitchListTile.adaptive(
      title: Text("Send Welcome Email",
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: const Text("Credentials will be sent via SMTP"),
      value: _sendEmailInvite,
      activeColor: primaryNavy,
      onChanged: (v) => setState(() => _sendEmailInvite = v),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _handleSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryNavy,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white)
            : Text("Create Zonal Manager",
            style: GoogleFonts.plusJakartaSans(color: Colors.white,  fontSize: 16)),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🚀 LOGIC: ACCOUNT CREATION & SMTP EMAIL
  // ---------------------------------------------------------------------------

  Future<void> _handleSubmit() async {
    if (_selectedZoneId == null || _nameController.text.isEmpty || _emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("All fields are mandatory")));
      return;
    }

    setState(() => _isSubmitting = true);
    FirebaseApp? tempApp;

    try {
      // 1. Generate Readable ID
      String readableDocId = _generateReadableId(_nameController.text);

      // 2. Secondary App (Prevents Logout of current CEO session)
      tempApp = await Firebase.initializeApp(
        name: 'ZM_CREATOR_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 3. Create Firebase Auth Account
      UserCredential cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: "password123", // Temporary password
      );

      // 4. Save to 'users' collection with Readable ID
      await FirebaseFirestore.instance.collection('users').doc(readableDocId).set({
        'uid': cred.user!.uid,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'role': 'Zonal Manager',
        'assignedZoneId': _selectedZoneId,
        'assignedZoneName': _selectedZoneName,
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 5. Link Manager to the 'zones' collection
      await FirebaseFirestore.instance.collection('zones').doc(_selectedZoneId).update({
        'managerId': readableDocId,
        'managerName': _nameController.text.trim(),
      });

      // 6. Send Invitation Email via SMTP
      if (_sendEmailInvite) {
        await _sendSMTPEmail();
      }

      if (mounted) _showSuccess();

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (tempApp != null) await tempApp.delete();
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _sendSMTPEmail() async {
    // 🔥 YOUR GMAIL CREDENTIALS
    String username = 'alijameel2325@gmail.com';
    String password = 'gicw qynv gnkg znsp'; // App Password

    final smtpServer = gmail(username, password);

    final message = Message()
      ..from = Address(username, 'FinCore Management')
      ..recipients.add(_emailController.text.trim())
      ..subject = 'Appointment: Zonal Manager - $_selectedZoneName'
      ..html = '''
        <div style="font-family: sans-serif; padding: 20px; border: 1px solid #eee; border-radius: 10px;">
          <h2 style="color: #0F172A;">Congratulations, ${_nameController.text}!</h2>
          <p>You have been officially appointed as the <b>Zonal Manager</b> for the region: <b>$_selectedZoneName</b>.</p>
          <div style="background: #f8fafc; padding: 15px; border-radius: 8px;">
            <p style="margin: 0;"><b>Login ID:</b> ${_emailController.text.trim()}</p>
            <p style="margin: 5px 0 0 0;"><b>Temporary Password:</b> password123</p>
          </div>
          <p>Please log in to the application and begin managing your region.</p>
          <p style="color: #64748B; font-size: 12px;">FinCore Executive Office</p>
        </div>
      ''';

    try {
      await send(message, smtpServer);
    } catch (e) {
      debugPrint("SMTP Error: $e");
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Icon(Icons.mark_email_read_rounded, color: Colors.green, size: 50),
        content: Text("Account created and invitation email sent to ${_emailController.text}.", textAlign: TextAlign.center),
        actions: [
          Center(
            child: TextButton(
                onPressed: () { Navigator.pop(ctx); Navigator.pop(context); },
                child: const Text("Done", style: TextStyle(fontWeight: FontWeight.bold))
            ),
          )
        ],
      ),
    );
  }
}