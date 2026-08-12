import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

// Ensure this file exists in your project
import 'payment_receipt_screen.dart';

class PayEmiScreen extends StatefulWidget {
  final String? groupId;

  const PayEmiScreen({super.key, this.groupId});

  @override
  State<PayEmiScreen> createState() => _PayEmiScreenState();
}

class _PayEmiScreenState extends State<PayEmiScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final currencyFormat = NumberFormat.currency(locale: 'HI', symbol: '₹ ');

  int _selectedMethod = 0;
  bool _isProcessing = false;
  Map<String, dynamic>? _loanData;
  String? _memberSlugId;
  String? _groupId;
  List<Map<String, dynamic>> _groupMembers = [];

  // Logic Control Variables
  bool _canPayNow = false;
  String _paymentStatusMessage = '';
  bool _isOverdue = false;
  bool _isAdvance = false;
  bool _isDueToday = false;

  final List<Map<String, dynamic>> _methods = [
    {'name': 'UPI / GPay / PhonePe', 'icon': Icons.qr_code_scanner, 'desc': 'Instant Payment'},
    {'name': 'Credit / Debit Card', 'icon': Icons.credit_card, 'desc': 'Visa, MasterCard'},
  ];

  @override
  void initState() {
    super.initState();
    _groupId = widget.groupId;
    _checkDueDateNotifications();
  }

  // Check for due dates and send email notifications
  Future<void> _checkDueDateNotifications() async {
    try {
      final now = DateTime.now();

      // Get all active loans with upcoming due dates
      final loansSnapshot = await _db.collection('loans')
          .where('status', isEqualTo: 'active')
          .get();

      for (var loanDoc in loansSnapshot.docs) {
        final loanData = loanDoc.data();
        final nextDueDate = (loanData['nextDueDate'] as Timestamp?)?.toDate();

        if (nextDueDate != null) {
          final daysUntilDue = nextDueDate.difference(now).inDays;

          // Send notification if due date is today or overdue
          if (daysUntilDue <= 0) {
            await _sendDueDateEmail(loanData, nextDueDate, daysUntilDue);
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking due dates: $e');
    }
  }

  Future<void> _sendDueDateEmail(Map<String, dynamic> loanData, DateTime dueDate, int daysOverdue) async {
    try {
      final memberId = loanData['memberId'];
      if (memberId == null) return;

      final memberDoc = await _db.collection('members').doc(memberId).get();
      if (!memberDoc.exists) return;

      final memberData = memberDoc.data();
      final email = memberData?['email'];
      if (email == null || email.isEmpty) return;

      final smtpServer = gmail('alijameel2325@gmail.com', 'gicw qynv gnkg znsp');

      final isOverdue = daysOverdue < 0;
      final subject = isOverdue
          ? 'URGENT: Loan Payment Overdue'
          : 'Reminder: Loan Payment Due Today';

      final message = Message()
        ..from = const Address('noreply@kulu.com', 'Kulu Finance')
        ..recipients.add(email)
        ..subject = subject
        ..html = _buildDueDateEmailHTML(
          memberData!,
          loanData,
          dueDate,
          isOverdue,
          daysOverdue.abs(),
        );

      await send(message, smtpServer);
      debugPrint('✓ Due date email sent to $email');

      // Update last notification sent timestamp
      await _db.collection('loans').doc(loanData['loanId']).update({
        'lastNotificationSent': FieldValue.serverTimestamp(),
      });

    } catch (e) {
      debugPrint('Error sending due date email: $e');
    }
  }

  String _buildDueDateEmailHTML(
      Map<String, dynamic> memberData,
      Map<String, dynamic> loanData,
      DateTime dueDate,
      bool isOverdue,
      int daysDifference,
      ) {
    final statusColor = isOverdue ? '#DC2626' : '#F59E0B';
    final statusText = isOverdue
        ? 'OVERDUE BY $daysDifference DAY${daysDifference > 1 ? 'S' : ''}'
        : 'DUE TODAY';

    return '''
      <html>
        <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
          <div style="max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #e0e0e0; border-radius: 10px;">
            <div style="text-align: center; margin-bottom: 30px;">
              <h1 style="color: #0F172A;">Kulu Finance</h1>
              <div style="background-color: $statusColor; color: white; padding: 10px 20px; border-radius: 20px; display: inline-block;">
                <strong>$statusText</strong>
              </div>
            </div>
            
            <h2 style="color: #0F172A;">Dear ${memberData['fullName'] ?? 'Member'},</h2>
            
            <p>This is a ${isOverdue ? 'urgent reminder' : 'reminder'} that your loan payment is ${isOverdue ? 'overdue' : 'due today'}.</p>
            
            <div style="background-color: #F8FAFC; padding: 20px; border-radius: 8px; margin: 20px 0;">
              <h3 style="margin-top: 0;">Loan Details:</h3>
              <table style="width: 100%;">
                <tr>
                  <td><strong>Loan ID:</strong></td>
                  <td>${loanData['loanId']}</td>
                </tr>
                <tr>
                  <td><strong>EMI Amount:</strong></td>
                  <td>₹ ${loanData['monthlyEmi']}</td>
                </tr>
                <tr>
                  <td><strong>Due Date:</strong></td>
                  <td>${DateFormat('dd MMM yyyy').format(dueDate)}</td>
                </tr>
                <tr>
                  <td><strong>Payment Frequency:</strong></td>
                  <td>${loanData['repaymentFrequency'] ?? 'Monthly'}</td>
                </tr>
              </table>
            </div>
            
            ${isOverdue ? '''
              <div style="background-color: #FEE2E2; padding: 15px; border-radius: 8px; margin: 20px 0; border-left: 4px solid #DC2626;">
                <p style="margin: 0; color: #991B1B;">
                  <strong>⚠️ Important:</strong> Your payment is overdue by $daysDifference day${daysDifference > 1 ? 's' : ''}. 
                  Late payments may incur additional charges. Please make the payment as soon as possible to avoid penalties.
                </p>
              </div>
            ''' : ''}
            
            <div style="text-align: center; margin: 30px 0;">
              <p style="font-size: 16px; color: #0F172A;">
                Please log in to your account to make the payment.
              </p>
            </div>
            
            <div style="margin-top: 30px; padding-top: 20px; border-top: 2px solid #E2E8F0; text-align: center;">
              <p style="color: #64748B; font-size: 12px;">
                For any queries, contact support@kulu.com<br>
                This is an automated email. Please do not reply.
              </p>
            </div>
          </div>
        </body>
      </html>
    ''';
  }

  @override
  Widget build(BuildContext context) {
    final String? userEmail = _auth.currentUser?.email;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _groupId != null ? "Group Loan Repayment" : "Loan Repayment",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('members').where('email', isEqualTo: userEmail).limit(1).snapshots(),
        builder: (context, memberSnapshot) {
          if (!memberSnapshot.hasData || memberSnapshot.data!.docs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          _memberSlugId = memberSnapshot.data!.docs.first.id;

          if (_groupId == null) {
            var memberData = memberSnapshot.data!.docs.first.data() as Map<String, dynamic>;
            _groupId = memberData['groupId'];
          }

          return StreamBuilder<QuerySnapshot>(
            stream: _db.collection('loan_requests').where('memberId', isEqualTo: _memberSlugId).limit(1).snapshots(),
            builder: (context, loanSnapshot) {
              if (!loanSnapshot.hasData || loanSnapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    "No active loan found.",
                    style: GoogleFonts.plusJakartaSans(color: Colors.grey),
                  ),
                );
              }

              var loanDoc = loanSnapshot.data!.docs.first;
              _loanData = loanDoc.data() as Map<String, dynamic>;

              _checkPaymentEligibility();

              if (_groupId != null && _groupId!.isNotEmpty) {
                return StreamBuilder<QuerySnapshot>(
                  stream: _db.collection('members')
                      .where('groupId', isEqualTo: _groupId)
                      .snapshots(),
                  builder: (context, groupSnapshot) {
                    if (groupSnapshot.hasData) {
                      _groupMembers = groupSnapshot.data!.docs
                          .map((doc) => doc.data() as Map<String, dynamic>)
                          .toList();
                    }

                    return _buildPaymentUI();
                  },
                );
              }

              return _buildPaymentUI();
            },
          );
        },
      ),
      bottomSheet: _canPayNow ? _buildPayButton() : null,
    );
  }

  void _checkPaymentEligibility() {
    if (_loanData == null) {
      _canPayNow = false;
      return;
    }

    final nextDueDate = (_loanData!['nextDueDate'] as Timestamp?)?.toDate();

    if (nextDueDate == null) {
      _canPayNow = true;
      _paymentStatusMessage = 'Schedule update required';
      return;
    }

    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final dueDateMidnight = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);

    final daysUntilDue = dueDateMidnight.difference(todayMidnight).inDays;

    debugPrint('=== PAYMENT CHECK ===');
    debugPrint('Days until due: $daysUntilDue');

    _canPayNow = true;

    if (daysUntilDue < 0) {
      final daysOverdue = daysUntilDue.abs();
      _paymentStatusMessage = 'Payment overdue by $daysOverdue day${daysOverdue > 1 ? 's' : ''}';
      _isOverdue = true;
      _isAdvance = false;
      _isDueToday = false;
    } else if (daysUntilDue == 0) {
      _paymentStatusMessage = 'Payment Due Today';
      _isOverdue = false;
      _isAdvance = false;
      _isDueToday = true;
    } else {
      _paymentStatusMessage = 'Advance Payment (Due in $daysUntilDue days)';
      _isOverdue = false;
      _isAdvance = true;
      _isDueToday = false;
    }
  }

  Widget _buildPaymentUI() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('transactions')
          .where('memberId', isEqualTo: _memberSlugId)
          .where('title', isEqualTo: 'EMI Payment')
          .where('status', isEqualTo: 'Success')
          .snapshots(),
      builder: (context, txSnapshot) {
        int totalInstallments = _loanData!['totalInstallments'] ?? 12;
        double totalRepaymentAmount = (_loanData!['totalRepayment'] ?? 0).toDouble();
        double emiAmount = (_loanData!['installmentAmount'] ?? 0).toDouble();

        double paidAmount = 0;
        int paidInstallments = 0;
        if (txSnapshot.hasData) {
          paidInstallments = txSnapshot.data!.docs.length;
          for (var doc in txSnapshot.data!.docs) {
            paidAmount += (doc['amount'] ?? 0).toDouble();
          }
        }

        int remainingInstallments = (totalInstallments - paidInstallments).clamp(0, totalInstallments);
        double remainingBalance = (totalRepaymentAmount - paidAmount).clamp(0.0, totalRepaymentAmount);
        double progress = (paidInstallments / totalInstallments).clamp(0.0, 1.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_groupId != null && _groupId!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF3B82F6), width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.group, color: Color(0xFF3B82F6)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Group Payment",
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E40AF),
                              ),
                            ),
                            Text(
                              "${_groupMembers.length} members in this group",
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF4B5563),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // STATUS BANNERS
              if (_isOverdue) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDC2626), width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Payment Overdue!",
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF991B1B),
                              ),
                            ),
                            Text(
                              _paymentStatusMessage,
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF991B1B),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ]
              else if (_isAdvance) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF15803D), width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, color: Color(0xFF15803D)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Advance Payment",
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF14532D),
                              ),
                            ),
                            Text(
                              _paymentStatusMessage,
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF14532D),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ]
              else ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF3B82F6), width: 1),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Color(0xFF1D4ED8)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Payment Due Today",
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF1E3A8A),
                                ),
                              ),
                              Text(
                                "Please make payment to avoid penalties",
                                style: GoogleFonts.plusJakartaSans(
                                  color: const Color(0xFF1E3A8A),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

              _buildProgressCard(
                paidInstallments,
                totalInstallments,
                remainingInstallments,
                paidAmount,
                remainingBalance,
                progress,
              ),

              const SizedBox(height: 24),
              Text(
                "Current Installment",
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              _buildPaymentDetailsCard(
                _loanData!['id'] ?? "N/A",
                emiAmount,
                remainingInstallments,
                remainingBalance,
              ),

              if (_canPayNow) ...[
                const SizedBox(height: 24),
                Text(
                  "Select Payment Method",
                  style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildMethodsList(),
              ],

              const SizedBox(height: 100),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressCard(int paidCount, int totalCount, int remCount, double paidAmt, double remAmt, double progress) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Loan Tenure Progress", style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 13)),
              Text("${(progress * 100).toInt()}% Paid", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white12,
            color: Colors.greenAccent,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _progressStat("Paid EMIs", "$paidCount / $totalCount"),
              _progressStat("Remaining Amt", currencyFormat.format(remAmt)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _progressStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildPaymentDetailsCard(String loanId, double emi, int remCount, double remAmt) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10)],
      ),
      child: Column(
        children: [
          _buildRow("Loan Account", loanId),
          _buildRow("Remaining EMIs", "$remCount Installments"),
          _buildRow("Outstanding Balance", currencyFormat.format(remAmt)),
          _buildRow("Payment Frequency", _loanData!['repaymentFrequency'] ?? 'Monthly'),
          if (_loanData!['nextDueDate'] != null)
            _buildRow(
                "Next Due Date",
                DateFormat('dd MMM yyyy').format((_loanData!['nextDueDate'] as Timestamp).toDate())
            ),
          const Divider(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Payable Now", style: TextStyle(fontWeight: FontWeight.bold)),
              Text(currencyFormat.format(emi), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMethodsList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _methods.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, index) {
        bool isSelected = _selectedMethod == index;
        return GestureDetector(
          onTap: () => setState(() => _selectedMethod = index),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isSelected ? const Color(0xFF0F172A) : Colors.transparent, width: 2),
            ),
            child: Row(
              children: [
                Icon(_methods[index]['icon'], color: const Color(0xFF0F172A)),
                const SizedBox(width: 16),
                Expanded(child: Text(_methods[index]['name'], style: const TextStyle(fontWeight: FontWeight.bold))),
                Icon(isSelected ? Icons.check_circle : Icons.circle_outlined, color: const Color(0xFF0F172A))
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPayButton() {
    double amount = (_loanData?['installmentAmount'] ?? 0).toDouble();
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: (_isProcessing || amount == 0) ? null : _processGroupPayment,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _isProcessing
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
            "Confirm Payment ${currencyFormat.format(amount)}",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  void _processGroupPayment() async {
    setState(() => _isProcessing = true);
    try {
      await Future.delayed(const Duration(seconds: 2));

      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      String paymentId = "PAY-$timestamp";
      String transactionId = "txn_$timestamp";

      await _db.collection('transactions').doc(transactionId).set({
        'memberId': _memberSlugId,
        'amount': _loanData!['installmentAmount'],
        'title': 'EMI Payment',
        'type': 'debit',
        'date': DateFormat('dd MMM yyyy').format(DateTime.now()),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'Success',
        'method': _methods[_selectedMethod]['name'],
        'loanId': _loanData!['id'],
        'paymentId': paymentId,
        'transactionId': transactionId,
        'groupId': _groupId,
        'isGroupPayment': _groupId != null && _groupId!.isNotEmpty,
      });

      await _updateNextDueDate();

      if (_groupId != null && _groupId!.isNotEmpty) {
        await _checkAndProcessGroupReceipt(timestamp);
      } else {
        if (!mounted) return;
        setState(() => _isProcessing = false);
        _showSuccessDialog(transactionId, isGroupComplete: false);
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  Future<void> _updateNextDueDate() async {
    try {
      final repaymentFrequency = _loanData!['repaymentFrequency'] ?? 'Monthly';
      final currentDueDate = (_loanData!['nextDueDate'] as Timestamp?)?.toDate() ?? DateTime.now();

      DateTime nextDueDate;
      if (repaymentFrequency == 'Weekly') {
        nextDueDate = currentDueDate.add(const Duration(days: 7));
      } else {
        nextDueDate = DateTime(
          currentDueDate.year,
          currentDueDate.month + 1,
          currentDueDate.day,
        );
      }

      await _db.collection('loan_requests').doc(_loanData!['id']).update({
        'nextDueDate': Timestamp.fromDate(nextDueDate),
        'lastPaymentDate': FieldValue.serverTimestamp(),
      });

      await _db.collection('loans').doc(_loanData!['id']).update({
        'nextDueDate': Timestamp.fromDate(nextDueDate),
        'lastPaymentDate': FieldValue.serverTimestamp(),
      });

      debugPrint('✓ Next due date updated to: ${DateFormat('dd MMM yyyy').format(nextDueDate)}');
    } catch (e) {
      debugPrint('Error updating next due date: $e');
    }
  }

  Future<void> _checkAndProcessGroupReceipt(String timestamp) async {
    try {
      String currentMonth = DateFormat('MMM yyyy').format(DateTime.now());

      var membersSnapshot = await _db.collection('members')
          .where('groupId', isEqualTo: _groupId)
          .get();

      if (membersSnapshot.docs.isEmpty) {
        setState(() => _isProcessing = false);
        _showSuccessDialog(null, isGroupComplete: false);
        return;
      }

      List<String> memberIds = membersSnapshot.docs.map((doc) => doc.id).toList();

      bool allPaid = true;
      Map<String, Map<String, dynamic>> memberPayments = {};

      for (String memberId in memberIds) {
        try {
          var paymentSnapshot = await _db.collection('transactions')
              .where('memberId', isEqualTo: memberId)
              .where('groupId', isEqualTo: _groupId)
              .where('title', isEqualTo: 'EMI Payment')
              .where('status', isEqualTo: 'Success')
              .where('date', isGreaterThanOrEqualTo: '01 $currentMonth')
              .limit(1)
              .get();

          if (paymentSnapshot.docs.isEmpty) {
            allPaid = false;
          } else {
            var memberDoc = await _db.collection('members').doc(memberId).get();
            if (memberDoc.exists) {
              memberPayments[memberId] = {
                'paymentData': paymentSnapshot.docs.first.data(),
                'memberData': memberDoc.data(),
              };
            }
          }
        } catch (e) {
          debugPrint("Error checking payment for member $memberId: $e");
          allPaid = false;
        }
      }

      if (allPaid && memberPayments.length == memberIds.length) {
        String groupReceiptId = "group_receipt_${_groupId}_$timestamp";

        await _db.collection('group_receipts').doc(groupReceiptId).set({
          'groupId': _groupId,
          'receiptId': groupReceiptId,
          'month': currentMonth,
          'totalAmount': memberIds.length * _loanData!['installmentAmount'],
          'memberPayments': memberPayments,
          'generatedAt': FieldValue.serverTimestamp(),
          'status': 'generated',
        });

        await _generateAndSendGroupReceipts(memberPayments, groupReceiptId);

        if (!mounted) return;
        setState(() => _isProcessing = false);
        _showGroupCompleteDialog(groupReceiptId);
      } else {
        if (!mounted) return;
        setState(() => _isProcessing = false);
        _showSuccessDialog(null, isGroupComplete: false);
      }
    } catch (e) {
      debugPrint("Error checking group payments: $e");
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Unable to check group status. Please try again."),
          backgroundColor: Colors.orange,
        ),
      );
      _showSuccessDialog(null, isGroupComplete: false);
    }
  }

  Future<void> _generateAndSendGroupReceipts(
      Map<String, Map<String, dynamic>> memberPayments,
      String receiptId,
      ) async {
    try {
      final smtpServer = gmail('alijameel2325@gmail.com', 'gicw qynv gnkg znsp');

      int successCount = 0;
      int failCount = 0;

      for (var entry in memberPayments.entries) {
        var memberData = entry.value['memberData'];
        var paymentData = entry.value['paymentData'];

        if (memberData?['email'] != null) {
          try {
            debugPrint('Generating PDF for ${memberData['email']}...');
            final pdfFile = await _generateComprehensiveGroupReceiptPDF(
              memberData,
              paymentData,
              memberPayments,
              receiptId,
            );

            debugPrint('PDF generated, sending email to ${memberData['email']}...');

            final message = Message()
              ..from = const Address('noreply@kulu.com', 'Kulu Finance')
              ..recipients.add(memberData!['email'])
              ..subject = 'Group Payment Receipt - ${DateFormat('MMM yyyy').format(DateTime.now())}'
              ..html = _buildEmailHTML(memberData, paymentData, memberPayments, receiptId)
              ..attachments = [
                FileAttachment(pdfFile)
                  ..location = Location.inline
                  ..cid = '<receipt.pdf>'
              ];

            await send(message, smtpServer);
            debugPrint('✓ Email sent successfully to ${memberData['email']}');
            successCount++;

            try {
              await pdfFile.delete();
              debugPrint('PDF file cleaned up');
            } catch (e) {
              debugPrint('Warning: Could not delete PDF file: $e');
            }
          } catch (e) {
            debugPrint('✗ Failed to process email for ${memberData['email']}: $e');
            failCount++;
          }
        }
      }

      debugPrint('Email sending complete: $successCount success, $failCount failed');

      await _db.collection('group_receipts').doc(receiptId).update({
        'emailsSent': successCount > 0,
        'emailsSentAt': FieldValue.serverTimestamp(),
        'emailsSentCount': successCount,
        'emailsFailedCount': failCount,
      });
    } catch (e) {
      debugPrint('Critical SMTP Error: $e');
      try {
        await _db.collection('group_receipts').doc(receiptId).update({
          'emailsSent': false,
          'emailError': e.toString(),
        });
      } catch (updateError) {
        debugPrint('Could not update receipt status: $updateError');
      }
    }
  }

  Future<File> _generateComprehensiveGroupReceiptPDF(
      Map<String, dynamic> memberData,
      Map<String, dynamic> paymentData,
      Map<String, Map<String, dynamic>> allMemberPayments,
      String receiptId,
      ) async {
    try {
      final pdf = pw.Document();

      final darkBlue = PdfColor.fromHex('#0F172A');
      final lightGreen = PdfColor.fromHex('#DCFCE7');
      final green = PdfColor.fromHex('#15803D');
      final lightBlue = PdfColor.fromHex('#F0F9FF');
      final lightGray = PdfColor.fromHex('#F8FAFC');
      final borderGray = PdfColor.fromHex('#E2E8F0');

      pdf.addPage(
        pw.MultiPage(
          // ==========================================
          // 💧 WATERMARK IMPLEMENTATION
          // ==========================================
          pageTheme: pw.PageTheme(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(40),
            buildBackground: (context) => pw.FullPage(
              ignoreMargins: true,
              child: pw.Container(
                alignment: pw.Alignment.center,
                child: pw.Transform.rotate(
                  angle: -0.5, // Slight diagonal rotation
                  child: pw.Opacity(
                    opacity: 0.1, // Very light opacity
                    child: pw.Text(
                      'PAID',
                      style: pw.TextStyle(
                        fontSize: 150,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // ==========================================
          build: (pw.Context context) {
            return [
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: darkBlue,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'KULU FINANCE',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 26,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Group Payment Receipt',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: pw.BoxDecoration(
                        color: lightGreen,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(20)),
                      ),
                      child: pw.Text(
                        'PAID',
                        style: pw.TextStyle(
                          color: green,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 30),

              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: lightGreen,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Center(
                  child: pw.Text(
                    'GROUP PAYMENT CONFIRMED',
                    style: pw.TextStyle(
                      color: green,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),

              pw.SizedBox(height: 30),

              pw.Text(
                'Receipt Details',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: lightGray,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildPDFDetailRow('Receipt ID:', receiptId),
                    pw.SizedBox(height: 8),
                    _buildPDFDetailRow('Month:', DateFormat('MMMM yyyy').format(DateTime.now())),
                    pw.SizedBox(height: 8),
                    _buildPDFDetailRow('Group Status:', 'All members have completed payment'),
                  ],
                ),
              ),

              pw.SizedBox(height: 30),

              pw.Text(
                'Your Payment Details',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                width: double.infinity,
                child: pw.Table(
                  border: pw.TableBorder.all(color: borderGray),
                  children: [
                    _buildPDFTableRow('Name:', memberData['fullName']?.toString() ?? 'N/A'),
                    _buildPDFTableRow('Amount Paid:', '₹ ${paymentData['amount']}'),
                    _buildPDFTableRow('Payment Date:', paymentData['date']),
                    _buildPDFTableRow('Payment Method:', paymentData['method']),
                  ],
                ),
              ),

              pw.SizedBox(height: 30),

              pw.Text(
                'All Group Members Payment Details',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Table(
                border: pw.TableBorder.all(color: borderGray),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F1F5F9')),
                    children: [
                      _buildTableHeaderCell('Name'),
                      _buildTableHeaderCell('Email'),
                      _buildTableHeaderCell('Amount'),
                      _buildTableHeaderCell('Date'),
                    ],
                  ),
                  ...allMemberPayments.entries.map((e) {
                    var mData = e.value['memberData'];
                    var pData = e.value['paymentData'];
                    return pw.TableRow(
                      children: [
                        _buildTableDataCell(mData['fullName'] ?? 'N/A'),
                        _buildTableDataCell(mData['email'] ?? 'N/A'),
                        _buildTableDataCell('₹ ${pData['amount']}'),
                        _buildTableDataCell(pData['date']),
                      ],
                    );
                  }).toList(),
                ],
              ),

              pw.SizedBox(height: 30),

              pw.Text(
                'Group Summary',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: lightBlue,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildPDFDetailRow('Total Members:', '${allMemberPayments.length}'),
                    pw.SizedBox(height: 8),
                    _buildPDFDetailRow('Total Collection:', '₹ ${allMemberPayments.length * paymentData['amount']}'),
                    pw.SizedBox(height: 8),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Status:', style: const pw.TextStyle(fontSize: 12)),
                        pw.Text(
                          'COMPLETED',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                            color: green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 40),

              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 20),
                decoration: pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: borderGray)),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'This is a computer-generated receipt. No signature required.',
                      style: const pw.TextStyle(color: PdfColors.grey, fontSize: 10),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'For queries, contact: support@kulu.com',
                      style: const pw.TextStyle(color: PdfColors.grey, fontSize: 10),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      'Thank you for your timely payment!',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),
            ];
          },
          footer: (pw.Context context) {
            return pw.Container(
              alignment: pw.Alignment.centerRight,
              margin: const pw.EdgeInsets.only(top: 10),
              child: pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(color: PdfColors.grey, fontSize: 10),
              ),
            );
          },
        ),
      );

      final output = await getTemporaryDirectory();
      final file = File('${output.path}/receipt_${memberData['email']}_${DateTime.now().millisecondsSinceEpoch}.pdf');
      final bytes = await pdf.save();
      await file.writeAsBytes(bytes);

      debugPrint('PDF generated successfully: ${file.path}');
      return file;
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      rethrow;
    }
  }

  pw.Widget _buildPDFDetailRow(String label, String value) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 12)),
        pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
      ],
    );
  }

  pw.TableRow _buildPDFTableRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(10),
          child: pw.Text(label, style: const pw.TextStyle(fontSize: 11)),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(10),
          child: pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
        ),
      ],
    );
  }

  pw.Widget _buildTableHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(10),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _buildTableDataCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(10),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 10)),
    );
  }

  String _buildEmailHTML(
      Map<String, dynamic> memberData,
      Map<String, dynamic> paymentData,
      Map<String, Map<String, dynamic>> allMemberPayments,
      String receiptId,
      ) {
    String otherMembersRows = '';
    for (var entry in allMemberPayments.entries) {
      var mData = entry.value['memberData'];
      var pData = entry.value['paymentData'];
      otherMembersRows += '''
        <tr>
          <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">${mData['fullName']}</td>
          <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">${mData['email']}</td>
          <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">₹ ${pData['amount']}</td>
          <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">${pData['date']}</td>
        </tr>
      ''';
    }

    return '''
      <html>
        <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
          <div style="max-width: 700px; margin: 0 auto; padding: 20px; border: 1px solid #e0e0e0; border-radius: 10px;">
            <div style="text-align: center; margin-bottom: 30px;">
              <h1 style="color: #0F172A;">Kulu Finance</h1>
              <div style="background-color: #DCFCE7; color: #15803D; padding: 10px 20px; border-radius: 20px; display: inline-block;">
                <strong>GROUP PAYMENT CONFIRMED</strong>
              </div>
            </div>
            
            <h2 style="color: #0F172A; border-bottom: 2px solid #E2E8F0; padding-bottom: 10px;">
              Payment Receipt
            </h2>
            
            <div style="background-color: #F8FAFC; padding: 20px; border-radius: 8px; margin: 20px 0;">
              <p><strong>Receipt ID:</strong> $receiptId</p>
              <p><strong>Month:</strong> ${DateFormat('MMMM yyyy').format(DateTime.now())}</p>
              <p><strong>Group Status:</strong> All members have completed payment</p>
            </div>
            
            <h3 style="color: #0F172A; margin-top: 30px;">Your Payment Details:</h3>
            <table style="width: 100%; border-collapse: collapse; margin: 15px 0;">
              <tr>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;"><strong>Name:</strong></td>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">${memberData['fullName']}</td>
              </tr>
              <tr>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;"><strong>Amount Paid:</strong></td>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">₹ ${paymentData['amount']}</td>
              </tr>
              <tr>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;"><strong>Payment Date:</strong></td>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">${paymentData['date']}</td>
              </tr>
              <tr>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;"><strong>Payment Method:</strong></td>
                <td style="padding: 10px; border-bottom: 1px solid #E2E8F0;">${paymentData['method']}</td>
              </tr>
            </table>
            
            <h3 style="color: #0F172A; margin-top: 30px;">All Group Members Payment Details:</h3>
            <table style="width: 100%; border-collapse: collapse; margin: 15px 0; border: 1px solid #E2E8F0;">
              <thead>
                <tr style="background-color: #F1F5F9;">
                  <th style="padding: 10px; text-align: left; border-bottom: 2px solid #E2E8F0;">Name</th>
                  <th style="padding: 10px; text-align: left; border-bottom: 2px solid #E2E8F0;">Email</th>
                  <th style="padding: 10px; text-align: left; border-bottom: 2px solid #E2E8F0;">Amount</th>
                  <th style="padding: 10px; text-align: left; border-bottom: 2px solid #E2E8F0;">Date</th>
                </tr>
              </thead>
              <tbody>
                $otherMembersRows
              </tbody>
            </table>
            
            <h3 style="color: #0F172A; margin-top: 30px;">Group Summary:</h3>
            <div style="background-color: #F0F9FF; padding: 15px; border-radius: 8px; margin: 15px 0;">
              <p><strong>Total Members:</strong> ${allMemberPayments.length}</p>
              <p><strong>Total Collection:</strong> ₹ ${allMemberPayments.length * paymentData['amount']}</p>
              <p><strong>Status:</strong> <span style="color: #15803D; font-weight: bold;">COMPLETED</span></p>
            </div>
            
            <div style="margin-top: 30px; padding: 15px; background-color: #FEF3C7; border-radius: 8px;">
              <p style="margin: 0; color: #92400E;">
                <strong>📎 PDF Receipt Attached</strong><br>
                A detailed PDF receipt with all information has been attached to this email for your records.
              </p>
            </div>
            
            <div style="margin-top: 30px; padding-top: 20px; border-top: 2px solid #E2E8F0; text-align: center;">
              <p style="color: #64748B; font-size: 12px;">
                This is an automated receipt. Please save this for your records.<br>
                For any queries, contact support@kulu.com
              </p>
              <p style="color: #0F172A; font-weight: bold; margin-top: 20px;">
                Thank you for your timely payment!
              </p>
            </div>
          </div>
        </body>
      </html>
    ''';
  }

  void _showSuccessDialog(String? transactionId, {required bool isGroupComplete}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 60),
            const SizedBox(height: 20),
            Text(
              isGroupComplete ? "Group Payment Complete!" : "Payment Successful!",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 10),
            if (_groupId != null && _groupId!.isNotEmpty && !isGroupComplete)
              Text(
                "Waiting for other group members to complete payment",
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (transactionId != null && !isGroupComplete) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupReceiptScreen(
                          transactionId: transactionId,
                          receiptId: '',
                        ),
                      ),
                    );
                  } else {
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
                child: Text(
                  isGroupComplete ? "Done" : "View Receipt",
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  void _showGroupCompleteDialog(String receiptId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.group, color: Color(0xFF15803D), size: 40),
            ),
            const SizedBox(height: 20),
            const Text(
              "Group Payment Complete!",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 10),
            Text(
              "All ${_groupMembers.length} members have completed payment",
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "PDF receipt has been sent to all members' email",
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.green,
                fontSize: 12,
                fontWeight: FontWeight.bold,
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
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
                child: const Text(
                  "Done",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}