import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Ensure this import points to your actual LoanApplication model file
import 'LoanRequestsListScreen.dart';

class VerifyLoanEligibilityScreen extends StatefulWidget {
  final LoanApplication application;

  const VerifyLoanEligibilityScreen({
    Key? key,
    required this.application,
  }) : super(key: key);

  @override
  _VerifyLoanEligibilityScreenState createState() => _VerifyLoanEligibilityScreenState();
}

class _VerifyLoanEligibilityScreenState extends State<VerifyLoanEligibilityScreen> {
  late double _approvedAmount;
  late double _maxEligible;
  late double _requested;
  LoanApplication? _application;

  bool _isLoading = true;
  String _rejectionReason = '';
  bool _isProcessing = false;
  String? _groupName;
  String? _officerName;

  @override
  void initState() {
    super.initState();
    // Initialize defaults to prevent UI crashes before data loads
    _maxEligible = widget.application.maxEligibleAmount > 10000
        ? widget.application.maxEligibleAmount
        : 10000;
    _requested = widget.application.loanAmount;
    _approvedAmount = widget.application.recommendedAmount.clamp(10000, _maxEligible);

    _loadRealTimeData();
  }

  Future<void> _loadRealTimeData() async {
    setState(() => _isLoading = true);

    try {
      print("Fetching member data for ID: ${widget.application.memberId}");

      // 1. Fetch Member Data
      DocumentSnapshot memberDoc = await FirebaseFirestore.instance
          .collection('members')
          .doc(widget.application.memberId)
          .get();

      // 2. Fetch Group Data
      DocumentSnapshot? groupDoc;
      if (widget.application.groupId.isNotEmpty) {
        groupDoc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.application.groupId)
            .get();
      }

      // 3. Fetch Officer Data
      DocumentSnapshot? officerDoc;
      if (widget.application.officerId.isNotEmpty) {
        officerDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.application.officerId)
            .get();
      }

      if (!mounted) return;

      LoanApplication enrichedApp = widget.application;

      if (memberDoc.exists) {
        final data = memberDoc.data() as Map<String, dynamic>;

        // Robust Data Parsing
        int? age = _parseInt(data['age']);
        if ((age == null || age == 0) && data['dob'] != null) {
          age = _calculateAge(data['dob'].toString());
        }

        // Check both camelCase and snake_case for CIBIL
        int cibil = _parseInt(data['cibilScore']) ?? _parseInt(data['cibil_score']) ?? 0;

        // Income & EMI
        double? income = _parseDouble(data['monthlyIncome']);
        double? emi = _parseDouble(data['currentEmi']);

        // KYC Status check
        bool kycStatus = data['status'] == 'Verified' ||
            data['kycVerified'] == true ||
            data['kyc_verified'] == true;

        enrichedApp = widget.application.copyWith(
          memberPhoto: data['photoUrl'] ?? data['photo'] ?? data['profileImage'],
          monthlyIncome: income,
          currentEmi: emi,
          cibilScore: cibil,
          age: age,
          kycVerified: kycStatus,
          existingLoans: _parseInt(data['existingLoans']) ?? _parseInt(data['active_loans']) ?? 0,
          guarantorVerified: data['guarantorVerified'] ?? false,
        );
      }

      // Extract Group Name
      if (groupDoc != null && groupDoc.exists) {
        final gData = groupDoc.data() as Map<String, dynamic>;
        _groupName = gData['groupName'] ?? gData['name'] ?? 'Unknown Group';
      }

      // Extract Officer Name
      if (officerDoc != null && officerDoc.exists) {
        final oData = officerDoc.data() as Map<String, dynamic>;
        _officerName = oData['name'] ?? oData['fullName'] ?? 'Unknown Officer';
      }

