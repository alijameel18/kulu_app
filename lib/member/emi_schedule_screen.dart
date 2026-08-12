import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class EmiScheduleScreen extends StatefulWidget {
  const EmiScheduleScreen({super.key});

  @override
  State<EmiScheduleScreen> createState() => _EmiScheduleScreenState();
}

class _EmiScheduleScreenState extends State<EmiScheduleScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final currencyFormat = NumberFormat.currency(locale: 'HI', symbol: '₹ ');

  @override
  Widget build(BuildContext context) {
    final String? userEmail = _auth.currentUser?.email;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text("Repayment Schedule",
            style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 1. Find Member Document
        stream: _db.collection('members').where('email', isEqualTo: userEmail).limit(1).snapshots(),
        builder: (context, memberSnapshot) {
          if (!memberSnapshot.hasData || memberSnapshot.data!.docs.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
          }

          String memberSlugId = memberSnapshot.data!.docs.first.id;

          return StreamBuilder<QuerySnapshot>(
            // 2. Get Loan Request
            stream: _db.collection('loan_requests').where('memberId', isEqualTo: memberSlugId).limit(1).snapshots(),
            builder: (context, loanSnapshot) {
              if (!loanSnapshot.hasData || loanSnapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No loan schedule available."));
              }

              var loanData = loanSnapshot.data!.docs.first.data() as Map<String, dynamic>;
              int totalInstallments = loanData['totalInstallments'] ?? 0;
              double installmentAmount = (loanData['installmentAmount'] ?? 0).toDouble();
              double totalRepayment = (loanData['totalRepayment'] ?? 0).toDouble();
              Timestamp appliedDate = loanData['appliedDate'] ?? Timestamp.now();

              return StreamBuilder<QuerySnapshot>(
                // 3. Get Successful Transactions (Removed orderBy to prevent index errors)
                stream: _db.collection('transactions')
                    .where('memberId', isEqualTo: memberSlugId)
                    .snapshots(),
                builder: (context, txSnapshot) {
                  // Only count 'Success' status payments
                  List<DocumentSnapshot> paidDocs = txSnapshot.hasData
                      ? txSnapshot.data!.docs.where((d) => d['status'] == 'Success').toList()
                      : [];

                  int paidCount = paidDocs.length;

                  // Calculate total money paid by summing actual transaction amounts
                  double paidMoney = 0;
                  for (var doc in paidDocs) {
                    paidMoney += (doc['amount'] ?? 0).toDouble();
                  }

                  double progress = totalInstallments > 0 ? (paidCount / totalInstallments).clamp(0.0, 1.0) : 0.0;

                  return Column(
                    children: [
                      // --- DYNAMIC HEADER ---
                      _buildHeader(totalRepayment, paidMoney, progress),

                      // --- DYNAMIC TIMELINE LIST ---
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(24),
                          itemCount: totalInstallments,
                          itemBuilder: (context, index) {
                            // Calculate date (every 30 days from applied date)
                            DateTime dueDate = appliedDate.toDate().add(Duration(days: (index + 1) * 30));

                            bool isPaid = index < paidCount;
                            bool isOverdue = !isPaid && DateTime.now().isAfter(dueDate);

                            String status = isPaid ? 'Paid' : (isOverdue ? 'Overdue' : 'Upcoming');
                            String? txnId = isPaid ? paidDocs[index].id.substring(0, 8).toUpperCase() : null;

                            return _buildTimelineItem(
                              index + 1,
                              DateFormat('MMM dd, yyyy').format(dueDate),
                              currencyFormat.format(installmentAmount),
                              status,
                              txnId,
                              index == totalInstallments - 1,
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // --- UI COMPONENTS (UNCHANGED DESIGN) ---

  Widget _buildHeader(double total, double paid, double progress) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 110, 24, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Total Loan Amount", style: GoogleFonts.plusJakartaSans(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 4),
              Text(currencyFormat.format(total), style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 14, color: Colors.greenAccent),
                    const SizedBox(width: 6),
                    Text("${currencyFormat.format(paid)} Paid",
                        style: GoogleFonts.plusJakartaSans(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            ],
          ),
          SizedBox(
            height: 80, width: 80,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation(Colors.greenAccent),
                  strokeWidth: 8,
                ),
                Center(
                  child: Text("${(progress * 100).toInt()}%",
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTimelineItem(int no, String date, String amount, String status, String? txn, bool isLast) {
    Color statusColor;
    Color iconBg;
    IconData icon;

    if (status == 'Paid') {
      statusColor = Colors.green;
      iconBg = const Color(0xFFDCFCE7);
      icon = Icons.check;
    } else if (status == 'Overdue') {
      statusColor = Colors.red;
      iconBg = const Color(0xFFFEE2E2);
      icon = Icons.priority_high;
    } else {
      statusColor = Colors.grey;
      iconBg = const Color(0xFFF1F5F9);
      icon = Icons.circle_outlined;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: statusColor),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: Colors.grey.shade200)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
                  border: status == 'Overdue' ? Border.all(color: Colors.red.shade100) : null),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("EMI #$no",
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0F172A))),
                      const SizedBox(height: 4),
                      Text(date, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                      if (txn != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Text("Ref: $txn", style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey[400])),
                        )
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(amount,
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                        child: Text(status,
                            style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
                      )
                    ],
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}