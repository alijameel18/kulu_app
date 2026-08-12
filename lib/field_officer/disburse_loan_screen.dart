import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

// =========================================================
// SCREEN 1: LIST OF APPROVED LOANS (Entry Point)
// =========================================================

class LoanDisbursementListScreen extends StatefulWidget {
  const LoanDisbursementListScreen({super.key});

  @override
  State<LoanDisbursementListScreen> createState() => _LoanDisbursementListScreenState();
}

class _LoanDisbursementListScreenState extends State<LoanDisbursementListScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Map<String, dynamic>> _approvedLoans = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadApprovedLoans();
  }

  Future<void> _loadApprovedLoans() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        print('No user logged in');
        setState(() => _isLoading = false);
        return;
      }

      print('Loading approved loans for user: ${currentUser.uid}');

      // Query with correct case - "APPROVED"
      final loansQuery = await _firestore
          .collection('loan_requests')
          .where('status', isEqualTo: 'APPROVED')
          .orderBy('approvedDate', descending: true)
          .get();

      print('Found ${loansQuery.docs.length} approved loans');

      _approvedLoans = loansQuery.docs.map((doc) {
        final data = doc.data();
        print('Processing document: ${doc.id}');

        return {
          'id': doc.id,
          'memberId': data['memberId'] ?? '',
          'memberName': data['memberName'] ?? data['borrowerName'] ?? 'Unknown',
          'requestedAmount': data['totalGroupRequested'] ?? data['LoanAmount'] ?? data['loanAmount'] ?? 0.0,
          'approvedAmount': data['approvedAmount'] ?? 0.0,
          'purpose': data['purpose'] ?? 'General',
          'approvedBy': data['approvedBy'] ?? data['reviewedBy'] ?? '',
          'approvedDate': data['approvedDate'] ?? data['reviewedDate'] ?? Timestamp.now(),
          'memberPhone': data['memberPhone'] ?? data['phone'] ?? '',
          'interestRate': data['interestRate'] ?? 12.0,
          'tenure': data['tenureMonths'] ?? data['tenure'] ?? 12,
          'repaymentFrequency': data['repaymentFrequency'] ?? 'Monthly',
        };
      }).toList();

      print('Processed ${_approvedLoans.length} loans');
      setState(() => _isLoading = false);

    } catch (e) {
      print('Error loading approved loans: $e');
      setState(() => _isLoading = false);
      _showError('Error loading loans: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredLoans {
    if (_searchQuery.isEmpty) return _approvedLoans;

    return _approvedLoans.where((loan) {
      final name = (loan['memberName']?.toString() ?? '').toLowerCase();
      final phone = (loan['memberPhone']?.toString() ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || phone.contains(query);
    }).toList();
  }

  Widget _buildLoanCard(Map<String, dynamic> loan) {
    final amount = (loan['approvedAmount'] ?? 0) > 0
        ? loan['approvedAmount']
        : loan['requestedAmount'];

    final memberName = loan['memberName']?.toString() ?? 'Unknown';
    final purpose = loan['purpose']?.toString() ?? 'General';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DisburseLoanScreen(
                loanId: loan['id'],
                loanData: loan,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF0D9488),
                child: Text(
                  memberName.isNotEmpty ? memberName[0].toUpperCase() : 'U',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memberName,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      purpose,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹ ${NumberFormat('#,##0').format(_safeDouble(amount))}',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Approved',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _safeDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Approved Loans',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: const Color(0xFF0F172A),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by name or phone...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredLoans.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline, size: 60, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No approved loans found',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadApprovedLoans,
                    child: const Text('Refresh'),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filteredLoans.length,
              itemBuilder: (context, index) {
                return _buildLoanCard(_filteredLoans[index]);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadApprovedLoans,
        backgroundColor: const Color(0xFF0D9488),
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}

// =========================================================
// SCREEN 2: DETAIL DISBURSEMENT SCREEN
// =========================================================

class DisburseLoanScreen extends StatefulWidget {
  final String loanId;
  final Map<String, dynamic> loanData;

  const DisburseLoanScreen({super.key, required this.loanId, required this.loanData});

  @override
  State<DisburseLoanScreen> createState() => _DisburseLoanScreenState();
}

class _DisburseLoanScreenState extends State<DisburseLoanScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int _selectedMode = 0; // 0: Cash, 1: Cheque (Bank Transfer REMOVED)
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _refNumberController = TextEditingController();
  final TextEditingController _chequeDateController = TextEditingController();

  bool _isLoading = false;

  late double _approvedAmount;
  late double _processingFee;
  late double _insurance;
  late double _netPayable;

  // REMOVED Bank Transfer - Only Cash and Cheque
  final List<Map<String, dynamic>> _paymentModes = [
    {'title': 'Cash Handover', 'icon': Icons.money, 'subtitle': 'Physical Cash'},
    {'title': 'Cheque', 'icon': Icons.sticky_note_2_outlined, 'subtitle': 'Draft/Cheque'},
  ];

  @override
  void initState() {
    super.initState();
    _calculateFinancials();
  }

  void _calculateFinancials() {
    _approvedAmount = _safeDouble(widget.loanData['approvedAmount']);
    if (_approvedAmount == 0) {
      _approvedAmount = _safeDouble(widget.loanData['requestedAmount']);
    }
    _processingFee = _approvedAmount * 0.02;
    _insurance = 500.0;
    _netPayable = _approvedAmount - _processingFee - _insurance;
  }

  double _safeDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;
    }
    return 0.0;
  }

  // Calculate next due date based on repayment frequency
  DateTime _calculateNextDueDate() {
    final repaymentFrequency = widget.loanData['repaymentFrequency'] ?? 'Monthly';
    final now = DateTime.now();

    if (repaymentFrequency == 'Weekly') {
      // Next due date is 7 days from now
      return now.add(const Duration(days: 7));
    } else {
      // Monthly - next due date is 1 month from now
      return DateTime(now.year, now.month + 1, now.day);
    }
  }

  Future<void> _disburseLoan() async {
    if (_pinController.text.length != 4) {
      _showError("Please enter 4-digit PIN");
      return;
    }

    // Validation based on selected mode
    if (_selectedMode == 1) {
      // Cheque validation
      if (_refNumberController.text.isEmpty || _chequeDateController.text.isEmpty) {
        _showError("Please enter Cheque Number & Date");
        return;
      }
    }
    // Cash doesn't need additional validation

    setState(() => _isLoading = true);

    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        _showError("User not logged in");
        setState(() => _isLoading = false);
        return;
      }

      // Get officer data
      final officerDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      final officerData = officerDoc.data();

      // Create transaction ID
      final transactionId = 'txn_${DateTime.now().millisecondsSinceEpoch}';
      final paymentMode = _paymentModes[_selectedMode]['title'];

      // Calculate next due date based on repayment frequency
      final nextDueDate = _calculateNextDueDate();
      final repaymentFrequency = widget.loanData['repaymentFrequency'] ?? 'Monthly';

      print('💰 DISBURSEMENT DETAILS');
      print('Payment Mode: $paymentMode');
      print('Repayment Frequency: $repaymentFrequency');
      print('Next Due Date: ${DateFormat('dd MMM yyyy').format(nextDueDate)}');

      // Prepare update data based on payment mode
      Map<String, dynamic> disbursementData = {
        'status': 'disbursed',
        'disbursedAmount': _netPayable,
        'disbursedDate': FieldValue.serverTimestamp(),
        'paymentMode': paymentMode,
        'transactionId': transactionId,
        'disbursedBy': currentUser.uid,
        'disbursedByName': officerData?['name'] ?? 'Field Officer',
        'nextDueDate': Timestamp.fromDate(nextDueDate),
        'repaymentFrequency': repaymentFrequency,
      };

      // Add mode-specific fields
      if (_selectedMode == 1) {
        // Cheque
        disbursementData['chequeNumber'] = _refNumberController.text;
        disbursementData['chequeDate'] = _chequeDateController.text;
      }
      // Cash doesn't need additional fields

      // Update loan status to 'disbursed' in loan_requests
      await _firestore.collection('loan_requests').doc(widget.loanId).update(disbursementData);

      // Create a loan document in 'loans' collection
      final loanData = {
        'loanId': widget.loanId,
        'memberId': widget.loanData['memberId'],
        'memberName': widget.loanData['memberName'] ?? 'Unknown',
        'loanAmount': _approvedAmount,
        'disbursedAmount': _netPayable,
        'interestRate': widget.loanData['interestRate'] ?? 12.0,
        'tenureMonths': widget.loanData['tenure'] ?? 12,
        'repaymentFrequency': repaymentFrequency,
        'monthlyEmi': _calculateEMI(),
        'amountPaid': 0.0,
        'amountDue': _approvedAmount + (_approvedAmount * (widget.loanData['interestRate'] ?? 12.0) / 100),
        'nextDueDate': Timestamp.fromDate(nextDueDate),
        'status': 'active',
        'disbursementDate': FieldValue.serverTimestamp(),
        'disbursedBy': currentUser.uid,
        'paymentMode': paymentMode,
        'transactionId': transactionId,
        'assignedOfficerId': currentUser.uid,
        'assignedOfficerName': officerData?['name'] ?? 'Field Officer',
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Add mode-specific fields to loans collection
      if (_selectedMode == 1) {
        loanData['chequeNumber'] = _refNumberController.text;
        loanData['chequeDate'] = _chequeDateController.text;
      }

      // Create loan document in loans collection
      await _firestore.collection('loans').doc(widget.loanId).set(loanData);

      // Create disbursement transaction record
      final disburseTransaction = {
        'transactionId': transactionId,
        'loanId': widget.loanId,
        'memberId': widget.loanData['memberId'],
        'memberName': widget.loanData['memberName'] ?? 'Unknown',
        'type': 'disbursement',
        'amount': _netPayable,
        'date': FieldValue.serverTimestamp(),
        'description': 'Loan disbursement - ${widget.loanData['purpose'] ?? 'General'}',
        'mode': paymentMode,
        'status': 'completed',
        'processedBy': currentUser.uid,
        'processedByName': officerData?['name'] ?? 'Field Officer',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('transactions').doc(transactionId).set(disburseTransaction);

      // Update member's hasActiveLoan status
      final memberId = widget.loanData['memberId'];
      if (memberId != null && memberId.isNotEmpty) {
        await _firestore.collection('members').doc(memberId).update({
          'hasActiveLoan': true,
          'activeLoanId': widget.loanId,
          'nextDueDate': Timestamp.fromDate(nextDueDate),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Update officer's dashboard after successful disbursement
      await _updateOfficerDashboard(currentUser.uid, _netPayable);

      print('✅ Disbursement completed successfully');

      // Show success
      setState(() => _isLoading = false);
      _showSuccessDialog(transactionId, nextDueDate);

    } catch (e) {
      print('❌ Error disbursing loan: $e');
      setState(() => _isLoading = false);
      _showError("Failed to disburse loan: $e");
    }
  }

  Future<void> _updateOfficerDashboard(String officerId, double disbursedAmount) async {
    try {
      final officerRef = _firestore.collection('users').doc(officerId);

      // Get current values
      final officerDoc = await officerRef.get();
      final data = officerDoc.data() ?? {};

      final currentCash = (data['cash_in_hand'] ?? 0).toDouble();
      final currentDisbursed = (data['disbursed_today'] ?? 0).toDouble();

      // Update values
      final updateData = {
        'cash_in_hand': currentCash - disbursedAmount,
        'disbursed_today': currentDisbursed + disbursedAmount,
        'last_updated': FieldValue.serverTimestamp(),
      };

      await officerRef.update(updateData);
      print('✅ Updated officer dashboard');
      print('  - Cash in hand: ₹${currentCash} → ₹${currentCash - disbursedAmount}');
      print('  - Disbursed today: ₹${currentDisbursed} → ₹${currentDisbursed + disbursedAmount}');

    } catch (e) {
      print('❌ Error updating officer dashboard: $e');
    }
  }

  double _calculateEMI() {
    final principal = _approvedAmount;
    final rate = (widget.loanData['interestRate'] ?? 12.0) / 12 / 100;
    final tenure = widget.loanData['tenure'] ?? 12;

    if (rate == 0 || tenure == 0) return principal / tenure;

    final emi = principal * rate * (pow(1 + rate, tenure)) / (pow(1 + rate, tenure) - 1);
    return emi.isNaN ? 0 : emi;
  }

  num pow(num x, int exponent) {
    num result = 1;
    for (int i = 0; i < exponent; i++) {
      result *= x;
    }
    return result;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessDialog(String txnId, DateTime nextDueDate) {
    final repaymentFrequency = widget.loanData['repaymentFrequency'] ?? 'Monthly';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_rounded, color: Colors.green, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              '₹ ${NumberFormat('#,##0').format(_netPayable)}',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 28,
                color: const Color(0xFF0F172A),
              ),
            ),
            Text(
              'Disbursed Successfully',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Transaction ID: #$txnId',
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Payment Mode:',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _paymentModes[_selectedMode]['title'],
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Frequency:',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        repaymentFrequency,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Next Due Date:',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        DateFormat('dd MMM yyyy').format(nextDueDate),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0D9488),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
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
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Disburse Loan',
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMemberCard(),
            const SizedBox(height: 24),
            _buildTransactionCard(),
            const SizedBox(height: 24),
            _buildPaymentModeSelection(),
            const SizedBox(height: 24),
            _buildDynamicInputs(),
            const SizedBox(height: 24),
            _buildPinInput(),
            const SizedBox(height: 24),
            _buildConfirmButton(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberCard() {
    final memberName = widget.loanData['memberName']?.toString() ?? 'Unknown';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFF0D9488),
            child: Text(
              memberName.isNotEmpty ? memberName[0].toUpperCase() : 'U',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  memberName,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Loan ID: ${widget.loanId.substring(0, 6).toUpperCase()}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Approved',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSummaryRow('Approved Amount', '₹ ${NumberFormat('#,##0').format(_approvedAmount)}', false),
          const SizedBox(height: 12),
          _buildSummaryRow('Processing Fee (2%)', '- ₹ ${NumberFormat('#,##0').format(_processingFee)}', false, isDeduction: true),
          _buildSummaryRow('Insurance', '- ₹ 500', false, isDeduction: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Divider(thickness: 1, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Net Payable',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                '₹ ${NumberFormat('#,##0').format(_netPayable)}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentModeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Disbursement Mode',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _paymentModes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              bool isSelected = _selectedMode == index;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedMode = index;
                    _refNumberController.clear();
                    _chequeDateController.clear();
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 110,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF0F172A) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? Colors.transparent : Colors.grey.shade200,
                    ),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ]
                        : [],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _paymentModes[index]['icon'],
                        color: isSelected ? Colors.white : Colors.grey,
                        size: 28,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _paymentModes[index]['title'],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _paymentModes[index]['subtitle'],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          color: isSelected ? Colors.white70 : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDynamicInputs() {
    if (_selectedMode == 0) {
      // Cash Handover
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.orange),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ensure physical cash of ₹${NumberFormat('#,##0').format(_netPayable)} is handed over to the member directly.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: Colors.orange.shade900,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      // Cheque
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cheque Details',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _refNumberController,
            label: 'Cheque Number',
            icon: Icons.sticky_note_2,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _chequeDateController,
            label: 'Cheque Date (DD/MM/YYYY)',
            icon: Icons.calendar_today,
            isDate: true,
          ),
        ],
      );
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isDate = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: isDate,
      onTap: isDate
          ? () async {
        DateTime? picked = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          controller.text = DateFormat('dd/MM/yyyy').format(picked);
        }
      }
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: Colors.grey),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPinInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Officer PIN',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 8,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: '••••',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _disburseLoan,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF22C55E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
          shadowColor: Colors.green.withOpacity(0.4),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              'Confirm & Disburse',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, bool isBold, {bool isDeduction = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: isDeduction ? Colors.redAccent : const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}