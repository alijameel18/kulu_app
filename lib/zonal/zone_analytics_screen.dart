import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ZoneAnalyticsScreen extends StatefulWidget {
  const ZoneAnalyticsScreen({Key? key}) : super(key: key);

  @override
  _ZoneAnalyticsScreenState createState() => _ZoneAnalyticsScreenState();
}

class _ZoneAnalyticsScreenState extends State<ZoneAnalyticsScreen> {
  // Filter State
  String _selectedTimeRange = 'This Month';
  final List<String> _timeRanges = ['This Week', 'This Month', 'Last Quarter', 'Year to Date'];

  // Mock Data
  final List<Map<String, dynamic>> _districtPerformance = [
    {'name': 'Jaipur', 'disbursed': 12.5, 'collected': 10.2},
    {'name': 'Kota', 'disbursed': 8.0, 'collected': 7.8},
    {'name': 'Udaipur', 'disbursed': 6.5, 'collected': 3.5}, // Critical Gap
    {'name': 'Ajmer', 'disbursed': 5.0, 'collected': 4.8},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD), // Cool Grey/White
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        leading: Container(
          margin: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B), size: 18),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          "Zone Analytics",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF1E293B),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedTimeRange,
                icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: Color(0xFF64748B)),
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                onChanged: (String? newValue) {
                  setState(() => _selectedTimeRange = newValue!);
                },
                items: _timeRanges.map((String value) {
                  return DropdownMenuItem<String>(value: value, child: Text(value));
                }).toList(),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // 1. HERO METRICS (Gradient Card + White Card)
            Row(
              children: [
                Expanded(
                  child: _buildGradientMetricCard(
                    "Total Disbursed",
                    "₹ 4.2 Cr",
                    Icons.trending_up,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildWhiteMetricCard(
                    "Active Loans",
                    "1,240",
                    Icons.people_outline,
                    const Color(0xFF6366F1),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // 2. PERFORMANCE CHART SECTION
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Recovery vs Disbursement", style: _headerStyle()),
                Text("In Lakhs", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.black)),
              ],
            ),
            const SizedBox(height: 20),

            Container(
              height: 320,
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
              decoration: _cardDecoration(),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 14,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 4,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.shade100,
                      strokeWidth: 1,
                      dashArray: [5, 5],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), // Clean look
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 10.0),
                            child: Text(
                              _districtPerformance[value.toInt()]['name'],
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: _districtPerformance.asMap().entries.map((entry) {
                    int index = entry.key;
                    Map data = entry.value;
                    // Logic: Orange bar if gap > 25%
                    double gap = data['disbursed'] - data['collected'];
                    Color recoveryColor = gap > 2.5 ? const Color(0xFFFF8A65) : const Color(0xFF0EA5E9);

                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: data['disbursed'],
                          color: const Color(0xFF1E1B4B), // Dark Navy
                          width: 14,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                        BarChartRodData(
                          toY: data['collected'],
                          color: recoveryColor,
                          width: 14,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // 3. PORTFOLIO MIX (DONUT CHART)
            Text("Portfolio Mix", style: _headerStyle()),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: _cardDecoration(),
              child: Row(
                children: [
                  SizedBox(
                    height: 140,
                    width: 140,
                    child: Stack(
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 50,
                            sections: [
                              _buildPieSection(const Color(0xFF4338CA), 40),
                              _buildPieSection(const Color(0xFF0EA5E9), 30),
                              _buildPieSection(const Color(0xFFF59E0B), 20),
                              _buildPieSection(const Color(0xFF10B981), 10),
                            ],
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text("100%", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18)),
                              Text("Total", style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(width: 32),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLegendRow(const Color(0xFF4338CA), "Business", "40%"),
                        const SizedBox(height: 12),
                        _buildLegendRow(const Color(0xFF0EA5E9), "Personal", "30%"),
                        const SizedBox(height: 12),
                        _buildLegendRow(const Color(0xFFF59E0B), "Agri", "20%"),
                        const SizedBox(height: 12),
                        _buildLegendRow(const Color(0xFF10B981), "Education", "10%"),
                      ],
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 32),

            // 4. RISK ALERT
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2), // Very Light Red
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFECDD3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.priority_high_rounded, color: Color(0xFFE11D48)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Attention Needed", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF9F1239))),
                        const SizedBox(height: 4),
                        Text("Udaipur District recovery dropped by 15%", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFFBE123C))),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(backgroundColor: Colors.white),
                    child: Text("Details", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFFE11D48))),
                  )
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  TextStyle _headerStyle() => GoogleFonts.plusJakartaSans(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF1E293B)
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(24),
    boxShadow: [
      BoxShadow(color: const Color(0xFF4338CA).withOpacity(0.05), blurRadius: 24, offset: const Offset(0, 8)),
    ],
  );

  PieChartSectionData _buildPieSection(Color color, double val) {
    return PieChartSectionData(
      color: color, value: val, title: '', radius: 18,
    );
  }

  Widget _buildLegendRow(Color color, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: const Color(0xFF64748B), fontWeight: FontWeight.w500)),
          ],
        ),
        Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
      ],
    );
  }

  Widget _buildGradientMetricCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: const Color(0xFF4338CA).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 16),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildWhiteMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B))),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF64748B))),
        ],
      ),
    );
  }
}