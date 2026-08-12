import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

import '../firebase_options.dart';
import 'personal_form_section.dart';
import 'kyc_form_section.dart';
import 'review_form_section.dart';

class RegisterMemberScreen extends StatefulWidget {
  const RegisterMemberScreen({super.key});

  @override
  State<RegisterMemberScreen> createState() => _RegisterMemberScreenState();
}

class _RegisterMemberScreenState extends State<RegisterMemberScreen> {
  // Add form key here
  final _formKey = GlobalKey<FormState>();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Controllers
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _dobController = TextEditingController();
  final _spouseController = TextEditingController();
  final _addressController = TextEditingController();
  final _incomeController = TextEditingController();
  final _emiController = TextEditingController();
  final _cibilController = TextEditingController();
  final _bankAccController = TextEditingController();
  final _ifscController = TextEditingController();

  // State Variables
  int _currentStep = 1;
  String _selectedGender = "Female";
  String? _selectedAddressProof;
  bool _isLoading = false;
  bool _obscurePassword = true;

  // Branch info from Field Officer
  String? _officerBranchId;
  String? _officerBranchName;
  String? _officerArea;
  bool _isLoadingOfficerData = false;

  Map<String, String?> _uploadedFiles = {
    'aadhaar_front': null,
    'aadhaar_back': null,
    'address_proof': null,
  };
  bool _isUploadingKYC = false;
  String? _uploadingKey;

  @override
  void initState() {
    super.initState();
    _fetchOfficerBranchData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _dobController.dispose();
    _spouseController.dispose();
    _addressController.dispose();
    _bankAccController.dispose();
    _ifscController.dispose();
    _incomeController.dispose();
    _emiController.dispose();
    _cibilController.dispose();
    super.dispose();
  }

