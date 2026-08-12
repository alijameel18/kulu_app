import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class LoanDisbursementScreen extends StatefulWidget {
  const LoanDisbursementScreen({super.key});

  @override
  State<LoanDisbursementScreen> createState() => _LoanDisbursementScreenState();
}

class _LoanDisbursementScreenState extends State<LoanDisbursementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final NumberFormat _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF1E1B4B)),
        centerTitle: true,
        title: Text("Disbursement Analysis",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E1B4B), fontWeight: FontWeight.bold, fontSize: 18)
        ),
        actions: [
          IconButton(onPressed: (){}, icon: const Icon(Icons.download_rounded, color: Color(0xFF4338CA))),
        ],
      ),
      // 🔥 FETCH DATA FROM FIRESTORE
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('loans')
            .where('status', isEqualTo: 'disbursed') // Only fetch disbursed loans
            .orderBy('disbursedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF4338CA)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No Disbursement Data Found"));
          }

          final docs = snapshot.data!.docs;

          // 🧮 CALCULATE AGGREGATE DATA
          double totalDisbursed = 0;
          Map<String, double> zoneData = {};
          Map<String, double> productData = {};

          for (var doc in docs) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            double amount = (data['amount'] ?? 0).toDouble();
            String zone = data['zone'] ?? 'Unknown';
            String product = data['productType'] ?? 'General';

            totalDisbursed += amount;

            // Group by Zone
            zoneData[zone] = (zoneData[zone] ?? 0) + amount;

            // Group by Product
            productData[product] = (productData[product] ?? 0) + amount;
          }

          // Format Total (e.g. 1.2 Cr)
          String formattedTotal = totalDisbursed > 10000000
              ? "₹ ${(totalDisbursed / 10000000).toStringAsFixed(2)} Cr"
              : _currencyFormat.format(totalDisbursed);

          return SingleChildScrollView(
            child: Column(
              children: [
                // 1. ANALYTICS HEADER
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
                    boxShadow: [BoxShadow(color: const Color(0xFF4338CA).withOpacity(0.08), blurRadius: 20, offset: const Offset(0, 10))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Total Disbursed (YTD)", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(formattedTotal, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E1B4B), fontSize: 32, fontWeight: FontWeight.w800)),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              children: [
                                const Icon(Icons.trending_up, color: Colors.green, size: 16),
                                const SizedBox(width: 4),
                                Text("+Live", style: GoogleFonts.plusJakartaSans(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 30),

                      SizedBox(
                        height: 150,
                        width: double.infinity,
                        child: CustomPaint(painter: DisbursementChartPainter()),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 2. TABS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: const Color(0xFF4338CA),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey,
                      labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
                      tabs: const [
                        Tab(text: "By Zone"),
                        Tab(text: "Products"),
                        Tab(text: "Recent"),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 3. DYNAMIC CONTENT
                SizedBox(
                  height: 400,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildZoneView(zoneData, totalDisbursed),
                      _buildProductView(productData, totalDisbursed),
                      _buildRecentView(docs),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🌍 TAB 1: BY ZONE (Dynamic)
  // ---------------------------------------------------------------------------
  Widget _buildZoneView(Map<String, double> zoneData, double total) {
    if (zoneData.isEmpty) return const Center(child: Text("No Zone Data"));

    // Sort by amount descending
    var sortedEntries = zoneData.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // Color palette cycler
    List<Color> colors = [Colors.blue, Colors.purple, Colors.orange, Colors.red, Colors.teal];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: sortedEntries.length,
      itemBuilder: (context, index) {
        String zoneName = sortedEntries[index].key;
        double amount = sortedEntries[index].value;
        double progress = total == 0 ? 0 : (amount / total);

        String displayAmount = amount > 10000000
            ? "₹ ${(amount / 10000000).toStringAsFixed(2)} Cr"
            : _currencyFormat.format(amount);

        return _buildStatRow(zoneName, displayAmount, progress, colors[index % colors.length]);
      },
    );
  }

  Widget _buildStatRow(String label, String value, double progress, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFF334155))),
              Text(value, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF1E1B4B))),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📦 TAB 2: BY PRODUCT (Dynamic)
  // ---------------------------------------------------------------------------
  Widget _buildProductView(Map<String, double> productData, double total) {
    if (productData.isEmpty) return const Center(child: Text("No Product Data"));

    // Sort by amount descending
    var sortedEntries = productData.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.1,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemCount: sortedEntries.length,
      itemBuilder: (context, index) {
        String title = sortedEntries[index].key;
        double amount = sortedEntries[index].value;
        String displayAmount = amount > 10000000
            ? "₹ ${(amount / 10000000).toStringAsFixed(1)} Cr"
            : _currencyFormat.format(amount);

        String share = total == 0 ? "0%" : "${((amount / total) * 100).toStringAsFixed(1)}%";

        IconData icon = Icons.monetization_on;
        if(title.contains("Agri")) icon = Icons.agriculture;
        if(title.contains("SME")) icon = Icons.store;
        if(title.contains("Edu")) icon = Icons.school;

        return _buildProductCard(title, displayAmount, "$share Share", icon, Colors.indigo);
      },
    );
  }

  Widget _buildProductCard(String title, String value, String share, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1E1B4B))),
          Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(share, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🕒 TAB 3: RECENT TRANSACTIONS (Dynamic)
  // ---------------------------------------------------------------------------
  Widget _buildRecentView(List<QueryDocumentSnapshot> docs) {
    // Limit to recent 10 transactions
    int count = docs.length > 10 ? 10 : docs.length;

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: count,
      itemBuilder: (ctx, i) {
        var data = docs[i].data() as Map<String, dynamic>;

        // Safety checks for fields
        String amount = _currencyFormat.format(data['amount'] ?? 0);
        String zone = data['zone'] ?? "Unknown Zone";
        String branch = data['branchName'] ?? "Head Office";
        // Formatting timestamp to something simpler
        // Timestamp ts = data['disbursedAt'] ?? Timestamp.now();
        // String date = DateFormat('dd MMM').format(ts.toDate());

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Row(
            children: [
              Container(
                height: 45, width: 45,
                decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.arrow_outward_rounded, color: Color(0xFF4338CA)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Ref: ...${docs[i].id.substring(0,6)}", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF1E1B4B))),
                    Text("$zone • $branch", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              Text(amount, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 📈 CUSTOM CHART PAINTER (Kept Visual as requested)
// ---------------------------------------------------------------------------
class DisbursementChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Gradient Fill Area
    Path path = Path();
    path.moveTo(0, size.height);

    // Points relative to width/height
    var points = [
      Offset(0, size.height),
      Offset(size.width * 0.2, size.height * 0.6),
      Offset(size.width * 0.4, size.height * 0.7),
      Offset(size.width * 0.6, size.height * 0.3),
      Offset(size.width * 0.8, size.height * 0.4),
      Offset(size.width, size.height * 0.1),
      Offset(size.width, size.height),
    ];

    // Smooth Curve Logic
    path.lineTo(points[1].dx, points[1].dy);
    path.quadraticBezierTo(points[2].dx - 20, points[2].dy + 20, points[2].dx, points[2].dy);
    path.quadraticBezierTo(points[3].dx - 20, points[3].dy + 20, points[3].dx, points[3].dy);
    path.quadraticBezierTo(points[4].dx - 20, points[4].dy + 20, points[4].dx, points[4].dy);
    path.lineTo(points[5].dx, points[5].dy);
    path.lineTo(size.width, size.height);
    path.close();

    Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFF4338CA).withOpacity(0.3), Colors.white.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);

    // 2. Draw Stroke Line
    Paint strokePaint = Paint()
      ..color = const Color(0xFF4338CA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    Path linePath = Path();
    linePath.moveTo(points[0].dx, points[0].dy);
    linePath.lineTo(points[1].dx, points[1].dy);
    linePath.quadraticBezierTo(points[2].dx - 20, points[2].dy + 20, points[2].dx, points[2].dy);
    linePath.quadraticBezierTo(points[3].dx - 20, points[3].dy + 20, points[3].dx, points[3].dy);
    linePath.quadraticBezierTo(points[4].dx - 20, points[4].dy + 20, points[4].dx, points[4].dy);
    linePath.lineTo(points[5].dx, points[5].dy);

    canvas.drawPath(linePath, strokePaint);

    // 3. Draw Dots
    Paint dotPaint = Paint()..color = const Color(0xFF1E1B4B);
    for (int i = 1; i < 6; i++) {
      canvas.drawCircle(points[i], 4, dotPaint);
      canvas.drawCircle(points[i], 2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}