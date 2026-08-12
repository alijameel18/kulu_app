import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class CollectEmiScreen extends StatefulWidget {
  final Map<String, dynamic> loanData;
  final Map<String, dynamic> memberData;

  const CollectEmiScreen({
    super.key,
    required this.loanData,
    required this.memberData,
  });

  @override
  State<CollectEmiScreen> createState() => _CollectEmiScreenState();
}

class _CollectEmiScreenState extends State<CollectEmiScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _selectedMode = 'Cash';
  bool _isLoading = false;

  // Formatters
  final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹ ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    // Robustly find EMI amount
    double emi = double.tryParse(widget.loanData['emiAmount']?.toString() ?? '0') ?? 0;
    if (emi == 0) emi = double.tryParse(widget.loanData['monthlyEmi']?.toString() ?? '0') ?? 0;
    if (emi == 0) emi = double.tryParse(widget.loanData['installment']?.toString() ?? '0') ?? 0;

    // Pre-fill if valid
    if (emi > 0) {
      _amountController.text = emi.toStringAsFixed(0);
    }
  }

  // ✅ LOGIC: Smart Due Date Calculation
  DateTime _getCalculatedDueDate() {
    var data = widget.loanData;

    // 1. Try explicit 'nextDueDate' (Timestamp)
    if (data['nextDueDate'] != null && data['nextDueDate'] is Timestamp) {
      return (data['nextDueDate'] as Timestamp).toDate();
    }

    // 2. Try explicit 'dueDate' (String or Timestamp)
    if (data['dueDate'] != null) {
      if (data['dueDate'] is Timestamp) return (data['dueDate'] as Timestamp).toDate();
      if (data['dueDate'] is String) {
        DateTime? parsed = DateTime.tryParse(data['dueDate']);
        if (parsed != null) return parsed;
      }
    }

    // 3. Fallback: Derive from 'startDate' or 'disbursedAt'
    // If loan started on Jan 15, the due date is the 15th of the current month.
    dynamic startDateRaw = data['startDate'] ?? data['disbursedAt'] ?? data['createdAt'];
    if (startDateRaw != null && startDateRaw is Timestamp) {
      DateTime start = startDateRaw.toDate();
      DateTime now = DateTime.now();

      // Create a date for THIS month using the Start Date's DAY
      // Handle edge case: If start day is 31st and this month only has 30 days
      int day = start.day;
      int lastDayThisMonth = DateTime(now.year, now.month + 1, 0).day;
      if (day > lastDayThisMonth) day = lastDayThisMonth;

      return DateTime(now.year, now.month, day);
    }

    // 4. Final Fallback (Only if absolutely no data exists)
    return DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    // --- 1. DATA EXTRACTION ---
    String memberName = widget.memberData['name'] ?? widget.memberData['fullName'] ?? "Member";
    String loanId = widget.loanData['loanId'] ?? "Unknown ID";

    // Balance Calculation
    double totalLoan = double.tryParse(widget.loanData['loanAmount']?.toString() ?? '0') ?? 0;
    double paidSoFar = double.tryParse(widget.loanData['amountPaid']?.toString() ?? '0') ?? 0;
    double remaining = totalLoan - paidSoFar;

    // Frequency (Monthly/Weekly)
    String frequency = widget.loanData['repaymentFrequency']?.toString() ??
        widget.loanData['frequency']?.toString() ??
        "Monthly";
    if (frequency.isNotEmpty) {
      frequency = frequency[0].toUpperCase() + frequency.substring(1).toLowerCase();
    }

    // ✅ Get Correct Due Date
    DateTime dueDate = _getCalculatedDueDate();
    String formattedDate = DateFormat('dd MMM, yyyy').format(dueDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text("Collect Payment", style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // --- 2. MEMBER INFO CARD ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFF0F172A),
                        radius: 24,
                        child: Text(
                          memberName.isNotEmpty ? memberName[0].toUpperCase() : 'M',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(memberName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF0F172A))),
                            Text("Loan #$loanId", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Details Row
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDetailColumn("Frequency", frequency),
                        Container(width: 1, height: 30, color: Colors.grey.shade300),
                        _buildDetailColumn("Due Date", formattedDate), // ✅ Corrected Date
                        Container(width: 1, height: 30, color: Colors.grey.shade300),
                        _buildDetailColumn("Outstanding", currencyFormat.format(remaining), isRed: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // --- 3. AMOUNT INPUT ---
            Text(
                "COLLECTING $frequency EMI".toUpperCase(),
                style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              // Input text style (Dark Blue)
              style: GoogleFonts.plusJakartaSans(fontSize: 40, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
              decoration: const InputDecoration(
                hintText: "₹ 0",
                border: InputBorder.none,
                // Prefix symbol
                prefixText: "₹ ",
                prefixStyle: TextStyle(fontSize: 40, color: Colors.grey),
              ),
            ),

            const SizedBox(height: 30),

            // --- 4. PAYMENT MODE ---
            Row(
              children: [
                _buildModeButton("Cash", Icons.money),
                const SizedBox(width: 12),
                _buildModeButton("UPI / QR", Icons.qr_code),
              ],
            ),

            const SizedBox(height: 20),

            // --- 5. NOTES ---
            TextField(
              controller: _notesController,
              decoration: InputDecoration(
                hintText: "Add note (e.g. 500x2 notes)",
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),

            const SizedBox(height: 40),

            // --- 6. CONFIRM BUTTON ---
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 5,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text("Confirm Collection", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper for Member Details
  Widget _buildDetailColumn(String label, String value, {bool isRed = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isRed ? Colors.red : const Color(0xFF0F172A)
        )),
      ],
    );
  }

  Widget _buildModeButton(String mode, IconData icon) {
    bool isSelected = _selectedMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedMode = mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? const Color(0xFF0F172A) : Colors.transparent),
            boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 5)],
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? Colors.white : Colors.grey),
              const SizedBox(height: 4),
              Text(mode, style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _processPayment() async {
    double amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enter a valid amount")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      String loanId = widget.loanData['loanId'] ?? widget.loanData['loan_id'];
      User? officer = _auth.currentUser;
      String receiptNo = "REC-${DateTime.now().millisecondsSinceEpoch}";

      await _db.runTransaction((transaction) async {
        DocumentReference loanRef = _db.collection('loan_requests').doc(loanId);
        DocumentSnapshot loanSnapshot = await transaction.get(loanRef);

        if (!loanSnapshot.exists) throw Exception("Loan document not found!");

        double currentPaid = double.tryParse(loanSnapshot.get('amountPaid')?.toString() ?? '0') ?? 0;
        double totalAmount = double.tryParse(loanSnapshot.get('loanAmount')?.toString() ?? '0') ?? 0;

        double newPaidTotal = currentPaid + amount;
        String newStatus = (newPaidTotal >= totalAmount) ? "Closed" : "Active";

        // Calculate Next Due Date based on frequency (adds 1 month)
        DateTime currentDue = _getCalculatedDueDate();
        DateTime nextDue = DateTime(currentDue.year, currentDue.month + 1, currentDue.day);

        transaction.update(loanRef, {
          'amountPaid': newPaidTotal,
          'status': newStatus,
          'lastPaymentDate': FieldValue.serverTimestamp(),
          'lastPaymentAmount': amount,
          'nextDueDate': Timestamp.fromDate(nextDue), // Updates due date for next cycle
        });

        DocumentReference transRef = _db.collection('transactions').doc();
        transaction.set(transRef, {
          'amount': amount,
          'loanId': loanId,
          'memberId': widget.memberData['memberId'],
          'memberName': widget.memberData['name'],
          'type': 'EMI',
          'mode': _selectedMode,
          'timestamp': FieldValue.serverTimestamp(),
          'collectedBy': officer?.uid,
          'receiptNo': receiptNo,
          'notes': _notesController.text,
        });
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Payment Collected Successfully!"), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}