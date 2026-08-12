import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

// ✅ Imports for navigation
import '../View/login_page.dart';
import 'create_zm_screen.dart';
import 'assign_zone_screen.dart';
import 'recovery_report_screen.dart';
import 'total_staff_screen.dart';
import 'npa_report_screen.dart';

class CEODashboard extends StatefulWidget {
  const CEODashboard({super.key});

  @override
  State<CEODashboard> createState() => _CEODashboardState();
}

class _CEODashboardState extends State<CEODashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Currency Formatter
  final NumberFormat _currencyFormat = NumberFormat.currency(
      locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  // Logout Logic
  Future<void> _handleLogout() async {
    await _auth.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning";
    if (hour < 17) return "Good Afternoon";
    return "Good Evening";
  }

  @override
  Widget build(BuildContext context) {
    final User? user = _auth.currentUser;

    // Safety check for login
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: _buildAppBar(user),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. DYNAMIC USER HEADER (Fixes "Loading..." issue)
            _buildDynamicUserHeader(user),

            const SizedBox(height: 24),

            // 2. AGGREGATED ANALYTICS (Disbursement, Recovery, Zones, Staff)
            _buildDashboardAnalytics(),

            const SizedBox(height: 30),

            // 3. ACTION BUTTON
            _buildOnboardButton(),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. DYNAMIC USER HEADER
  // ---------------------------------------------------------------------------
  Widget _buildDynamicUserHeader(User user) {
    return StreamBuilder<QuerySnapshot>(
      // Query Firestore for the user's details using their email
      stream: _db
          .collection('users')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        String name = user.displayName ?? "CEO";
        String id = user.uid.substring(0, 6).toUpperCase();
        String role = "CEO";

        // If Firestore has data, use it
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          var data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
          name = data['name'] ?? name;
          // Use document ID or a specific field for display ID
          id = data['uid'] != null
              ? data['uid'].toString().substring(0, 6).toUpperCase()
              : snapshot.data!.docs.first.id.substring(0, 6).toUpperCase();
          role = data['role'] ?? "CEO";
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 4))
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFF0F172A),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : "C",
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_getGreeting(),
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12, color: Colors.grey)),
                    Text(name,
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A))),
                    Text("ID: $id",
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(role,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A))),
              )
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 2. DASHBOARD ANALYTICS (Aggregation Logic)
  // ---------------------------------------------------------------------------
  Widget _buildDashboardAnalytics() {
    // We nest streams to get data from multiple collections simultaneously
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('zones').snapshots(),
      builder: (context, zoneSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: _db.collection('users').where('role', isNotEqualTo: 'Member').snapshots(),
          builder: (context, staffSnap) {
            return StreamBuilder<QuerySnapshot>(
              stream: _db.collection('loans').snapshots(),
              builder: (context, loanSnap) {

                // --- CALCULATION LOGIC ---
                int zoneCount = zoneSnap.hasData ? zoneSnap.data!.docs.length : 0;
                int staffCount = staffSnap.hasData ? staffSnap.data!.docs.length : 0;

                double totalDisbursed = 0;
                double totalRecovered = 0;
                int overdueLoans = 0;
                int totalLoanCount = 0;

                if (loanSnap.hasData) {
                  totalLoanCount = loanSnap.data!.docs.length;
                  for (var doc in loanSnap.data!.docs) {
                    var data = doc.data() as Map<String, dynamic>;
                    // Robust parsing to handle String or Number fields
                    double amount = double.tryParse(data['amount'].toString()) ?? 0;
                    double recovered = double.tryParse(data['recoveredAmount'].toString()) ?? 0;

                    totalDisbursed += amount;
                    totalRecovered += recovered;

                    // NPA Check
                    bool isOverdue = false;
                    if (data['status'] == 'overdue') isOverdue = true;
                    // Example: check days overdue if field exists
                    if (data['daysOverdue'] != null) {
                      int days = int.tryParse(data['daysOverdue'].toString()) ?? 0;
                      if (days > 90) isOverdue = true;
                    }
                    if (isOverdue) overdueLoans++;
                  }
                }

                double recoveryRate = totalDisbursed == 0
                    ? 0.0
                    : (totalRecovered / totalDisbursed) * 100;

                double npaRate = totalLoanCount == 0
                    ? 0.0
                    : (overdueLoans / totalLoanCount) * 100;

                return Column(
                  children: [
                    // A. HERO CARD
                    _buildHeroCard(totalDisbursed),

                    const SizedBox(height: 24),

                    // B. METRICS GRID
                    Row(
                      children: [
                        _buildMetricTile(
                          title: "Recovery Rate",
                          value: "${recoveryRate.toStringAsFixed(1)}%",
                          subtitle: "+1.5% vs last month",
                          icon: Icons.pie_chart_outline,
                          color: Colors.purple,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecoveryReportScreen())),
                        ),
                        const SizedBox(width: 16),
                        _buildMetricTile(
                          title: "Assignments",
                          value: "$zoneCount Zones",
                          subtitle: "Map Managers",
                          icon: Icons.map_outlined,
                          color: Colors.indigo,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignZoneScreen())),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildMetricTile(
                          title: "Total Staff",
                          value: "$staffCount",
                          subtitle: "Active Personnel",
                          icon: Icons.people_outline,
                          color: Colors.orange,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TotalStaffScreen())),
                        ),
                        const SizedBox(width: 16),
                        _buildMetricTile(
                          title: "NPA / Overdue",
                          value: "${npaRate.toStringAsFixed(1)}%",
                          subtitle: npaRate > 5 ? "Action Needed" : "Stable",
                          icon: Icons.warning_amber_rounded,
                          color: Colors.red,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NpaReportScreen())),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // C. ZONE LIST
                    _buildZoneListHeader(),
                    const SizedBox(height: 16),
                    _buildZoneList(zoneSnap.hasData ? zoneSnap.data!.docs : []),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // UI COMPONENTS
  // ---------------------------------------------------------------------------

  AppBar _buildAppBar(User user) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
        onPressed: _handleLogout,
      ),
      title: Column(
        children: [
          Text("Executive Overview",
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color: Colors.grey,
                  fontWeight: FontWeight.w600)),
          Text("CEO Dashboard",
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        IconButton(
          onPressed: _handleLogout,
          icon: const Icon(Icons.logout, color: Colors.black87),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFF0F172A),
            child: Text(
              user.displayName != null && user.displayName!.isNotEmpty
                  ? user.displayName![0].toUpperCase()
                  : "C",
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        )
      ],
    );
  }

  Widget _buildHeroCard(double amount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF1E293B).withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.analytics_outlined,
                color: Colors.white, size: 24),
          ),
          const SizedBox(height: 20),
          Text("Total Company Disbursement",
              style: GoogleFonts.plusJakartaSans(
                  color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(_currencyFormat.format(amount),
              style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                      color: Colors.greenAccent, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text("Live Analytics",
                  style: GoogleFonts.plusJakartaSans(
                      color: Colors.greenAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: Colors.grey.shade100,
                  blurRadius: 10,
                  offset: const Offset(0, 5))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 12),
              Text(title,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 4),
              Text(value,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A))),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      color: subtitle.contains('Action') ? Colors.red : Colors.green,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildZoneListHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Zone Performance",
            style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A))),
        TextButton(
          onPressed: () {},
          child: Text("View All",
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue)),
        )
      ],
    );
  }

  Widget _buildZoneList(List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Center(
          child: Text("No Zones Found", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
        ),
      );
    }

    // Sort or limit if needed, here taking first 4
    final displayZones = docs.take(4).toList();

    return Column(
      children: displayZones.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        // Calculate dynamic progress
        double target = double.tryParse(data['targetAmount'].toString()) ?? 100000;
        double collected = double.tryParse(data['collectedAmount'].toString()) ?? 0;
        double progress = target > 0 ? (collected / target) : 0;
        if (progress > 1.0) progress = 1.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.map_outlined, size: 20, color: Colors.grey),
                  const SizedBox(width: 12),
                  Text(data['name'] ?? "Zone",
                      style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A))),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.shade100,
                color: Colors.green,
                minHeight: 6,
                borderRadius: BorderRadius.circular(10),
              )
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOnboardButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_add_alt_1_outlined, color: Color(0xFF0F172A)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Onboard Zonal Manager",
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                Text("Appoint new regional head",
                    style: GoogleFonts.plusJakartaSans(
                        color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (context) => const CreateZonalManagerScreen())),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Add ZM", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }
}