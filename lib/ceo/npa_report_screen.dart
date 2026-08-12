import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class NpaReportScreen extends StatefulWidget {
  const NpaReportScreen({super.key});

  @override
  State<NpaReportScreen> createState() => _NpaReportScreenState();
}

class _NpaReportScreenState extends State<NpaReportScreen> {
  int _selectedFilterIndex = 0;
  final List<String> _filters = ["All", "Critical >90", "High Risk", "Watchlist"];
  final NumberFormat _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate 100
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200)),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text("Risk & Recovery",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)
        ),
      ),

      // 🔥 1. STREAM BUILDER
      body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('loans')
              .where('daysOverdue', isGreaterThan: 0) // Only fetch overdue loans
              .orderBy('daysOverdue', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            // Loading State
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
            }

            // Error State
            if (snapshot.hasError) {
              return Center(child: Text("Error: ${snapshot.error}"));
            }

            // Empty State
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text("No NPA Data Found (Clean Portfolio!)"));
            }

            var allDocs = snapshot.data!.docs;

            // ----------------------------------------
            // 🧮 2. CLIENT-SIDE CALCULATIONS
            // ----------------------------------------

            // A. Calculate Total PAR (Portfolio At Risk)
            double totalParAmount = 0;
            int totalLoans = allDocs.length; // Or fetch total active loans count separately

            // B. Zone Distribution Data
            Map<String, int> zoneRiskCount = {"North": 0, "South": 0, "East": 0, "West": 0};

            for (var doc in allDocs) {
              Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
              double amount = (data['amount'] ?? 0).toDouble();
              String zone = data['zone'] ?? "Other";

              totalParAmount += amount;

              // Map Zone (Simple normalization)
              if (zone.contains("North")) zoneRiskCount["North"] = (zoneRiskCount["North"] ?? 0) + 1;
              else if (zone.contains("South")) zoneRiskCount["South"] = (zoneRiskCount["South"] ?? 0) + 1;
              else if (zone.contains("East")) zoneRiskCount["East"] = (zoneRiskCount["East"] ?? 0) + 1;
              else if (zone.contains("West")) zoneRiskCount["West"] = (zoneRiskCount["West"] ?? 0) + 1;
            }

            // C. NPA Ratio (Mock logic: Assuming total portfolio is ~5x the risk for demo percentage)
            // In real app, fetch 'totalDisbursed' to calculate exact %
            double npaRatio = totalLoans == 0 ? 0 : (allDocs.length / (allDocs.length * 5));

            // D. Filter the List based on Tab Selection
            var filteredList = allDocs.where((doc) {
              int days = (doc.data() as Map<String, dynamic>)['daysOverdue'] ?? 0;
              if (_selectedFilterIndex == 1) return days > 90; // Critical
              if (_selectedFilterIndex == 2) return days > 60 && days <= 90; // High Risk
              if (_selectedFilterIndex == 3) return days > 30 && days <= 60; // Watchlist
              return true; // All
            }).toList();


            // ----------------------------------------
            // 🎨 3. UI RENDERING
            // ----------------------------------------
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. RISK SCORECARD
                  _buildScoreCard(totalParAmount, npaRatio),

                  const SizedBox(height: 30),

                  // 2. ZONE RISK BAR (Dynamic)
                  Text("Zone Risk Distribution (Count)", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
                  const SizedBox(height: 16),
                  _buildZoneChart(zoneRiskCount, allDocs.length),

                  const SizedBox(height: 30),

                  // 3. FILTER TABS
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, index) {
                        bool isSelected = _selectedFilterIndex == index;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedFilterIndex = index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF0F172A) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade300),
                            ),
                            child: Center(
                              child: Text(
                                _filters[index],
                                style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected ? Colors.white : Colors.grey
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 4. CLEAN LIST (Filtered)
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredList.length,
                    itemBuilder: (ctx, index) {
                      var data = filteredList[index].data() as Map<String, dynamic>;
                      String id = filteredList[index].id;
                      return _buildDefaulterTile(data, id);
                    },
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            );
          }
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGET HELPER METHODS
  // ---------------------------------------------------------------------------

  Widget _buildScoreCard(double totalAmount, double ratio) {
    String formattedAmount = totalAmount > 100000
        ? "₹ ${(totalAmount / 100000).toStringAsFixed(2)} L"
        : _currencyFormat.format(totalAmount);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Portfolio At Risk (PAR)", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(formattedAmount, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontSize: 32, fontWeight: FontWeight.w800)),
                ],
              ),
              // Visual Indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    const Icon(Icons.arrow_upward, size: 14, color: Colors.red),
                    const SizedBox(width: 4),
                    Text("${(ratio * 100).toStringAsFixed(1)}%", style: GoogleFonts.plusJakartaSans(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 30),

          // The Risk Meter
          SizedBox(
            height: 120,
            width: 200,
            child: CustomPaint(
              painter: CleanGaugePainter(percentage: ratio),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("${(ratio * 100).toStringAsFixed(1)}%", style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                      Text("NPA Ratio", style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneChart(Map<String, int> zoneData, int total) {
    // Avoid division by zero
    int safeTotal = total == 0 ? 1 : total;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildBar("North", (zoneData["North"]! / safeTotal), const Color(0xFFE11D48)),
          _buildBar("East", (zoneData["East"]! / safeTotal), const Color(0xFFF59E0B)),
          _buildBar("South", (zoneData["South"]! / safeTotal), const Color(0xFF3B82F6)),
          _buildBar("West", (zoneData["West"]! / safeTotal), const Color(0xFF10B981)),
        ],
      ),
    );
  }

  Widget _buildBar(String label, double pct, Color color) {
    // If pct is 0, show a tiny bar so it's not invisible
    double displayHeight = pct == 0 ? 4 : (80 * pct);
    // Cap height at 80
    if (displayHeight > 80) displayHeight = 80;

    return Column(
      children: [
        Text("${(pct * 100).toInt()}%", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 6),
        Container(
          width: 40,
          height: displayHeight,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
      ],
    );
  }

  Widget _buildDefaulterTile(Map<String, dynamic> data, String docId) {
    int days = data['daysOverdue'] ?? 0;
    String name = data['borrowerName'] ?? "Unknown";
    double amount = (data['amount'] ?? 0).toDouble();
    bool isCritical = days > 90;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          // Risk Indicator Line
          Container(
            width: 4, height: 40,
            decoration: BoxDecoration(
                color: isCritical ? const Color(0xFFE11D48) : Colors.orange,
                borderRadius: BorderRadius.circular(4)
            ),
          ),
          const SizedBox(width: 16),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0F172A))),
                const SizedBox(height: 2),
                Text("Overdue: $days Days", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: isCritical ? const Color(0xFFE11D48) : Colors.orange, fontWeight: FontWeight.w600)),
              ],
            ),
          ),

          // Amount & Action
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_currencyFormat.format(amount), style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0F172A))),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: (){
                  // Navigate to Loan Details Page
                },
                child: Text("View", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blue)),
              )
            ],
          )
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 🎨 CLEAN GAUGE PAINTER
// ---------------------------------------------------------------------------
class CleanGaugePainter extends CustomPainter {
  final double percentage;
  CleanGaugePainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    Paint trackPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    // Gradient Progress
    Paint progressPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFF59E0B), Color(0xFFE11D48)], // Amber to Rose
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    Offset center = Offset(size.width / 2, size.height * 0.8);
    double radius = size.width / 2.2;

    // Background Arc (Half Circle)
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi, pi, false, trackPaint);

    // Progress Arc (Percentage mapped to PI)
    // Capping at 1.0 (100%) so it doesn't overdraw
    double safePercent = percentage > 1.0 ? 1.0 : percentage;
    double sweepAngle = pi * safePercent;

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi, sweepAngle, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}