  // ✅ FIXED: Query by uid field instead of document ID
  Future<void> _fetchOfficerBranchData() async {
    if (!mounted) return;

    setState(() => _isLoadingOfficerData = true);

    try {
      User? currentUser = _auth.currentUser;

      if (currentUser == null) {
        throw Exception("No user logged in");
      }

      String authUid = currentUser.uid;
      String? authEmail = currentUser.email;

      print('🔍 Fetching Field Officer data:');
      print('   Auth UID: $authUid');
      print('   Auth Email: $authEmail');

      // ✅ CRITICAL FIX: Query by 'uid' field, not document ID
      QuerySnapshot officerQuery = await _firestore
          .collection('users')
          .where('uid', isEqualTo: authUid)
          .limit(1)
          .get();

      if (officerQuery.docs.isEmpty) {
        print('⚠️ No user found with uid=$authUid, trying email...');

        // Fallback: try by email
        if (authEmail != null) {
          officerQuery = await _firestore
              .collection('users')
              .where('email', isEqualTo: authEmail)
              .limit(1)
              .get();
        }

        if (officerQuery.docs.isEmpty) {
          throw Exception("Your account is not set up in the system. Please contact admin.");
        }
      }

      // Get the officer data
      DocumentSnapshot officerDoc = officerQuery.docs.first;
      Map<String, dynamic>? officerData = officerDoc.data() as Map<String, dynamic>?;

      if (officerData == null) {
        throw Exception("Officer data is empty");
      }

      String? branchId = officerData['assignedBranchId']?.toString();
      String? branchName = officerData['assignedBranchName']?.toString();
      String? area = officerData['assignedArea']?.toString();

      print('✅ Field Officer Found:');
      print('   Document ID: ${officerDoc.id}');
      print('   Name: ${officerData['name']}');
      print('   Role: ${officerData['role']}');
      print('   Branch ID: $branchId');
      print('   Branch Name: $branchName');
      print('   Area: $area');

      // Check if branch is assigned
      if (branchId == null || branchId.isEmpty || branchId == '""') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "⚠️ You are not assigned to any branch.\n"
                    "Members will be created without branch assignment.",
                style: TextStyle(fontSize: 13),
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );

          setState(() {
            _officerBranchId = '';
            _officerBranchName = 'No Branch';
            _officerArea = '';
            _isLoadingOfficerData = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _officerBranchId = branchId;
          _officerBranchName = branchName ?? 'Unnamed Branch';
          _officerArea = area ?? '';
          _isLoadingOfficerData = false;
        });

        print('✅ Branch loaded: $_officerBranchName');
      }

    } catch (e) {
      print('❌ Error: $e');

      if (mounted) {
        setState(() => _isLoadingOfficerData = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _handleKYCUpload(String key, String? fileName) async {
    setState(() {
      _uploadingKey = key;
      _isUploadingKYC = true;
    });

    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      if (fileName != null && fileName.isNotEmpty) {
        _uploadedFiles[key] = fileName;
      } else {
        _uploadedFiles[key] = null;
      }
      _isUploadingKYC = false;
      _uploadingKey = null;
    });
  }

  Future<void> _sendWelcomeEmail(String memberEmail, String memberName, String password) async {
    try {
      String smtpUsername = 'alijameel2325@gmail.com';
      String smtpPassword = 'gicw qynv gnkg znsp';
      String smtpHost = 'smtp.gmail.com';
      int smtpPort = 587;

      final smtpServer = SmtpServer(
        smtpHost,
        port: smtpPort,
        username: smtpUsername,
        password: smtpPassword,
        ignoreBadCertificate: false,
        ssl: false,
        allowInsecure: true,
      );

      final message = Message()
        ..from = Address(smtpUsername, 'Microfinance System')
        ..recipients.add(memberEmail)
        ..subject = 'Welcome - Account Created'
        ..html = '''
          <html>
          <body>
            <h2>Hello $memberName,</h2>
            <p>Your account has been created.</p>
            <p><strong>Email:</strong> $memberEmail</p>
            <p><strong>Password:</strong> $password</p>
          </body>
          </html>
        ''';

      await send(message, smtpServer);
      print('✅ Email sent');
    } catch (e) {
      print('❌ Email error: $e');
    }
  }

  String _generateSlug(String text) {
    return text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  Future<void> _submitRegistration() async {
    if (_nameController.text.trim().isEmpty) {
      _showError("Name is required");
      return;
    }

    if (_emailController.text.trim().isEmpty) {
      _showError("Email is required");
      return;
    }

    if (_passwordController.text.trim().length < 6) {
      _showError("Password must be at least 6 characters");
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    FirebaseApp? tempApp;

    try {
      // Generate custom document ID (like mem_name_timestamp)
      String cleanName = _generateSlug(_nameController.text.trim());
      String memberDocId = "mem_${cleanName}_${DateTime.now().millisecondsSinceEpoch}";

      String email = _emailController.text.trim();
      String password = _passwordController.text.trim();

      // 1. Initialize Secondary App (CRITICAL: Prevents Logout of the Manager)
      tempApp = await Firebase.initializeApp(
        name: 'MemberCreator_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // 2. Create Firebase Auth Account via Secondary App
      UserCredential cred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      String authUid = cred.user!.uid; // Get the Firebase Auth UID

      // Clean up the temporary app
      await tempApp.delete();

      // 3. Prepare member data
      double income = double.tryParse(_incomeController.text.trim()) ?? 0.0;
      double emi = double.tryParse(_emiController.text.trim()) ?? 0.0;
      int cibil = int.tryParse(_cibilController.text.trim()) ?? 0;

      print('📝 Creating member with branch: $_officerBranchName');
      print('📄 Custom Document ID: $memberDocId');
      print('🔑 Firebase Auth UID: $authUid');

      // 4. Data for 'members' collection - Use custom document ID
      Map<String, dynamic> memberData = {
        'fullName': _nameController.text.trim(),
        'email': email,
        'phone': _phoneController.text.trim(),
        'dob': _dobController.text.trim(),
        'gender': _selectedGender,
        'spouse': _spouseController.text.trim(),
        'address': _addressController.text.trim(),
        'bankAccount': _bankAccController.text.trim(),
        'ifsc': _ifscController.text.trim(),
        'addressProofType': _selectedAddressProof,
        'kycFiles': _uploadedFiles,
        'registeredBy': _auth.currentUser?.uid ?? "System",
        'status': 'Pending Verification',
        'kycVerified': false,
        'monthlyIncome': income,
        'currentEmi': emi,
        'cibilScore': cibil,
        'age': _calculateAge(_dobController.text.trim()),
        'existingLoans': 0,
        'guarantorVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
        'userUid': authUid, // Store Firebase Auth UID here
        'assignedArea': _officerArea ?? '',
        'assignedBranchId': _officerBranchId ?? '',
        'assignedBranchName': _officerBranchName ?? '',
      };

      // Use custom document ID for members collection
      await _firestore.collection('members').doc(memberDocId).set(memberData);

      // 5. Data for 'users' collection - Use custom document ID
      await _firestore.collection('users').doc(memberDocId).set({
        'name': _nameController.text.trim(),
        'email': email,
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'role': 'Member',
        'status': 'Active',
        'uid': authUid, // ✅ CHANGED: Store Firebase Auth UID (not custom document ID)
        'cash_in_hand': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'password': password,
        'assignedArea': _officerArea ?? '',
        'assignedBranchId': _officerBranchId ?? '',
        'assignedBranchName': _officerBranchName ?? '',
      });

      print('✅ Member created successfully');
      print('   Document ID: $memberDocId');
      print('   Firebase Auth UID: $authUid');

      // 6. Send welcome email
      await _sendWelcomeEmail(
        email,
        _nameController.text.trim(),
        password,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _officerBranchName != null && _officerBranchName!.isNotEmpty
                  ? "✅ Member Registered!\nBranch: $_officerBranchName"
                  : "✅ Member Registered!",
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('❌ Error creating Firebase Auth account: $e');

      // Clean up temporary app if it exists
      if (tempApp != null) {
        try {
          await tempApp.delete();
        } catch (deleteError) {
          print('⚠️ Error deleting temp app: $deleteError');
        }
      }

      _showError("Error creating account: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  int _calculateAge(String dob) {
    if (dob.isEmpty) return 0;
    try {
      DateTime birthDate;
      if (dob.contains('/')) {
        List<String> parts = dob.split('/');
        if (parts.length == 3) {
          birthDate = DateTime.parse("${parts[2]}-${parts[1]}-${parts[0]}");
        } else {
          return 0;
        }
      } else {
        birthDate = DateTime.parse(dob);
      }

      final today = DateTime.now();
      int age = today.year - birthDate.year;
      if (today.month < birthDate.month ||
          (today.month == birthDate.month && today.day < birthDate.day)) {
        age--;
      }
      return age;
    } catch (e) {
      return 0;
    }
  }

  void _handleNextStep() {
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    } else {
      _submitRegistration();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => _currentStep > 1
              ? setState(() => _currentStep--)
              : Navigator.pop(context),
        ),
        title: Text(
          "New Registration",
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _isLoadingOfficerData
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              "Loading your information...",
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      )
          : Form( // Wrap with Form widget
        key: _formKey, // Add form key here
        child: Column(
          children: [
            _buildProgressStepper(),

            // Branch info banner
            if (_officerBranchName != null && _officerBranchName!.isNotEmpty && _officerBranchName != 'No Branch')
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D9488).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF0D9488).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.business, color: Color(0xFF0D9488), size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Members will be assigned to:",
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "$_officerBranchName${_officerArea != null && _officerArea!.isNotEmpty ? ' ($_officerArea)' : ''}",
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0D9488),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _buildCurrentStepContent(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 1:
        return PersonalFormSection(
          nameController: _nameController,
          phoneController: _phoneController,
          emailController: _emailController,
          passwordController: _passwordController,
          dobController: _dobController,
          spouseController: _spouseController,
          addressController: _addressController,
          incomeController: _incomeController,
          emiController: _emiController,
          cibilController: _cibilController,
          selectedGender: _selectedGender,
          obscurePassword: _obscurePassword,
          onPasswordVisibilityToggle: () => setState(() => _obscurePassword = !_obscurePassword),
          onGenderChanged: (val) => setState(() => _selectedGender = val!),
        );
      case 2:
        return KYCFormSection(
          bankAccController: _bankAccController,
          ifscController: _ifscController,
          selectedAddressProof: _selectedAddressProof,
          onAddressProofChanged: (val) => setState(() => _selectedAddressProof = val),
          uploadedFiles: _uploadedFiles,
          onUploadComplete: _handleKYCUpload,
          isUploading: _isUploadingKYC,
          uploadingKey: _uploadingKey,
        );
      case 3:
        return ReviewFormSection(
          name: _nameController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          dob: _dobController.text,
          spouse: _spouseController.text,
          address: _addressController.text,
          gender: _selectedGender,
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildProgressStepper() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        children: [
          _stepNode(1, "Personal"),
          _stepLine(1),
          _stepNode(2, "KYC"),
          _stepLine(2),
          _stepNode(3, "Review"),
        ],
      ),
    );
  }

  Widget _stepNode(int step, String label) {
    bool active = _currentStep >= step;
    return Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: active ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          child: Text(
            "$step",
            style: TextStyle(
              color: active ? Colors.white : Colors.grey,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  Widget _stepLine(int i) {
    return Expanded(
      child: Container(
        height: 2,
        color: _currentStep > i ? const Color(0xFF0F172A) : Colors.grey.shade200,
        margin: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _handleNextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
            _currentStep == 3 ? "Submit Registration" : "Next Step",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
