import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RepaymentReportScreen extends StatefulWidget {
  const RepaymentReportScreen({Key? key}) : super(key: key);

  @override
  _RepaymentReportScreenState createState() => _RepaymentReportScreenState();
}

class _RepaymentReportScreenState extends State<RepaymentReportScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Filter State
  String _selectedRisk = 'All';

  // Mock Data: Overdue Borrowers
  final List<Map<String, dynamic>> _overdueList = [
    {
      'name': 'Ramesh Gupta',
      'district': 'Jaipur District',
      'amount': '₹ 12,500',
      'days_overdue': 45,
      'risk': 'High',
      'dm_name': 'Rahul K.',
      'image': 'https://i.pravatar.cc/150?img=11',
    },
    {
      'name': 'Sita Devi',
      'district': 'Udaipur District',
      'amount': '₹ 4,200',
      'days_overdue': 12,
      'risk': 'Moderate',
      'dm_name': 'Priya S.',
      'image': 'https://i.pravatar.cc/150?img=5',
    },
    {
      'name': 'Vikram Singh',
      'district': 'Kota District',
      'amount': '₹ 28,000',
      'days_overdue': 62,
      'risk': 'High',
      'dm_name': 'Amit V.',
      'image': 'https://i.pravatar.cc/150?img=3',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Recovery Monitor",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF1E293B),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4338CA),
          unselectedLabelColor: Colors.grey,
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          indicatorColor: const Color(0xFF4338CA),
          indicatorSize: TabBarIndicatorSize.label,
          tabs: const [
            Tab(text: "Overdue List"),
            Tab(text: "Collection Stats"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: OVERDUE LIST
          _buildOverdueTab(),

          // TAB 2: COLLECTION STATS (Placeholder for charts)
          Center(child: Text("Collection Analytics Charts", style: GoogleFonts.plusJakartaSans(color: Colors.grey))),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4338CA),
        icon: const Icon(Icons.download_rounded, color: Colors.white),
        label: const Text("Export Report", style: TextStyle(color: Colors.white)),
        onPressed: () {},
      ),
    );
  }

  Widget _buildOverdueTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. SUMMARY CARDS
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  "Total Overdue",
                  "₹ 8.4 Lakhs",
                  const Color(0xFFEF4444), // Red
                  const Color(0xFFFEE2E2),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildSummaryCard(
                  "Total Defaulters",
                  "142",
                  const Color(0xFFF59E0B), // Orange
                  const Color(0xFFFEF3C7),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 2. FILTERS
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip("All", true),
                _buildFilterChip("High Risk (>30 Days)", false),
                _buildFilterChip("Moderate (1-30 Days)", false),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. LIST HEADER
          Text(
            "Priority Action Required",
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF64748B),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),

          // 4. LIST ITEMS
          ListView.builder(
            itemCount: _overdueList.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return _buildOverdueCard(_overdueList[index]);
            },
          ),

          const SizedBox(height: 60), // Space for FAB
        ],
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildSummaryCard(String title, String value, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      child: FilterChip(
        label: Text(label),
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : const Color(0xFF64748B),
        ),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF1E293B), // Dark Navy
        selected: isSelected,
        onSelected: (bool value) {},
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey.shade300),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  Widget _buildOverdueCard(Map<String, dynamic> data) {
    bool isHighRisk = data['risk'] == 'High';
    Color riskColor = isHighRisk ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);
    Color riskBg = isHighRisk ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                CircleAvatar(
                  radius: 24,
                  backgroundImage: NetworkImage(data['image']),
                  backgroundColor: Colors.grey.shade200,
                ),
                const SizedBox(width: 16),

                // Name & Location
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'],
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            data['district'],
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Amount
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      data['amount'],
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: riskBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "${data['days_overdue']} Days Late",
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: riskColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Divider
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Action Footer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      "Assigned DM: ",
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      data['dm_name'],
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B)
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildActionIcon(Icons.message_outlined, Colors.blue),
                    const SizedBox(width: 12),
                    _buildActionIcon(Icons.phone_outlined, Colors.green),
                    const SizedBox(width: 12),
                    _buildActionIcon(Icons.warning_amber_rounded, Colors.red),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildActionIcon(IconData icon, Color color) {
    return Container(
      height: 32,
      width: 32,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}