      setState(() {
        _application = enrichedApp;

        // Recalculate Logic to ensure safety
        _maxEligible = enrichedApp.maxEligibleAmount > 10000
            ? enrichedApp.maxEligibleAmount
            : 10000;

        _requested = enrichedApp.loanAmount;

        // Ensure approved amount is within bounds (Min 10k, Max Eligible)
        double recAmount = enrichedApp.recommendedAmount;
        if(recAmount < 10000) recAmount = 10000;
        if(recAmount > _maxEligible) recAmount = _maxEligible;

        _approvedAmount = recAmount;

        _isLoading = false;
      });

    } catch (e) {
      print('Error loading real-time data: $e');
      if (!mounted) return;

      // Fallback to passed data
      setState(() {
        _application = widget.application;
        _isLoading = false;
      });
    }
  }

  // --- SAFE PARSING HELPERS ---

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value.replaceAll(',', ''));
    return null;
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value.replaceAll(',', ''));
    return null;
  }

  int _calculateAge(String dobString) {
    if (dobString.isEmpty) return 0;
    try {
      DateTime? dob;
      dobString = dobString.trim();

      // Handle "dd/mm/yyyy" or "dd-mm-yyyy"
      if (dobString.contains('/') || dobString.contains('-')) {
        String separator = dobString.contains('/') ? '/' : '-';
        List<String> parts = dobString.split(separator);

        if (parts.length == 3) {
          // Check if format is yyyy-mm-dd or dd-mm-yyyy
          if (parts[0].length == 4) {
            // YYYY-MM-DD
            dob = DateTime.parse(dobString.replaceAll('/', '-'));
          } else {
            // DD-MM-YYYY
            dob = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          }
        }
      } else {
        // Try direct parsing
        dob = DateTime.tryParse(dobString);
      }

      if (dob == null) return 0;

      final now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
        age--;
      }

      // Sanity check for age (e.g., if age is > 100 or < 0, it's likely a parsing error)
      if(age < 0 || age > 110) return 0;

      return age;
    } catch (e) {
      print("Error parsing DOB '$dobString': $e");
      return 0;
    }
  }

  // --- GUARANTOR VERIFICATION ---

  Future<void> _verifyGuarantor() async {
    if (_application == null) return;

    // Show verification dialog
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.person_search, color: const Color(0xFF0D9488)),
            const SizedBox(width: 12),
            const Text('Verify Guarantor'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Member: ${_application!.memberName}',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Have you verified the guarantor details?',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Verification Checklist:',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildChecklistItem('✓ Guarantor identity verified'),
                  _buildChecklistItem('✓ Guarantor documents checked'),
                  _buildChecklistItem('✓ Guarantor consent obtained'),
                  _buildChecklistItem('✓ Guarantor financial capacity confirmed'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
            ),
            icon: const Icon(Icons.check_circle, color: Colors.white),
            label: const Text(
              'Mark as Verified',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (result == true) {
      await _updateGuarantorStatus(true);
    }
  }

  Widget _buildChecklistItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey.shade700),
      ),
    );
  }

  Future<void> _updateGuarantorStatus(bool verified) async {
    setState(() => _isProcessing = true);

    try {
      // Update member document
      await FirebaseFirestore.instance
          .collection('members')
          .doc(_application!.memberId)
          .update({
        'guarantorVerified': verified,
        'guarantorVerifiedDate': FieldValue.serverTimestamp(),
        'guarantorVerifiedBy': _application!.officerId,
      });

      // Update local state
      setState(() {
        _application = _application!.copyWith(guarantorVerified: verified);
        _isProcessing = false;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            verified
                ? 'Guarantor verified successfully!'
                : 'Guarantor verification removed',
          ),
          backgroundColor: verified ? Colors.green : Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      setState(() => _isProcessing = false);
      _showErrorDialog('Failed to update guarantor status: $e');
    }
  }

  // --- BUSINESS LOGIC ---

  Future<void> _approveLoan() async {
    if (_application == null) return;

    if (_approvedAmount < 10000) {
      _showErrorDialog('Minimum loan amount is ₹10,000');
      return;
    }

    final confirm = await _showConfirmDialog(
      title: 'Confirm Approval',
      message: 'Approve loan of ₹${_approvedAmount.toInt()} for ${_application!.memberName}?',
    );

    if (confirm != true) return;

    setState(() => _isProcessing = true);

    try {
      await FirebaseFirestore.instance.collection('loan_requests').doc(_application!.id).update({
        'status': 'APPROVED',
        'approvedAmount': _approvedAmount,
        'approvedDate': FieldValue.serverTimestamp(),
        'reviewedDate': FieldValue.serverTimestamp(),
        'reviewedBy': _application!.officerId,
      });

      if (!mounted) return;
      setState(() => _isProcessing = false);

      Navigator.pop(context, {
        'status': 'APPROVED',
        'amount': _approvedAmount,
        'applicationId': _application!.id,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Loan of ₹${_approvedAmount.toInt()} approved!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showErrorDialog('Failed to approve loan: $e');
    }
  }

  Future<void> _rejectLoan() async {
    final reason = await _showRejectDialog();
    if (reason == null || reason.isEmpty) return;

    setState(() => _isProcessing = true);

    try {
      await FirebaseFirestore.instance.collection('loan_requests').doc(_application!.id).update({
        'status': 'REJECTED',
        'rejectionReason': reason,
        'rejectedDate': FieldValue.serverTimestamp(),
        'reviewedDate': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() => _isProcessing = false);

      Navigator.pop(context, {
        'status': 'REJECTED',
        'reason': reason,
        'applicationId': _application!.id,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loan application rejected'), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showErrorDialog('Failed to reject loan: $e');
    }
  }

  // --- DIALOGS ---

  Future<String?> _showRejectDialog() {
    String? selectedReason;
    final reasons = [
      'Insufficient credit score', 'Too many existing loans', 'Income not verified',
      'Guarantor not verified', 'Age criteria not met', 'Suspicious documents', 'Other'
    ];

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Application'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: reasons.length,
            itemBuilder: (ctx, i) => ListTile(
              title: Text(reasons[i]),
              onTap: () => Navigator.pop(context, reasons[i]),
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))],
      ),
    );
  }

  Future<bool?> _showConfirmDialog({required String title, required String message}) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
            child: const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text(message),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ));
  }

  // --- UI BUILD ---

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _application == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Loan Eligibility Check", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getRiskColor().withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _getRiskColor()),
            ),
            child: Text(_application!.riskLevel, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: _getRiskColor())),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileCard(),
                const SizedBox(height: 16),
                _buildFieldOfficerCard(),
                const SizedBox(height: 24),
                _buildCreditScoreSection(),
                const SizedBox(height: 24),

                // SYSTEM CHECKS
                Text("System Checks", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
                  child: Column(
                    children: [
                      _buildCheckItem("Age Criteria (21-55)", _application!.age != null && _application!.age! > 0 ? "${_application!.age} years" : "Not Available", _application!.age != null && _application!.age! >= 21 && _application!.age! <= 55),
                      const Divider(),
                      _buildCheckItem("KYC Verification", _application!.kycVerified == true ? "Verified" : "Pending", _application!.kycVerified == true),
                      const Divider(),
                      _buildCheckItem("Active Loans", _application!.existingLoans != null ? "${_application!.existingLoans} Existing" : "Unknown", _application!.existingLoans != null && _application!.existingLoans! <= 2),
                      const Divider(),
                      _buildClickableCheckItem(
                        "Guarantor Check",
                        _application!.guarantorVerified == true ? "Verified" : "Not Verified",
                        _application!.guarantorVerified == true,
                        onTap: _application!.guarantorVerified == true ? null : _verifyGuarantor,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // FINANCIAL SUMMARY
                Text("Financial Capacity", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildFinanceCard("Monthly Income", _application!.monthlyIncome != null ? "₹ ${_formatAmount(_application!.monthlyIncome!)}" : "N/A", Colors.green)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildFinanceCard("Current EMI", _application!.currentEmi != null ? "₹ ${_formatAmount(_application!.currentEmi!)}" : "N/A", Colors.orange)),
                  ],
                ),

                const SizedBox(height: 24),
                _buildSanctionSlider(),

                // AUTO APPROVAL BADGE
                if (_application!.isAutoApprovable)
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade200)),
                    child: Row(
                      children: [
                        Icon(Icons.verified, color: Colors.green.shade700),
                        const SizedBox(width: 12),
                        Expanded(child: Text("This application qualifies for auto-approval", style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.green.shade900))),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ACTION BUTTONS
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))]),
              child: _isProcessing
                  ? const Center(child: CircularProgressIndicator())
                  : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _rejectLoan,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text("Reject"),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _approveLoan,
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text("Approve & Disburse", style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0xFF0D9488),
            backgroundImage: _application!.memberPhoto != null && _application!.memberPhoto!.isNotEmpty ? NetworkImage(_application!.memberPhoto!) : null,
            child: _application!.memberPhoto == null ? Text(_application!.memberName.isNotEmpty ? _application!.memberName[0].toUpperCase() : 'M', style: const TextStyle(color: Colors.white, fontSize: 24)) : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_application!.memberName, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                Text("${_application!.loanType} • ID: ${_application!.id}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                if (_groupName != null) Text(_groupName!, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF0D9488), fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.blue.shade100)),
            child: Text("₹${_formatAmount(_requested)}", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue.shade800)),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldOfficerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.amber.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_pin, color: Colors.amber.shade800, size: 20),
              const SizedBox(width: 8),
              Text("Field Officer", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amber.shade900)),
            ],
          ),
          const SizedBox(height: 8),
          Text(_officerName ?? "ID: ${_application!.officerId}", style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
          if (_application!.fieldOfficerRemarks != null) ...[
            const SizedBox(height: 8),
            Text("Remarks: ${_application!.fieldOfficerRemarks!}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF334155))),
          ],
        ],
      ),
    );
  }

  Widget _buildCreditScoreSection() {
    int score = _application!.cibilScore ?? 0;
    if (score == 0) {
      return Container(
        width: double.infinity, padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(20)),
        child: Center(child: Text("CIBIL SCORE NOT AVAILABLE", style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold))),
      );
    }
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Text("CIBIL SCORE", style: GoogleFonts.plusJakartaSans(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 10),
          Text("$score", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          Text(_getCibilRating(score), style: GoogleFonts.plusJakartaSans(color: _getCibilColor(score), fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildCheckItem(String label, String status, bool isPass) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF334155))),
          Row(
            children: [
              Text(status, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: isPass ? Colors.green : Colors.red)),
              const SizedBox(width: 8),
              Icon(isPass ? Icons.check_circle : Icons.error, color: isPass ? Colors.green : Colors.red, size: 18),
            ],
          )
        ],
      ),
    );
  }

  // New clickable check item for guarantor
  Widget _buildClickableCheckItem(String label, String status, bool isPass, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF334155))),
                if (onTap != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.touch_app, size: 16, color: Colors.grey.shade400),
                ],
              ],
            ),
            Row(
              children: [
                Text(status, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: isPass ? Colors.green : Colors.red)),
                const SizedBox(width: 8),
                Icon(isPass ? Icons.check_circle : Icons.error, color: isPass ? Colors.green : Colors.red, size: 18),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFinanceCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
        ],
      ),
    );
  }

  Widget _buildSanctionSlider() {
    // 1. Determine Max Value (Must be at least 10,000 to avoid MinMaxError)
    double safeMax = _maxEligible > 10000 ? _maxEligible : 10000;

    // 2. Determine Current Value (Must be between 10,000 and safeMax)
    double safeValue = _approvedAmount.clamp(10000, safeMax);

    // 3. Determine Divisions
    int divisions = ((safeMax - 10000) / 1000).round();
    if(divisions <= 0) divisions = 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF0D9488).withOpacity(0.2)), boxShadow: [BoxShadow(color: const Color(0xFF0D9488).withOpacity(0.05), blurRadius: 15)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Sanction Amount", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
              Text("Max: ₹${_formatAmount(safeMax)}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 20),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(activeTrackColor: const Color(0xFF0D9488), thumbColor: const Color(0xFF0F172A)),
            child: Slider(
              value: safeValue,
              min: 10000,
              max: safeMax,
              divisions: divisions.clamp(1, 100),
              label: "₹${_formatAmount(safeValue)}",
              onChanged: (val) {
                setState(() => _approvedAmount = val);
              },
            ),
          ),
          Center(
            child: Text("Final Amount: ₹${_formatAmount(safeValue)}", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F766E))),
          ),
        ],
      ),
    );
  }

  // --- HELPERS ---

  String _formatAmount(double amount) {
    if (amount >= 100000) return "${(amount / 100000).toStringAsFixed(1)}L";
    if (amount >= 1000) return "${(amount / 1000).toStringAsFixed(1)}k";
    return amount.toStringAsFixed(0);
  }

  Color _getCibilColor(int score) => score >= 750 ? const Color(0xFF4ADE80) : (score >= 650 ? Colors.orange : Colors.red);
  String _getCibilRating(int score) => score >= 750 ? "Excellent" : (score >= 650 ? "Good" : (score >= 550 ? "Fair" : "Poor"));

  Color _getRiskColor() {
    switch (_application?.riskLevel) {
      case 'LOW': return Colors.green;
      case 'MEDIUM': return Colors.orange;
      case 'HIGH': return Colors.red;
      default: return Colors.grey;
    }
  }
}