import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DistrictPerformanceScreen extends StatefulWidget {
  // 🔥 Pass the District ID from the previous screen (Zonal Dashboard)
  final String districtId;

  const DistrictPerformanceScreen({Key? key, required this.districtId}) : super(key: key);

  @override
  _DistrictPerformanceScreenState createState() => _DistrictPerformanceScreenState();
}

class _DistrictPerformanceScreenState extends State<DistrictPerformanceScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _selectedFilter = 'This Month';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: _buildAppBar(),
      body: StreamBuilder<QuerySnapshot>(
        // 🔥 Fetching all branches belonging to this specific District
        stream: _db.collection('branches')
            .where('parentId', isEqualTo: widget.districtId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No branch data found for this district."));
          }

          var branches = snapshot.data!.docs;

          // 🔥 CALCULATE AGGREGATED STATS
          double totalDisbursed = 0;
          double totalOverdue = 0;
          double totalRecovered = 0;

          for (var doc in branches) {
            var data = doc.data() as Map<String, dynamic>;
            totalDisbursed += (data['disbursementAmount'] ?? 0).toDouble();
            totalOverdue += (data['overdueAmount'] ?? 0).toDouble();
            totalRecovered += (data['recoveryAmount'] ?? 0).toDouble();
          }

          double recoveryRate = totalDisbursed > 0
              ? (totalRecovered / totalDisbursed)
              : 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. HERO METRICS (DYNAMIC)
                _buildRecoveryHero(recoveryRate, totalDisbursed, totalOverdue),

                const SizedBox(height: 24),

                // 2. TREND GRAPH (DYNAMIC DATA)
                Text("Collection Trends", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildDynamicChart(widget.districtId),

                const SizedBox(height: 24),

                // 3. BRANCH BREAKDOWN (DYNAMIC LIST)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Branch Breakdown", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Text("Live Status", style: TextStyle(fontSize: 12, color: Colors.blue)),
                  ],
                ),
                const SizedBox(height: 12),

                // Build the list of branches
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: branches.length,
                  itemBuilder: (context, index) {
                    var data = branches[index].data() as Map<String, dynamic>;
                    return _buildBranchRow(data);
                  },
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F172A),
        icon: const Icon(Icons.download, color: Colors.white),
        label: const Text("Export PDF", style: TextStyle(color: Colors.white)),
        onPressed: () { /* Logic to generate PDF from 'branches' list */ },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGET: HERO METRICS
  // ---------------------------------------------------------------------------
  Widget _buildRecoveryHero(double rate, double disbursed, double overdue) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF334155)]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          SizedBox(
            height: 80, width: 80,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: rate,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF4ADE80)),
                  strokeWidth: 8,
                ),
                Center(child: Text("${(rate * 100).toInt()}%", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heroStat("Total Disbursed", "₹ ${disbursed.toStringAsFixed(1)}L"),
                const SizedBox(height: 12),
                _heroStat("Overdue Amount", "₹ ${overdue.toStringAsFixed(1)}L", isAlert: overdue > 5),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _heroStat(String label, String val, {bool isAlert = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Row(
          children: [
            Text(val, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            if (isAlert) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.all(2), color: Colors.red, child: const Text("HIGH", style: TextStyle(fontSize: 8, color: Colors.white))),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGET: BRANCH ROW
  // ---------------------------------------------------------------------------
  Widget _buildBranchRow(Map<String, dynamic> data) {
    double rec = (data['recoveryRate'] ?? 0).toDouble();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data['name'] ?? "Branch", style: const TextStyle(fontWeight: FontWeight.bold)),
            Text("NPA: ${data['npa'] ?? '0%'}", style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
          Text("${rec.toStringAsFixed(1)}%", style: TextStyle(fontWeight: FontWeight.bold, color: rec < 80 ? Colors.red : Colors.green)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGET: DYNAMIC CHART (Placeholder for daily data collection)
  // ---------------------------------------------------------------------------
  Widget _buildDynamicChart(String dId) {
    return StreamBuilder<QuerySnapshot>(
      // 🔥 This would fetch from a 'daily_stats' sub-collection
      stream: _db.collection('districts').doc(dId).collection('history').orderBy('date').limit(6).snapshots(),
      builder: (context, snapshot) {
        List<FlSpot> spots = [const FlSpot(0, 1), const FlSpot(5, 5)]; // Default
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          spots = snapshot.data!.docs.asMap().entries.map((e) {
            return FlSpot(e.key.toDouble(), (e.value['amount'] / 100000).toDouble());
          }).toList();
        }

        return Container(
          height: 200,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: LineChart(LineChartData(
            gridData: FlGridData(show: false),
            titlesData: FlTitlesData(show: false),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(spots: spots, isCurved: true, color: Colors.blue, barWidth: 4, dotData: FlDotData(show: false)),
            ],
          )),
        );
      },
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white, elevation: 0,
      leading: IconButton(icon: const Icon(Icons.arrow_back_ios, color: Colors.black), onPressed: () => Navigator.pop(context)),
      title: Text("Performance Analytics", style: GoogleFonts.plusJakartaSans(color: Colors.black, fontWeight: FontWeight.bold)),
    );
  }
}