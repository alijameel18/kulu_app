import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Import your actual screen files
import 'package:kulu_app/global_admin/risk_analysis_screen.dart';
import 'package:kulu_app/global_admin/zonal_performance_screen.dart';
import 'activity_log_screen.dart';
import 'financial_statement_screen.dart';

class SystemReportScreen extends StatelessWidget {
  const SystemReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate 100
      body: Stack(
        children: [
          // 1. BACKGROUND HEADER (Visuals Only)
          Container(
            height: 250,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
          ),

          // 2. MAIN SCROLLABLE CONTENT
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // --- GLOBAL STATS (UNRESTRICTED) ---
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('zones').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildLoadingCard();
                      }

                      if (snapshot.hasError) {
                        return _buildErrorCard('Error loading data: ${snapshot.error}');
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return _buildEmptyStateCard(context);
                      }

                      // --- DATA PROCESSING ---
                      var zones = snapshot.data!.docs;
                      double globalGiven = 0;
                      double globalCollected = 0;
                      double maxVal = 1; // Prevent division by zero

                      for (var doc in zones) {
                        var data = doc.data() as Map<String, dynamic>;
                        double given = (data['totalDisbursed'] ?? 0).toDouble();
                        double collected = (data['totalRecovered'] ?? 0).toDouble();

                        globalGiven += given;
                        globalCollected += collected;
                        if (given > maxVal) maxVal = given;
                      }

                      double efficiency = globalGiven == 0 ? 0 : (globalCollected / globalGiven) * 100;

                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withOpacity(0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Performance Overview",
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    Text(
                                      "Disbursement vs Recovery",
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    _buildLegendDot(const Color(0xFF3B82F6), "Given"),
                                    const SizedBox(width: 12),
                                    _buildLegendDot(const Color(0xFF10B981), "Collected"),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),

                            // DYNAMIC BAR CHART AREA
                            SizedBox(
                              height: 180,
                              width: double.infinity,
                              child: zones.isNotEmpty
                                  ? Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: zones.take(4).map((doc) {
                                  var data = doc.data() as Map<String, dynamic>;
                                  double given = (data['totalDisbursed'] ?? 0).toDouble();
                                  double collected = (data['totalRecovered'] ?? 0).toDouble();

                                  double hGiven = (given / maxVal) * 140;
                                  double hCol = (collected / maxVal) * 140;

                                  if (hGiven < 5) hGiven = 5;
                                  if (hCol < 5) hCol = 5;

                                  return _buildBarGroup(
                                    data['name']?.toString() ?? 'Zone',
                                    hGiven,
                                    hCol,
                                  );
                                }).toList(),
                              )
                                  : Center(
                                child: Text(
                                  "No zone data available",
                                  style: GoogleFonts.plusJakartaSans(color: Colors.grey),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Divider(),
                            Center(
                              child: Text(
                                "System Efficiency: ${efficiency.toStringAsFixed(1)}%",
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: efficiency > 80
                                      ? Colors.green
                                      : efficiency > 60
                                      ? Colors.orange
                                      : Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Additional stats
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildStatCard("Total Disbursed", "₹${globalGiven.toStringAsFixed(2)}", Colors.blue),
                                _buildStatCard("Total Recovered", "₹${globalCollected.toStringAsFixed(2)}", Colors.green),
                                _buildStatCard("Active Zones", zones.length.toString(), Colors.purple),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),

                  // --- DOWNLOADS HEADER ---
                  Text(
                    "Export Reports",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- REPORTS GRID (ALL UNLOCKED) ---
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.1,
                    children: [
                      // 1. Financial Statements
                      _buildReportCard(
                        context,
                        Icons.pie_chart,
                        "Financial\nStatements",
                        "P&L, Balance Sheet",
                        Colors.orange,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FinancialStatementScreen()),
                          );
                        },
                      ),

                      // 2. Activity Logs
                      _buildReportCard(
                        context,
                        Icons.history,
                        "Activity\nLogs",
                        "User Actions, Login",
                        Colors.blue,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ActivityLogScreen()),
                          );
                        },
                      ),

                      // 3. Risk Analysis
                      _buildReportCard(
                        context,
                        Icons.warning_amber_rounded,
                        "Risk (NPA)\nAnalysis",
                        "Overdue >90 Days",
                        Colors.red,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RiskAnalysisScreen()),
                          );
                        },
                      ),

                      // 4. Zonal Performance
                      _buildReportCard(
                        context,
                        Icons.map,
                        "Zonal\nPerformance",
                        "Branch Breakdown",
                        Colors.purple,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ZonalPerformanceScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),

          // 3. CUSTOM APP BAR
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back Button
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                      ),
                    ),

                    Text(
                      "System Analytics",
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // LIVE DATA BUTTON
                    GestureDetector(
                      onTap: () {
                        // Refresh Logic
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Data refreshed successfully!"),
                            backgroundColor: Color(0xFF10B981),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.greenAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Live Data",
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 HELPER WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFF0F172A)),
            SizedBox(height: 16),
            Text("Loading analytics data...", style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(String errorMessage) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 50, color: Colors.red),
            const SizedBox(height: 10),
            Text(
              "Failed to load data",
              style: GoogleFonts.plusJakartaSans(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyStateCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bar_chart, size: 50, color: Colors.grey.shade300),
            const SizedBox(height: 10),
            Text("No Data Available", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
            Text(
              "Create Zones & Loans to see analytics",
              style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            color: Colors.grey,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBarGroup(String label, double loanHeight, double recoveryHeight) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Loan Bar
            Container(
              width: 10,
              height: loanHeight,
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 6),
            // Recovery Bar
            Container(
              width: 10,
              height: recoveryHeight,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF34D399), Color(0xFF059669)],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 50,
          child: Text(
            label,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReportCard(
      BuildContext context,
      IconData icon,
      String title,
      String subtitle,
      Color color, {
        VoidCallback? onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                Icon(Icons.download_rounded, color: Colors.grey.shade400, size: 20),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFF0F172A),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: Colors.grey,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }
}