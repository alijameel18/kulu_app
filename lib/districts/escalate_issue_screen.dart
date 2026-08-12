import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EscalateIssueScreen extends StatefulWidget {
  const EscalateIssueScreen({Key? key}) : super(key: key);

  @override
  _EscalateIssueScreenState createState() => _EscalateIssueScreenState();
}

class _EscalateIssueScreenState extends State<EscalateIssueScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Form State
  String _selectedUrgency = 'Medium';
  String? _selectedCategory;
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  bool _isSubmitting = false;

  final List<String> _categories = [
    'Fraud / Embezzlement',
    'Operational Blockers',
    'Staff Misconduct',
    'Regulatory Issue',
    'Fund Shortage',
    'Other'
  ];

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 🚀 FIREBASE LOGIC: SUBMIT ESCALATION (FULLY DYNAMIC)
  // ---------------------------------------------------------------------------
  Future<void> _handleEscalation() async {
    // 1. Validation
    if (_subjectController.text.isEmpty ||
        _selectedCategory == null ||
        _descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill all fields before escalating."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 2. Get Current User
      User? user = _auth.currentUser;
      if (user == null) {
        throw "No authenticated user found. Please login again.";
      }

      // 3. Initialize user data with defaults
      String senderName = user.displayName ?? "Unknown User";
      String senderEmail = user.email ?? "No Email";
      String senderRole = "User";
      String senderPhone = "N/A";
      String? districtId;
      String? districtName;

      // 4. Try to fetch user document from Firestore
      try {
        DocumentSnapshot userDoc = await _db.collection('users').doc(user.uid).get();

        if (userDoc.exists) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          senderName = userData['name'] ?? senderName;
          senderEmail = userData['email'] ?? senderEmail;
          senderRole = userData['role'] ?? senderRole;
          senderPhone = userData['phone'] ?? senderPhone;
        }
      } catch (e) {
        print("Could not fetch user document: $e");
      }

      // 5. Try to find district assignment from members collection
      try {
        QuerySnapshot memberQuery = await _db
            .collection('members')
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();

        if (memberQuery.docs.isNotEmpty) {
          var memberData = memberQuery.docs.first.data() as Map<String, dynamic>;
          districtId = memberData['districtId'];

          // Fetch district name if districtId exists
          if (districtId != null && districtId.isNotEmpty) {
            DocumentSnapshot districtDoc = await _db
                .collection('districts')
                .doc(districtId)
                .get();

            if (districtDoc.exists) {
              var districtData = districtDoc.data() as Map<String, dynamic>;
              districtName = districtData['name'];
            }
          }
        }
      } catch (e) {
        print("Could not fetch district info: $e");
      }

      // 6. Prepare Escalation Data
      String escalationId = "esc_${DateTime.now().millisecondsSinceEpoch}";

      Map<String, dynamic> escalationData = {
        'id': escalationId,
        'senderId': user.uid,
        'senderName': senderName,
        'senderEmail': senderEmail,
        'senderRole': senderRole,
        'senderPhone': senderPhone,
        'districtId': districtId ?? "N/A",
        'districtName': districtName ?? "N/A",
        'subject': _subjectController.text.trim(),
        'category': _selectedCategory,
        'urgency': _selectedUrgency,
        'description': _descriptionController.text.trim(),
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // 7. Save to Firestore
      await _db.collection('escalations').doc(escalationId).set(escalationData);

      if (mounted) {
        _showSuccessToast(escalationId);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Submission Error: $e"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessToast(String ticketId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: Colors.greenAccent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Issue Escalated Successfully! Ticket: #${ticketId.substring(4, 14)}",
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Escalate to HQ",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroBanner(),
            const SizedBox(height: 30),

            _buildSectionLabel("Urgency Level"),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildUrgencyBtn("Low", Colors.blue),
                const SizedBox(width: 12),
                _buildUrgencyBtn("Medium", Colors.orange),
                const SizedBox(width: 12),
                _buildUrgencyBtn("Critical", Colors.red),
              ],
            ),

            const SizedBox(height: 30),
            _buildCategoryDropdown(),

            const SizedBox(height: 20),
            _buildTextField(
              controller: _subjectController,
              label: "Subject",
              hint: "Brief summary of the issue",
              icon: Icons.title,
            ),

            const SizedBox(height: 20),
            _buildTextField(
              controller: _descriptionController,
              label: "Description",
              hint: "Provide detailed information about the issue...",
              icon: Icons.description,
              maxLines: 6,
            ),

            const SizedBox(height: 40),
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.white10,
            child: Icon(Icons.security, color: Colors.amber),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              "This creates a high-priority ticket directly on the CEO's dashboard.",
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUrgencyBtn(String label, Color color) {
    bool isSelected = _selectedUrgency == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedUrgency = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.grey.shade200,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          hint: const Text("Select Issue Category"),
          isExpanded: true,
          items: _categories
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (v) => setState(() => _selectedCategory = v),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _handleEscalation,
        style: ElevatedButton.styleFrom(
          backgroundColor: _getUrgencyColor(),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 2,
        ),
        child: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
            : const Text(
          "SUBMIT ESCALATION",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Color _getUrgencyColor() {
    if (_selectedUrgency == 'Critical') return Colors.red;
    if (_selectedUrgency == 'Medium') return Colors.orange;
    return Colors.blue;
  }

  Widget _buildSectionLabel(String t) => Text(
    t,
    style: const TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 13,
      color: Colors.blueGrey,
    ),
  );
}