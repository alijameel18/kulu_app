import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class ZonalPerformanceScreen extends StatefulWidget {
  const ZonalPerformanceScreen({super.key});

  @override
  State<ZonalPerformanceScreen> createState() => _ZonalPerformanceScreenState();
}

class _ZonalPerformanceScreenState extends State<ZonalPerformanceScreen> {
  int _selectedPeriod = 0;
  final List<String> _periods = ["This Month", "Last Quarter", "YTD"];

  String formatCurrency(num amount) {
    if (amount >= 10000000) return "₹ ${(amount / 10000000).toStringAsFixed(2)} Cr";
    if (amount >= 100000) return "₹ ${(amount / 100000).toStringAsFixed(2)} L";
    return NumberFormat.currency(locale: "en_IN", symbol: "₹ ").format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Zonal Performance",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)
        ),
        actions: [
          IconButton(onPressed: (){}, icon: const Icon(Icons.share_outlined, color: Colors.black54)),
        ],
      ),
      // 🔥 DYNAMIC DATA STREAM
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('zones').snapshots(),
        builder: (context, snapshot) {
          // 1. Loading State
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
          }

          // 2. Empty State
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("No Zones Found", style: GoogleFonts.plusJakartaSans(color: Colors.grey)));
          }

          // 3. Data Processing
          var rawDocs = snapshot.data!.docs;
          List<Map<String, dynamic>> zoneList = [];

          for (var doc in rawDocs) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

            // Safe Parsing
            double given = (data['totalDisbursed'] ?? 0).toDouble();
            double collected = (data['totalRecovered'] ?? 0).toDouble();

            // Calculate Efficiency
            double efficiency = given == 0 ? 0.0 : (collected / given);
            if (efficiency > 1.0) efficiency = 1.0; // Cap at 100%

            zoneList.add({
              'name': data['name'] ?? 'Unknown Zone',
              'manager': data['managerName'] ?? 'Unassigned',
              'collection': collected,
              'efficiency': efficiency,
              'code': data['code'] ?? 'ZN',
            });
          }

          // 4. Sort by Efficiency (Highest First) to determine Rank
          zoneList.sort((a, b) => (b['efficiency'] as double).compareTo(a['efficiency'] as double));

          // 5. Prepare Chart Data (Top 4 for visual podium)
          // We map the sorted list to visual positions:
          // Rank 1 -> Visual Pos 1 (Center Left - Tallest)
          // Rank 2 -> Visual Pos 0 (Left)
          // Rank 3 -> Visual Pos 2 (Center Right)
          // Rank 4 -> Visual Pos 3 (Right)

          List<Map<String, dynamic>> chartData = List.filled(4, {'efficiency': 0.0, 'name': '-'});

          if (zoneList.isNotEmpty) chartData[1] = zoneList[0]; // Winner
          if (zoneList.length > 1) chartData[0] = zoneList[1]; // 2nd
          if (zoneList.length > 2) chartData[2] = zoneList[2]; // 3rd
          if (zoneList.length > 3) chartData[3] = zoneList[3]; // 4th

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FILTER TABS
                Container(
                  height: 45,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: List.generate(_periods.length, (index) {
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedPeriod = index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: _selectedPeriod == index ? const Color(0xFF0F172A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                _periods[index],
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedPeriod == index ? Colors.white : Colors.grey,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 24),

                // DYNAMIC CHART CARD
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Column(
                    children: [
                      Text("Collection Efficiency Leaderboard", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
                      const SizedBox(height: 30),
                      SizedBox(
                        height: 180,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: ZonalChartPainter(
                              values: chartData.map((e) => (e['efficiency'] as double)).toList()
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Labels Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(4, (index) {
                          var item = chartData[index];
                          bool isWinner = index == 1; // Visual Pos 1 is Rank 1
                          return _buildChartLabel(
                              item['name'].split(' ')[0], // First word only
                              "${((item['efficiency'] as double) * 100).toInt()}%",
                              isWinner ? const Color(0xFF0F172A) : Colors.grey
                          );
                        }),
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // DYNAMIC LIST
                Text("Zone Breakdown", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                const SizedBox(height: 16),

                // Map Sorted Data to Cards
                ...zoneList.asMap().entries.map((entry) {
                  int rank = entry.key + 1;
                  var zone = entry.value;
                  return _buildZoneCard(
                      rank: rank,
                      name: zone['name'],
                      manager: zone['manager'],
                      collection: formatCurrency(zone['collection']),
                      efficiency: zone['efficiency'],
                      trend: rank == 1 ? "+5%" : (rank == zoneList.length ? "-2%" : "+1%"), // Mock trend logic
                      isUp: rank != zoneList.length
                  );
                }),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildChartLabel(String name, String pct, Color color) {
    return SizedBox(
      width: 50,
      child: Column(
        children: [
          Text(pct, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          Text(name, overflow: TextOverflow.ellipsis, style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildZoneCard({
    required int rank,
    required String name,
    required String manager,
    required String collection,
    required double efficiency,
    required String trend,
    required bool isUp
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 5, offset: const Offset(0, 2))],
        border: Border.all(color: rank == 1 ? const Color(0xFF0F172A) : Colors.transparent, width: 1.5),
      ),
      child: Row(
        children: [
          // Rank Badge
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: rank == 1 ? const Color(0xFFFEF3C7) : const Color(0xFFF1F5F9), // Gold for #1
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                  "#$rank",
                  style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      color: rank == 1 ? const Color(0xFFD97706) : Colors.grey
                  )
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFF0F172A))),
                Text("Mgr: $manager", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 8),
                Text(collection, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16, color: const Color(0xFF0F172A))),
              ],
            ),
          ),

          // Right Side Stats
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 45, width: 45,
                    child: CircularProgressIndicator(
                      value: efficiency,
                      backgroundColor: const Color(0xFFF1F5F9),
                      valueColor: AlwaysStoppedAnimation(
                          efficiency > 0.8 ? const Color(0xFF10B981) : (efficiency > 0.6 ? Colors.orange : Colors.red)
                      ),
                      strokeWidth: 4,
                    ),
                  ),
                  Text("${(efficiency*100).toInt()}%", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: isUp ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(4)
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isUp ? Icons.arrow_upward : Icons.arrow_downward, size: 10, color: isUp ? Colors.green : Colors.red),
                    const SizedBox(width: 2),
                    Text(trend, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: isUp ? Colors.green : Colors.red)),
                  ],
                ),
              )
            ],
          )
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 🎨 CUSTOM PAINTER: DYNAMIC BAR CHART
// ---------------------------------------------------------------------------
class ZonalChartPainter extends CustomPainter {
  final List<double> values;
  ZonalChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / 9; // Space for 4 bars + spacing

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 4; i++) {
      double efficiency = i < values.length ? values[i] : 0.0;

      // Visual Pos 1 is the Winner (Index 1 in visual array)
      bool isWinner = i == 1;

      paint.color = isWinner ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0);

      if (isWinner) {
        paint.shader = const LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF334155)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter
        ).createShader(Rect.fromLTWH(0, 0, barWidth, size.height));
      } else {
        paint.shader = null;
      }

      // X Position logic:
      double x = (i * 2 * barWidth) + barWidth;

      // Scale height
      double barHeight = (size.height * efficiency);
      if(barHeight < 10) barHeight = 10; // Min height

      RRect bar = RRect.fromRectAndCorners(
          Rect.fromLTWH(x, size.height - barHeight, barWidth, barHeight),
          topLeft: const Radius.circular(8),
          topRight: const Radius.circular(8)
      );
      canvas.drawRRect(bar, paint);

      // Draw Crown icon for winner
      if (isWinner) {
        canvas.drawCircle(Offset(x + barWidth/2, size.height - barHeight - 15), 4, Paint()..color = const Color(0xFFD97706));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}