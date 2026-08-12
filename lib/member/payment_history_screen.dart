import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final currencyFormat = NumberFormat.currency(locale: 'HI', symbol: '₹ ');

  @override
  Widget build(BuildContext context) {
    final String? userEmail = _auth.currentUser?.email;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Payment History",
            style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF0F172A),
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 1. Get Member Slug ID
        stream: _db.collection('members').where('email', isEqualTo: userEmail).limit(1).snapshots(),
        builder: (context, memberSnapshot) {
          if (!memberSnapshot.hasData || memberSnapshot.data!.docs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          String memberId = memberSnapshot.data!.docs.first.id;

          return StreamBuilder<QuerySnapshot>(
            // 2. Get All Transactions for this member
            stream: _db.collection('transactions')
                .where('memberId', isEqualTo: memberId)
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, txSnapshot) {
              if (txSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final List<DocumentSnapshot> allTxs = txSnapshot.hasData ? txSnapshot.data!.docs : [];

              // --- DATA AGGREGATION ---
              double totalRepaid = 0;
              Map<String, double> monthlyDataMap = {};

              for (var doc in allTxs) {
                var data = doc.data() as Map<String, dynamic>;
                if (data['status'] == 'Success') {
                  double amt = (data['amount'] ?? 0).toDouble();
                  totalRepaid += amt;

                  if (data['timestamp'] != null) {
                    DateTime date = (data['timestamp'] as Timestamp).toDate();
                    // Key format: "01-2026" (Month-Year) to ensure uniqueness
                    String key = "${date.month}-${date.year}";
                    monthlyDataMap[key] = (monthlyDataMap[key] ?? 0) + amt;
                  }
                }
              }

              return SingleChildScrollView(
                child: Column(
                  children: [
                    // --- DYNAMIC CHART HEADER ---
                    _buildAnalyticsHeader(totalRepaid, monthlyDataMap),

                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text("Recent Activity",
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (allTxs.isEmpty)
                      const Padding(padding: EdgeInsets.all(40), child: Text("No transactions recorded yet."))
                    else
                      _buildDynamicTimeline(allTxs),

                    const SizedBox(height: 100),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // --- 🛠 IMPROVED CHART LOGIC ---
  Widget _buildAnalyticsHeader(double total, Map<String, double> monthlyDataMap) {
    List<Map<String, dynamic>> chartItems = [];
    DateTime now = DateTime.now();

    // Generate last 6 months in chronological order (Oldest -> Newest)
    for (int i = 5; i >= 0; i--) {
      // Correctly go back 'i' months without day-of-month bugs
      DateTime monthDate = DateTime(now.year, now.month - i, 1);

      String label = DateFormat('MMM').format(monthDate); // "Aug", "Sep" etc.
      String key = "${monthDate.month}-${monthDate.year}";
      double value = monthlyDataMap[key] ?? 0;

      chartItems.add({
        'label': label,
        'value': value,
        'isActive': i == 0, // Highlight current month
      });
    }

    // Calculate max value for relative bar heights
    double maxVal = chartItems.map((e) => e['value'] as double).reduce((a, b) => a > b ? a : b);
    if (maxVal == 0) maxVal = 1; // Avoid division by zero

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Total Repaid", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(currencyFormat.format(total),
                      style: GoogleFonts.plusJakartaSans(fontSize: 26, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                child: Text("Excellent Score",
                    style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF15803D))),
              )
            ],
          ),
          const SizedBox(height: 24),
          // --- THE FLEXIBLE BAR CHART ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: chartItems.map((item) {
              double heightPct = (item['value'] / maxVal).clamp(0.1, 1.0);
              return _buildBar(item['label'], heightPct, item['isActive']);
            }).toList(),
          )
        ],
      ),
    );
  }

  Widget _buildBar(String label, double heightPct, bool isActive) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 80 * heightPct,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey)),
      ],
    );
  }

  Widget _buildDynamicTimeline(List<DocumentSnapshot> docs) {
    String currentMonthHeader = "";
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        var data = docs[index].data() as Map<String, dynamic>;
        DateTime date = (data['timestamp'] as Timestamp).toDate();
        String monthLabel = DateFormat('MMMM yyyy').format(date);

        bool showHeader = monthLabel != currentMonthHeader;
        currentMonthHeader = monthLabel;

        return Column(
          children: [
            if (showHeader) _buildMonthGroup(monthLabel),
            _buildTimelineItem(
              title: data['title'] ?? "Payment",
              date: DateFormat('dd MMM • hh:mm a').format(date),
              amount: "- ${currencyFormat.format(data['amount'])}",
              status: data['status'] ?? "Success",
              isLast: index == docs.length - 1,
            ),
          ],
        );
      },
    );
  }

  Widget _buildMonthGroup(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(4)),
            child: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
          ),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 1, color: Colors.grey.shade200)),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({required String title, required String date, required String amount, required String status, required bool isLast}) {
    Color statusColor = status == "Failed" ? Colors.red : Colors.green;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(width: 32, height: 32, decoration: BoxDecoration(color: statusColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(status == "Failed" ? Icons.close : Icons.check, size: 14, color: statusColor)),
                if (!isLast) Expanded(child: Container(width: 2, color: Colors.grey.shade200))
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 5)]),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey))]),
                    Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}