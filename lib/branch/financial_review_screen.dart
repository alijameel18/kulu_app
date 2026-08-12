import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FinancialReviewScreen extends StatefulWidget {
  const FinancialReviewScreen({Key? key}) : super(key: key);

  @override
  _FinancialReviewScreenState createState() => _FinancialReviewScreenState();
}

class _FinancialReviewScreenState extends State<FinancialReviewScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Filter Logic
  String _selectedDateLabel = 'Today, 14 Oct';
  final Map<String, int> _filters = {
    'Today, 14 Oct': 0,
    'Yesterday': 1,
    'This Week': 7
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  // 🔥 Helper: Calculate Start Time for Query
  DateTime _getStartTime() {
    DateTime now = DateTime.now();
    DateTime startOfToday = DateTime(now.year, now.month, now.day);
    return startOfToday.subtract(Duration(days: _filters[_selectedDateLabel] ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E3A8A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Financial Review ",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF1E3A8A),
            fontWeight: FontWeight.bold,
            fontSize: 18, // Kept original
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedDateLabel,
                  icon: const Icon(Icons.calendar_today, size: 14, color: Color(0xFF64748B)),
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                  onChanged: (val) => setState(() => _selectedDateLabel = val!),
                  items: _filters.keys.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                ),
              ),
            ),
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF1E3A8A),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF1E3A8A),
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "Collections (In)"),
            Tab(text: "Disbursements (Out)"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDynamicCollectionsTab(),
          _buildDynamicDisbursementsTab(),
        ],
      ),
    );
  }

  // ===========================================================================
  // 💰 TAB 1: DYNAMIC COLLECTIONS
  // ===========================================================================
  Widget _buildDynamicCollectionsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('collections')
          .where('timestamp', isGreaterThanOrEqualTo: _getStartTime())
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        var docs = snapshot.data!.docs;
        double total = 0, cash = 0, online = 0;

        for (var doc in docs) {
          double amt = (doc['amount'] ?? 0).toDouble();
          total += amt;
          if (doc['type'] == 'Cash') cash += amt; else online += amt;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDynamicSummaryCard(total, cash, online),
              const SizedBox(height: 24),
              Text("Recent Transactions", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
              const SizedBox(height: 12),
              ...docs.map((doc) {
                var data = doc.data() as Map<String, dynamic>;
                return _buildTransactionTile(
                  name: data['name'] ?? "Unknown",
                  desc: data['desc'] ?? "N/A",
                  amount: "+ ₹ ${data['amount']}",
                  time: data['time'] ?? "N/A",
                  type: data['type'] ?? "Cash",
                  icon: data['type'] == "Cash" ? Icons.money : Icons.qr_code,
                  color: data['type'] == "Cash" ? Colors.green : Colors.purple,
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynamicSummaryCard(double total, double cash, double online) {
    double cashVal = total > 0 ? (cash / total) * 100 : 0;
    double onlineVal = total > 0 ? (online / total) * 100 : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Total Collected", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text("₹ ${total.toInt()}", style: GoogleFonts.plusJakartaSans(fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
                const SizedBox(height: 16),
                _buildLegendIndicator(Colors.green, "Cash: ₹ ${cash.toInt()}"),
                const SizedBox(height: 8),
                _buildLegendIndicator(Colors.purple, "Online: ₹ ${online.toInt()}"),
              ],
            ),
          ),
          SizedBox(
            height: 100, width: 100,
            child: PieChart(
              PieChartData(
                sectionsSpace: 0,
                centerSpaceRadius: 30,
                sections: [
                  PieChartSectionData(color: Colors.green, value: cashVal, radius: 15, showTitle: false),
                  PieChartSectionData(color: Colors.purple, value: onlineVal, radius: 15, showTitle: false),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  // ===========================================================================
  // 💸 TAB 2: DYNAMIC DISBURSEMENTS
  // ===========================================================================
  Widget _buildDynamicDisbursementsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('loans')
          .where('timestamp', isGreaterThanOrEqualTo: _getStartTime())
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        var docs = snapshot.data!.docs;
        double totalDisbursed = 0;
        int pendingCount = 0;

        for (var doc in docs) {
          if (doc['status'] == 'Disbursed') {
            totalDisbursed += (doc['amount'] ?? 0).toDouble();
          } else if (doc['status'] == 'Pending') {
            pendingCount++;
          }
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _buildMetricCard("Total Disbursed", "₹ ${totalDisbursed.toInt()}", Icons.outbox, Colors.blue)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildMetricCard("Pending Approval", "$pendingCount Files", Icons.pending_actions, Colors.orange)),
                ],
              ),
              const SizedBox(height: 24),
              Text("Loan Requests", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
              const SizedBox(height: 12),
              ...docs.map((doc) {
                var data = doc.data() as Map<String, dynamic>;
                return _buildLoanRequestTile(
                    id: data['id'] ?? "N/A",
                    name: data['name'] ?? "Unknown",
                    amount: "₹ ${data['amount']}",
                    status: data['status'] ?? "Pending",
                    officer: "FO: ${data['officer'] ?? 'Unassigned'}"
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  // --- REUSABLE HELPERS (MATCHING ORIGINAL FONT SIZES) ---

  Widget _buildLegendIndicator(Color color, String text) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(text, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildTransactionTile({
    required String name, required String desc, required String amount, required String time,
    required String type, required IconData icon, required Color color}) {

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                Text(desc, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.green)),
              Text(time, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLoanRequestTile({required String id, required String name, required String amount, required String status, required String officer}) {
    Color statusColor = status == 'Disbursed' ? Colors.grey : (status == 'Approved' ? Colors.green : Colors.orange);
    Color statusBg = statusColor.withOpacity(0.1);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(id, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                child: Text(status, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
              )
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
                    Text(officer, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.blue.shade700)),
                  ],
                ),
              ),
              Text(amount, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
            ],
          ),
        ],
      ),
    );
  }
}