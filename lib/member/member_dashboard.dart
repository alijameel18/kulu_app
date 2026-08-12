import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

// Your local imports
import 'package:kulu_app/member/pay_emi_screen.dart';
import 'package:kulu_app/member/payment_history_screen.dart';
import 'package:kulu_app/member/support_screen.dart';
import 'package:kulu_app/member/top_up_loan_screen.dart';
import '../View/login_page.dart';
import 'loan_closed_screen.dart';
import 'emi_schedule_screen.dart';

class MemberDashboard extends StatefulWidget {
  const MemberDashboard({super.key});

  @override
  State<MemberDashboard> createState() => _MemberDashboardState();
}

class _MemberDashboardState extends State<MemberDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final currencyFormat = NumberFormat.currency(locale: 'HI', symbol: '₹ ');

  @override
  Widget build(BuildContext context) {
    final String? userEmail = _auth.currentUser?.email;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _auth.signOut();
        if (context.mounted) {
          Navigator.pushAndRemoveUntil(
              context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: _buildDynamicAppBar(),
        body: StreamBuilder<QuerySnapshot>(
          // 1. Find Member Slug using Email
          stream: _db.collection('members').where('email', isEqualTo: userEmail).limit(1).snapshots(),
          builder: (context, memberSnap) {
            if (memberSnap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (!memberSnap.hasData || memberSnap.data!.docs.isEmpty) return const Center(child: Text("Profile not found"));

            String memberSlugId = memberSnap.data!.docs.first.id;

            return StreamBuilder<QuerySnapshot>(
              // 2. Find Loan Request using Slug
              stream: _db.collection('loan_requests').where('memberId', isEqualTo: memberSlugId).limit(1).snapshots(),
              builder: (context, loanSnap) {
                if (!loanSnap.hasData || loanSnap.data!.docs.isEmpty) return _buildNoLoanUI();

                var loanData = loanSnap.data!.docs.first.data() as Map<String, dynamic>;
                double totalRepayment = (loanData['totalRepayment'] ?? 0).toDouble();
                double emiAmount = (loanData['installmentAmount'] ?? 0).toDouble();
                String dueDate = loanData['next_due_date'] ?? "Next Week";

                return StreamBuilder<QuerySnapshot>(
                  // 3. Find Transactions to calculate remaining balance
                  stream: _db.collection('transactions')
                      .where('memberId', isEqualTo: memberSlugId)
                      .where('status', isEqualTo: 'Success')
                      .snapshots(),
                  builder: (context, txSnap) {
                    double paidAmount = 0;
                    if (txSnap.hasData) {
                      for (var doc in txSnap.data!.docs) {
                        paidAmount += (doc['amount'] ?? 0).toDouble();
                      }
                    }

                    // 4. THE REAL MATH: Balance = Total - Payments
                    double outstandingBalance = (totalRepayment - paidAmount).clamp(0, totalRepayment);

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLoanCard(context, outstandingBalance, emiAmount, dueDate),
                          const SizedBox(height: 24),
                          Text("Quick Actions", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          _buildActionGrid(context),
                          const SizedBox(height: 30),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Recent Transactions", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold)),
                              TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentHistoryScreen())), child: const Text("View All")),
                            ],
                          ),
                          _buildTransactionList(txSnap),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  // --- LOAN CARD ---
  Widget _buildLoanCard(BuildContext context, double balance, double emi, String date) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const EmiScheduleScreen()),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
              spreadRadius: -3,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Top-right decorative circle
            Positioned(
              right: -50,
              top: -50,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF334155).withOpacity(0.15),
                ),
              ),
            ),
            // Bottom-left decorative circle
            Positioned(
              left: -40,
              bottom: -40,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF334155).withOpacity(0.1),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF334155).withOpacity(0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF475569).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          "Active Loan",
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF475569).withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.credit_card,
                          color: Color(0xFF94A3B8),
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Outstanding Balance",
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currencyFormat.format(balance),
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _subStat("Next EMI", currencyFormat.format(emi)),
                      _subStat("Due Date", date, isAlert: true),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _subStat(String label, String value, {bool isAlert = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF94A3B8),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            color: isAlert ? const Color(0xFFFFB84D) : Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // --- APP BAR ---
  PreferredSizeWidget _buildDynamicAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('users').where('email', isEqualTo: _auth.currentUser?.email).limit(1).snapshots(),
        builder: (context, snapshot) {
          String name = snapshot.hasData && snapshot.data!.docs.isNotEmpty ? snapshot.data!.docs.first['name'] : "User";
          return Row(
            children: [
              CircleAvatar(backgroundColor: const Color(0xFF0F172A), child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Namaste,", style: TextStyle(color: Colors.grey, fontSize: 11)),
                  Text(name, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ],
          );
        },
      ),
      actions: [IconButton(onPressed: () => _auth.signOut().then((value) => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()))), icon: const Icon(Icons.logout, color: Colors.redAccent))],
    );
  }

  // --- HELPERS ---
  Widget _buildActionGrid(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _actionBtn(context, Icons.payment, "Pay EMI", const Color(0xFF0F172A), Colors.white, const PayEmiScreen()),
        _actionBtn(context, Icons.history, "History", Colors.white, Colors.black, const PaymentHistoryScreen()),
        _actionBtn(context, Icons.check_circle, "Closed", Colors.white, Colors.black, const LoanClosedScreen()),
        _actionBtn(context, Icons.add_chart, "Top-up", Colors.white, Colors.black, const TopUpLoanScreen()),
        _actionBtn(context, Icons.headset_mic, "Support", Colors.white, Colors.black, const SupportScreen()),
      ],
    );
  }

  Widget _actionBtn(BuildContext context, IconData icon, String label, Color bg, Color ic, Widget screen) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
      child: Column(children: [
        Container(height: 55, width: 55, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: bg == Colors.white ? Border.all(color: Colors.grey.shade200) : null), child: Icon(icon, color: ic)),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _buildTransactionList(AsyncSnapshot<QuerySnapshot> snapshot) {
    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("No transactions found")));
    return Column(
      children: snapshot.data!.docs.take(3).map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['title'] ?? "Payment", style: const TextStyle(fontWeight: FontWeight.bold)), Text(data['date'] ?? "", style: const TextStyle(color: Colors.grey, fontSize: 11))]),
              Text(currencyFormat.format(data['amount'] ?? 0), style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNoLoanUI() => const Center(child: Padding(padding: EdgeInsets.all(40), child: Text("No active loan found")));
}