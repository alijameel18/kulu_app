import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';

class RiskAnalysisScreen extends StatefulWidget {
  const RiskAnalysisScreen({super.key});

  @override
  State<RiskAnalysisScreen> createState() => _RiskAnalysisScreenState();
}

class _RiskAnalysisScreenState extends State<RiskAnalysisScreen> {
  int _selectedTab = 0; // 0: Trend, 1: Breakdown

  String formatCurrency(num amount) {
    if (amount >= 10000000) return "₹ ${(amount / 10000000).toStringAsFixed(2)} Cr";
    if (amount >= 100000) return "₹ ${(amount / 100000).toStringAsFixed(2)} L";
    return NumberFormat.currency(locale: "en_IN", symbol: "₹ ").format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Ultra-light Slate
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200)),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text("Risk Assessment",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)
        ),
      ),
      // 🔥 STREAM BUILDER FOR LIVE DATA
      body: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('analytics').doc('risk_report').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _buildEmptyState();
            }

            var data = snapshot.data!.data() as Map<String, dynamic>;
            double riskPct = (data['riskPercentage'] ?? 0).toDouble();
            double totalExp = (data['totalExposure'] ?? 0).toDouble();
            double npaVal = (data['npaValue'] ?? 0).toDouble();
            List<dynamic> trendData = data['trendData'] ?? [0,0,0,0,0,0];
            Map<String, dynamic> zoneMap = data['zoneBreakdown'] ?? {};
            List<dynamic> riskyBranches = data['riskyBranches'] ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. HERO RISK CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 20, offset: const Offset(0, 10))],
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Column(
                      children: [
                        // Premium Gauge
                        SizedBox(
                          height: 160,
                          width: 220,
                          child: CustomPaint(
                            painter: PremiumGaugePainter(riskPercentage: riskPct),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 30),
                                  Text("${riskPct.toStringAsFixed(1)}%", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontSize: 42, fontWeight: FontWeight.w800, letterSpacing: -1)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(20)),
                                    child: Text(riskPct > 5 ? "HIGH RISK" : "STABLE",
                                        style: GoogleFonts.plusJakartaSans(
                                            color: riskPct > 5 ? Colors.redAccent : Colors.green,
                                            fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1
                                        )
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Key Stats Divider
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey.shade200)
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatItem("Total Exposure", formatCurrency(totalExp)),
                              Container(height: 30, width: 1, color: Colors.grey.shade300),
                              _buildStatItem("At Risk Value", formatCurrency(npaVal)),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // 2. SEGMENTED CONTROL (TABS)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200)
                    ),
                    child: Row(
                      children: [
                        _buildTab("Trend History", 0),
                        _buildTab("Zone View", 1),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 3. DYNAMIC CONTENT
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _selectedTab == 0
                        ? _buildTrendGraph(trendData)
                        : _buildZoneBreakdown(zoneMap),
                  ),

                  const SizedBox(height: 32),

                  // 4. RISK RANKING LIST
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Top Risk Contributors", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                      Text("View Report", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blue)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  ...riskyBranches.asMap().entries.map((entry) {
                    int idx = entry.key + 1;
                    var branch = entry.value;
                    return _buildRankRow(
                        idx,
                        branch['name'] ?? 'Branch',
                        formatCurrency((branch['amount'] ?? 0)),
                        (branch['pct'] ?? 0).toDouble()
                    );
                  }),

                  const SizedBox(height: 50),
                ],
              ),
            );
          }
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(child: Text("No Risk Data Available", style: GoogleFonts.plusJakartaSans(color: Colors.grey)));
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTab(String title, int index) {
    bool isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0F172A) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.grey,
                    fontSize: 13
                )
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrendGraph(List<dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("NPA Trend", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
                child: Text("Monthly View", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red)),
              )
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(painter: PremiumTrendPainter(dataPoints: data)),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneBreakdown(Map<String, dynamic> zones) {
    return Column(
      children: zones.entries.map((entry) {
        double val = (entry.value as num).toDouble();
        Color color = val > 10 ? Colors.redAccent : (val > 5 ? Colors.orange : Colors.green);
        return _buildZoneRow(entry.key, val, color);
      }).toList(),
    );
  }

  Widget _buildZoneRow(String label, double value, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF334155))),
              Text("${value.toStringAsFixed(1)}%", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 12, color: color)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 20, // Normalized to max 20% risk
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRankRow(int rank, String name, String amount, double pct) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
            child: Center(child: Text("#$rank", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A), fontSize: 14)),
                Text(amount, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
            child: Text("$pct%", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.redAccent)),
          )
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 🎨 PAINTERS (Updated to accept dynamic data)
// ---------------------------------------------------------------------------

class PremiumGaugePainter extends CustomPainter {
  final double riskPercentage;
  PremiumGaugePainter({required this.riskPercentage});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background Arc
    Paint trackPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    // 2. Gradient Progress Arc
    Paint progressPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF22C55E), Color(0xFFEAB308), Color(0xFFEF4444)], // Green -> Yellow -> Red
        stops: [0.0, 0.5, 1.0],
        startAngle: -math.pi,
        endAngle: 0,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 2))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    Offset center = Offset(size.width / 2, size.height * 0.85);
    double radius = size.width / 2;

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -math.pi, math.pi, false, trackPaint);

    // Map percentage (0-20% scale assumed) to angle
    double sweepAngle = math.pi * (riskPercentage / 20);
    // Clamp to max PI
    if (sweepAngle > math.pi) sweepAngle = math.pi;

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -math.pi, sweepAngle, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PremiumTrendPainter extends CustomPainter {
  final List<dynamic> dataPoints; // Passed from Firestore [2, 5, 3, 8...]
  PremiumTrendPainter({this.dataPoints = const []});

  @override
  void paint(Canvas canvas, Size size) {
    Paint linePaint = Paint()
      ..color = const Color(0xFFEF4444) // Red Line
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFFEF4444).withOpacity(0.15), Colors.white.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    // Default Fallback
    List<double> points = dataPoints.isEmpty
        ? [0.2, 0.3, 0.4, 0.35, 0.5, 0.6] // Mock
        : dataPoints.map((e) => (e as num).toDouble() / 100).toList(); // Normalize

    if (points.length < 2) return;

    Path path = Path();
    double stepX = size.width / (points.length - 1);

    path.moveTo(0, size.height * (1 - points[0]));

    for (int i = 0; i < points.length - 1; i++) {
      double x1 = i * stepX;
      double y1 = size.height * (1 - points[i]);
      double x2 = (i + 1) * stepX;
      double y2 = size.height * (1 - points[i+1]);

      // Simple cubic bezier smoothing
      path.cubicTo(
          x1 + stepX / 2, y1,
          x1 + stepX / 2, y2,
          x2, y2
      );
    }

    Path fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}