import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class DailyOperationsScreen extends StatefulWidget {
  const DailyOperationsScreen({Key? key}) : super(key: key);

  @override
  _DailyOperationsScreenState createState() => _DailyOperationsScreenState();
}

class _DailyOperationsScreenState extends State<DailyOperationsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Live Operations", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            Text(DateFormat('EEEE, d MMM').format(DateTime.now()), style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12)),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white, // 🔥 Color for the active tab text
          unselectedLabelColor: Colors.white70, // 🔥 Color for the inactive tab text (slightly faded)
          tabs: const [
            Tab(text: "Live Monitor"),
            Tab(text: "Transactions"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLiveMonitorTab(),
          _buildTransactionsTab(),
        ],
      ),
      bottomNavigationBar: _buildEODButton(),
    );
  }

  Widget _buildLiveMonitorTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. DYNAMIC BRANCH PROGRESS WITH NULL SAFETY
          StreamBuilder<DocumentSnapshot>(
            stream: _db.collection('branch_stats').doc('today').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const LinearProgressIndicator();

              // 🔥 CRITICAL FIX: Check if document exists before casting
              if (!snapshot.hasData || !snapshot.data!.exists) {
                return _buildProgressCard(0.0, 0.0, 1.0); // Show 0% if document is missing
              }

              var data = snapshot.data!.data() as Map<String, dynamic>?;
              if (data == null) return _buildProgressCard(0.0, 0.0, 1.0);

              double target = (data['total_target'] ?? 1.0).toDouble();
              double collected = (data['total_collected'] ?? 0.0).toDouble();
              double progress = (collected / target).clamp(0.0, 1.0);

              return _buildProgressCard(progress, collected, target);
            },
          ),

          const SizedBox(height: 24),
          Text("Field Officer Status", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
          const SizedBox(height: 12),

          // 2. DYNAMIC OFFICER LIST
          StreamBuilder<QuerySnapshot>(
            stream: _db.collection('users').where('role', isEqualTo: 'Field Officer').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              var officers = snapshot.data!.docs;

              if (officers.isEmpty) return const Center(child: Text("No Field Officers found."));

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: officers.length,
                itemBuilder: (context, index) {
                  var data = officers[index].data() as Map<String, dynamic>? ?? {};
                  return _buildOfficerCard(data);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('transactions').orderBy('timestamp', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("No transactions recorded today."));
        }

        var docs = snapshot.data!.docs;
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>? ?? {};
            return _buildTransactionItem(data, index != docs.length - 1);
          },
        );
      },
    );
  }

  // ===========================================================================
  // 🧩 UI HELPERS (UNTOUCHED DESIGN)
  // ===========================================================================

  Widget _buildProgressCard(double progress, double collected, double target) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color(0xFF1E3A8A).withOpacity(0.2), blurRadius: 5, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Daily Collection Target", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontWeight: FontWeight.w600)),
              Text("${(progress * 100).toInt()}%", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF2563EB), fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: const Color(0xFFEFF6FF),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF2563EB)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Collected: ₹ ${collected.toInt()}", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
              Text("Target: ₹ ${target.toInt()}", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildOfficerCard(Map<String, dynamic> data) {
    double collected = (data['collected_amount'] ?? 0.0).toDouble();
    double target = (data['target_amount'] ?? 1.0).toDouble();
    double progress = (collected / target).clamp(0.0, 1.0);

    String lastSync = "N/A";
    if (data['last_sync'] != null) {
      DateTime dt = (data['last_sync'] as Timestamp).toDate();
      lastSync = "${DateTime.now().difference(dt).inMinutes}m ago";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(radius: 24, backgroundColor: Colors.blue.shade50, backgroundImage: data['image'] != null ? NetworkImage(data['image']) : null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data['name'] ?? "Unknown", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text("Synced $lastSync • ${data['battery'] ?? 0}% Battery", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text("Cash in Hand", style: TextStyle(fontSize: 10, color: Colors.blue)),
                  Text("₹ ${data['cash_in_hand'] ?? 0}", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                ],
              )
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: progress, minHeight: 4, borderRadius: BorderRadius.circular(4), color: Colors.blue),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> data, bool showLine) {
    bool isCredit = data['type'] == 'credit';
    DateTime dt = data['timestamp'] != null ? (data['timestamp'] as Timestamp).toDate() : DateTime.now();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Text(DateFormat('hh:mm a').format(dt), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
              if (showLine) Expanded(child: Container(width: 2, color: Colors.grey.shade200, margin: const EdgeInsets.symmetric(vertical: 4)))
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Icon(isCredit ? Icons.arrow_downward : Icons.arrow_upward, color: isCredit ? Colors.green : Colors.red),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(data['action'] ?? "Transaction", style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text("By ${data['user_name'] ?? 'System'}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ])),
                  Text("₹ ${data['amount'] ?? 0}", style: TextStyle(fontWeight: FontWeight.bold, color: isCredit ? Colors.green : Colors.red)),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEODButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(color: Colors.white),
      child: ElevatedButton(
        onPressed: () {},
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), padding: const EdgeInsets.symmetric(vertical: 16)),
        child: const Text("Close Day (EOD)", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}