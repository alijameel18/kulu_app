import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class RecoveryReportScreen extends StatefulWidget {
  const RecoveryReportScreen({super.key});

  @override
  State<RecoveryReportScreen> createState() => _RecoveryReportScreenState();
}

class _RecoveryReportScreenState extends State<RecoveryReportScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  // Currency Formatter Helper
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
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text("Recovery & Performance", style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade300)
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text("This Month", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
              ],
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // 1. KPI CARDS & CHART (Fetched from Analytics Collection)
            StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('analytics').doc('recovery_stats').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
                  }

                  // Default / Fallback Data
                  double efficiency = 0;
                  double overdue = 0;
                  List<double> trendPoints = [0.2, 0.4, 0.6, 0.8]; // Mock default

                  if (snapshot.hasData && snapshot.data!.exists) {
                    var data = snapshot.data!.data() as Map<String, dynamic>;
                    efficiency = (data['collectionEfficiency'] ?? 0).toDouble();
                    overdue = (data['totalOverdue'] ?? 0).toDouble();
                    trendPoints = List<double>.from(data['trend'] ?? [0.2, 0.4, 0.5, 0.6]);
                  }

                  return Column(
                    children: [
                      // KPI Row
                      Row(
                        children: [
                          _buildKPICard("Collection Efficiency", "$efficiency%", "+2.4%", Colors.green, true),
                          const SizedBox(width: 16),
                          _buildKPICard("Overdue (NPA)", formatCurrency(overdue), "-0.8%", Colors.red, false),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Chart Section
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("Recovery Trend", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                                Row(
                                  children: [
                                    _buildLegendDot(const Color(0xFF0F172A), "Actual"),
                                    const SizedBox(width: 12),
                                    _buildLegendDot(Colors.grey.shade300, "Target"),
                                  ],
                                )
                              ],
                            ),
                            const SizedBox(height: 30),
                            SizedBox(
                              height: 180,
                              width: double.infinity,
                              child: CustomPaint(painter: RecoveryChartPainter(dataPoints: trendPoints)),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: ["Week 1", "Week 2", "Week 3", "Week 4"].map((e) =>
                                  Text(e, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey))
                              ).toList(),
                            )
                          ],
                        ),
                      ),
                    ],
                  );
                }
            ),

            const SizedBox(height: 30),

            // 3. TABS CONTAINER
            Container(
              height: 50,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200)
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(8),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey,
                labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                tabs: const [
                  Tab(text: "Zone Performance"),
                  Tab(text: "Critical Branches"),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 4. LIST VIEWS
            SizedBox(
              height: 400,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildZoneList(),
                  _buildBranchList(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: (){},
        backgroundColor: const Color(0xFF0F172A),
        icon: const Icon(Icons.download, color: Colors.white),
        label: Text("Export Report", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📋 DYNAMIC LISTS
  // ---------------------------------------------------------------------------

  Widget _buildZoneList() {
    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('zones').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          var docs = snapshot.data!.docs;
          if(docs.isEmpty) return const Center(child: Text("No Zone Data"));

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;

              double disbursed = (data['totalDisbursed'] ?? 1).toDouble();
              double recovered = (data['totalRecovered'] ?? 0).toDouble();
              double progress = disbursed == 0 ? 0 : (recovered / disbursed);

              String status = progress > 0.8 ? "Excellent" : (progress > 0.5 ? "Average" : "Critical");

              return _buildPerformanceRow(
                  data['name'] ?? 'Zone',
                  "${formatCurrency(recovered)} / ${formatCurrency(disbursed)}",
                  progress,
                  status
              );
            },
          );
        }
    );
  }

  Widget _buildBranchList() {
    return StreamBuilder<QuerySnapshot>(
      // Filter branches where status is Critical or Overdue > threshold
        stream: FirebaseFirestore.instance.collection('branches').where('status', isEqualTo: 'Critical').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          var docs = snapshot.data!.docs;
          if(docs.isEmpty) {
            return Center(child: Text("No Critical Branches found", style: GoogleFonts.inter(color: Colors.green)));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              double overdue = (data['totalOverdue'] ?? 0).toDouble();

              return _buildPerformanceRow(
                  data['name'] ?? 'Branch',
                  "${formatCurrency(overdue)} Overdue",
                  0.3, // Low progress bar for critical branches
                  "Critical"
              );
            },
          );
        }
    );
  }

  // ---------------------------------------------------------------------------
  // 🎨 WIDGET HELPERS
  // ---------------------------------------------------------------------------

  Widget _buildKPICard(String title, String value, String change, Color trendColor, bool isPositive) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)
            ),
            const SizedBox(height: 8),
            Text(value, style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: trendColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                  child: Row(
                    children: [
                      Icon(isPositive ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: trendColor),
                      const SizedBox(width: 4),
                      Text(change, style: GoogleFonts.inter(color: trendColor, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                      "vs last month",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 11)
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceRow(String name, String value, double progress, String status) {
    Color statusColor;
    if (progress >= 0.9) statusColor = Colors.green;
    else if (progress >= 0.7) statusColor = Colors.blue;
    else if (progress >= 0.5) statusColor = Colors.orange;
    else statusColor = Colors.red;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
              Text(status, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation(statusColor),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text("${(progress * 100).toInt()}%", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(value, style: GoogleFonts.inter(fontSize: 11, color: Colors.grey)),
          )
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 📉 CUSTOM CHART PAINTER (DYNAMIC)
// ---------------------------------------------------------------------------
class RecoveryChartPainter extends CustomPainter {
  final List<double> dataPoints;
  RecoveryChartPainter({this.dataPoints = const [0.2, 0.4, 0.6, 0.8]});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Grid Lines
    Paint gridPaint = Paint()..color = Colors.grey.shade200..strokeWidth = 1;
    double stepY = size.height / 4;
    for(int i=0; i<=4; i++) {
      canvas.drawLine(Offset(0, stepY * i), Offset(size.width, stepY * i), gridPaint);
    }

    // 2. The Line Graph
    Paint linePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (dataPoints.isEmpty) return;

    Path path = Path();
    double stepX = size.width / (dataPoints.length - 1);

    // Map 0.0-1.0 data points to height (inverted because y=0 is top)
    path.moveTo(0, size.height * (1 - dataPoints[0]));

    for (int i = 0; i < dataPoints.length - 1; i++) {
      double x1 = i * stepX;
      double y1 = size.height * (1 - dataPoints[i]);
      double x2 = (i + 1) * stepX;
      double y2 = size.height * (1 - dataPoints[i+1]);

      // Cubic Bezier for smooth curve
      path.cubicTo(
          x1 + stepX / 2, y1,
          x1 + stepX / 2, y2,
          x2, y2
      );
    }

    // 3. Shadow under line
    Path fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFF0F172A).withOpacity(0.2), const Color(0xFF0F172A).withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}