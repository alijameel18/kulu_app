import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart'; // Add intl dependency in pubspec.yaml for formatting

class FinancialStatementScreen extends StatefulWidget {
  const FinancialStatementScreen({super.key});

  @override
  State<FinancialStatementScreen> createState() => _FinancialStatementScreenState();
}

class _FinancialStatementScreenState extends State<FinancialStatementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  // Helper to format currency (e.g. 1000000 -> 10 L or 1 Cr)
  String formatCurrency(num amount) {
    if (amount >= 10000000) {
      return "₹ ${(amount / 10000000).toStringAsFixed(2)} Cr";
    } else if (amount >= 100000) {
      return "₹ ${(amount / 100000).toStringAsFixed(2)} L";
    } else {
      return NumberFormat.currency(locale: "en_IN", symbol: "₹ ").format(amount);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Financial Reports",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
        actions: [
          IconButton(onPressed: (){}, icon: const Icon(Icons.print, color: Colors.black54)),
          IconButton(onPressed: (){}, icon: const Icon(Icons.download, color: Colors.blue)),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF0F172A),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF0F172A),
          indicatorWeight: 3,
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(text: "Balance Sheet"),
            Tab(text: "Profit & Loss"),
            Tab(text: "Cash Flow"),
          ],
        ),
      ),

      // 🔥 FETCHING LIVE DATA
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('analytics').doc('financial_overview').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return _buildEmptyState();
          }

          // Parse Data
          Map<String, dynamic> data = snapshot.data!.data() as Map<String, dynamic>;

          return TabBarView(
            controller: _tabController,
            children: [
              _buildBalanceSheet(data),
              _buildProfitLoss(data),
              _buildCashFlow(data),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart_rounded, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 10),
          Text("No Financial Data Yet", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
          Text("Data will appear once transactions occur.", style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🏛️ TAB 1: BALANCE SHEET (Dynamic)
  // ---------------------------------------------------------------------------
  Widget _buildBalanceSheet(Map<String, dynamic> data) {
    double assets = (data['totalAssets'] ?? 0).toDouble();
    double liabilities = (data['totalLiabilities'] ?? 0).toDouble();

    // Calculate Ratio for Donut Chart
    double totalVolume = assets + liabilities;
    double assetRatio = totalVolume == 0 ? 0.5 : assets / totalVolume;
    double ratioText = totalVolume == 0 ? 0 : assets / (liabilities == 0 ? 1 : liabilities);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // 1. VISUAL SUMMARY
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Total Assets", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(formatCurrency(assets), style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                      const SizedBox(height: 16),
                      Text("Total Liabilities", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(formatCurrency(liabilities), style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.redAccent)),
                    ],
                  ),
                ),
                // Dynamic Chart
                SizedBox(
                  height: 120, width: 120,
                  child: CustomPaint(
                    painter: AssetLiabilityPainter(assetRatio: assetRatio),
                    child: Center(
                      child: Text("${ratioText.toStringAsFixed(2)}x", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                )
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 2. DETAILED LEDGER
          _buildSectionHeader("Current Assets"),
          _buildLedgerRow("Cash in Hand", formatCurrency(data['cashInHand'] ?? 0), isBold: false),
          _buildLedgerRow("Bank Balance", formatCurrency(data['bankBalance'] ?? 0), isBold: false),
          _buildLedgerRow("Loans Outstanding", formatCurrency(data['loansOutstanding'] ?? 0), isBold: false),
          _buildLedgerRow("Total Current Assets", formatCurrency(assets), isBold: true, isTotal: true),

          const SizedBox(height: 24),
          _buildSectionHeader("Liabilities"),
          _buildLedgerRow("Bank Loans Taken", formatCurrency(data['loansTaken'] ?? 0), isBold: false),
          _buildLedgerRow("Investor Capital", formatCurrency(data['investorCapital'] ?? 0), isBold: false),
          _buildLedgerRow("Total Liabilities", formatCurrency(liabilities), isBold: true, isTotal: true),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📈 TAB 2: PROFIT & LOSS (Dynamic)
  // ---------------------------------------------------------------------------
  Widget _buildProfitLoss(Map<String, dynamic> data) {
    double netProfit = (data['netProfit'] ?? 0).toDouble();
    double income = (data['totalIncome'] ?? 0).toDouble();
    double expenses = (data['totalExpenses'] ?? 0).toDouble();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Net Profit Hero
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF064E3B), Color(0xFF10B981)]), // Green Gradient
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Net Profit (YTD)", style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 8),
                Text(formatCurrency(netProfit), style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                  child: Text("+ 18% vs last year", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                )
              ],
            ),
          ),

          const SizedBox(height: 30),

          _buildSectionHeader("Income Breakdown"),
          _buildLedgerRow("Interest Income", formatCurrency(data['interestIncome'] ?? 0), isBold: false),
          _buildLedgerRow("Processing Fees", formatCurrency(data['feesIncome'] ?? 0), isBold: false),
          _buildLedgerRow("Total Income", formatCurrency(income), isBold: true, isTotal: true),

          const SizedBox(height: 24),

          _buildSectionHeader("Expense Breakdown"),
          _buildLedgerRow("Operational Costs", formatCurrency(data['opsCost'] ?? 0), isBold: false),
          _buildLedgerRow("Bad Debts (NPA)", formatCurrency(data['badDebt'] ?? 0), isBold: false),
          _buildLedgerRow("Total Expenses", formatCurrency(expenses), isBold: true, isTotal: true),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 💸 TAB 3: CASH FLOW (Dynamic List)
  // ---------------------------------------------------------------------------
  Widget _buildCashFlow(Map<String, dynamic> data) {
    // Assuming 'transactions' is a List of Maps inside the document
    List<dynamic> transactions = data['recentTransactions'] ?? [];

    if (transactions.isEmpty) {
      return Center(child: Text("No recent cash flow", style: GoogleFonts.plusJakartaSans(color: Colors.grey)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        var txn = transactions[index];
        bool isCredit = txn['type'] == 'credit';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(txn['title'] ?? 'Transaction', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
                  Text(txn['date'] ?? 'Today', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey)),
                ],
              ),
              Text(
                "${isCredit ? '+' : '-'} ${formatCurrency(txn['amount'])}",
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    color: isCredit ? Colors.green : Colors.red
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 HELPER WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
      ),
    );
  }

  Widget _buildLedgerRow(String label, String value, {required bool isBold, bool isTotal = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isTotal ? const Color(0xFFEFF6FF) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isTotal ? Colors.blue.shade100 : Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: isBold ? FontWeight.bold : FontWeight.w500, color: const Color(0xFF334155))),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: isBold ? FontWeight.bold : FontWeight.w500, color: const Color(0xFF0F172A))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 🎨 CUSTOM PAINTER: ASSET DONUT
// ---------------------------------------------------------------------------
class AssetLiabilityPainter extends CustomPainter {
  final double assetRatio;
  AssetLiabilityPainter({required this.assetRatio});

  @override
  void paint(Canvas canvas, Size size) {
    double strokeWidth = 12;
    Rect rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // 1. Liabilities Circle (Red - Background)
    Paint liabilityPaint = Paint()
      ..color = Colors.redAccent.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 2, false, liabilityPaint);

    // 2. Assets Arc (Navy - Foreground)
    Paint assetPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double sweepAngle = math.pi * 2 * assetRatio;
    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, assetPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}