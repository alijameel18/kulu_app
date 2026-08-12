import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// ✅ Imports for navigation (Keep your existing imports)
import '../View/login_page.dart';
import 'add_manager_screen.dart';
import 'assign_districts_screen.dart';
import 'create_dm_screen.dart';
import 'package:kulu_app/zonal/repayment_report_screen.dart';
import 'package:kulu_app/zonal/zone_analytics_screen.dart';

class ZonalManagerDashboard extends StatefulWidget {
  const ZonalManagerDashboard({super.key});

  @override
  State<ZonalManagerDashboard> createState() => _ZonalManagerDashboardState();
}

class _ZonalManagerDashboardState extends State<ZonalManagerDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Currency Formatter
  final NumberFormat _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹ ', decimalDigits: 0);

  // User State Variables
  User? currentUser;
  String assignedZoneId = "";

  @override
  void initState() {
    super.initState();
    currentUser = _auth.currentUser;
  }

  // ✅ LOGOUT FUNCTION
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
    // If no user is logged in, show loading or redirect
    if (currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // 1. FETCH USER PROFILE TO GET ASSIGNED ZONE
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('users').where('email', isEqualTo: currentUser!.email).limit(1).snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || userSnapshot.data!.docs.isEmpty) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        var userData = userSnapshot.data!.docs.first.data() as Map<String, dynamic>;
        String userName = userData['name'] ?? currentUser!.displayName ?? "User";
        String empId = userSnapshot.data!.docs.first.id.substring(0, 6).toUpperCase();
        String role = userData['role'] ?? "Zonal Manager";
        // Ensure this field exists in your DB, or default to a known zone for testing
        assignedZoneId = userData['assignedZoneId'] ?? "";
        String zoneName = userData['assignedZoneName'] ?? "Assigned Zone";

        return Scaffold(
          backgroundColor: const Color(0xFFF8F7FF),
          extendBodyBehindAppBar: true,
          appBar: _buildAppBar(zoneName, userName),
          body: Stack(
            children: [
              _buildHeaderBackground(),

              // 2. MAIN CONTENT WITH NESTED STREAMS FOR DATA
              assignedZoneId.isEmpty
                  ? _buildNoZoneState()
                  : _buildDashboardContent(userName, empId, role),
            ],
          ),
          floatingActionButton: _buildFAB(context),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 📊 DASHBOARD DATA LOGIC
  // ---------------------------------------------------------------------------
  Widget _buildDashboardContent(String userName, String empId, String role) {
    // Stream 1: Fetch Loans for this Zone
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('loans').where('zoneId', isEqualTo: assignedZoneId).snapshots(),
      builder: (context, loanSnap) {

        // Stream 2: Fetch Districts in this Zone
        return StreamBuilder<QuerySnapshot>(
          stream: _db.collection('districts').where('zoneId', isEqualTo: assignedZoneId).snapshots(),
          builder: (context, districtSnap) {

            // Stream 3: Fetch Active DMs in this Zone
            return StreamBuilder<QuerySnapshot>(
              stream: _db.collection('users')
                  .where('role', isEqualTo: 'District Manager')
                  .where('assignedZoneId', isEqualTo: assignedZoneId)
                  .snapshots(),
              builder: (context, dmSnap) {

                // --- CALCULATION LOGIC ---
                double totalDisbursed = 0;
                double totalRecovered = 0;

                if (loanSnap.hasData) {
                  for (var doc in loanSnap.data!.docs) {
                    var data = doc.data() as Map<String, dynamic>;
                    totalDisbursed += double.tryParse(data['amount'].toString()) ?? 0;
                    totalRecovered += double.tryParse(data['recoveredAmount'].toString()) ?? 0;
                  }
                }

                double pendingAmount = totalDisbursed - totalRecovered;
                if (pendingAmount < 0) pendingAmount = 0;

                double recoveryPercentage = totalDisbursed == 0 ? 0 : (totalRecovered / totalDisbursed) * 100;

                int activeDMs = dmSnap.hasData ? dmSnap.data!.docs.length : 0;

                // --- UI RENDERING ---
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 120, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // USER INFO
                      _buildUserInfoCard(userName, empId, role),
                      const SizedBox(height: 20),

                      // FINANCIAL HERO CARD
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4338CA).withOpacity(0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            )
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Total Recovery", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 6),
                                      Text(_currencyFormat.format(totalRecovered),
                                          style: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E1B4B), fontSize: 28, fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(12)),
                                  child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF4338CA), size: 28),
                                )
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            const SizedBox(height: 15),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildMiniStat("Target", "${recoveryPercentage.toStringAsFixed(1)}%", Colors.green),
                                _buildMiniStat("Pending", compactCurrency(pendingAmount), Colors.orange),
                                _buildMiniStat("Active", "$activeDMs DMs", Colors.blue),
                              ],
                            )
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      // QUICK ACTIONS
                      Text("Quick Actions", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildActionBtn(context, Icons.person_add_rounded, "Add DM", const Color(0xFF4338CA)),
                          _buildActionBtn(context, Icons.map_outlined, "Assign Zone", const Color(0xFF0EA5E9)),
                          _buildActionBtn(context, Icons.receipt_long_rounded, "Reports", const Color(0xFFD946EF)),
                          _buildActionBtn(context, Icons.two_k_outlined, "Repayment", const Color(0xFF64748B)),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // DISTRICT LIST (DYNAMIC)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("District Performance", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
                          Text("View All", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF4338CA))),
                        ],
                      ),
                      const SizedBox(height: 15),

                      _buildDistrictList(districtSnap.hasData ? districtSnap.data!.docs : []),

                      const SizedBox(height: 80),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 UI COMPONENTS
  // ---------------------------------------------------------------------------

  AppBar _buildAppBar(String zoneName, String userName) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
        onPressed: _handleLogout,
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(zoneName, style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
          Text("Dashboard", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
        ],
      ),
      actions: [
        IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: () { setState(() {}); }), // Simple rebuild
        IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _handleLogout),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeaderBackground() {
    return Container(
      height: 340,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF6366F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40)),
      ),
    );
  }

  Widget _buildUserInfoCard(String name, String id, String role) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color(0xFF4338CA).withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0xFF4338CA),
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : "U", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_getGreeting(), style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(name, style: GoogleFonts.plusJakartaSans(fontSize: 18, color: const Color(0xFF1E1B4B), fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text("ID: $id", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFEEF2FF), borderRadius: BorderRadius.circular(20)),
            child: Text(role, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF4338CA))),
          ),
        ],
      ),
    );
  }

  Widget _buildDistrictList(List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Center(child: Text("No Districts Assigned", style: GoogleFonts.plusJakartaSans(color: Colors.grey))),
      );
    }

    return Column(
      children: docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        String name = data['name'] ?? "District";
        String manager = data['managerName'] ?? "Pending";

        // This would ideally come from a sub-calculation per district
        String displayAmount = "₹ ...";

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              Container(
                height: 48, width: 48,
                decoration: BoxDecoration(color: const Color(0xFFF8F7FF), borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(name.substring(0, 1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF4338CA)))),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(manager, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: manager == "Pending" ? Colors.orange : Colors.grey)),
                  ],
                ),
              ),
              Text(displayAmount, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
          ],
        )
      ],
    );
  }

  Widget _buildNoZoneState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.warning_amber_rounded, size: 50, color: Colors.orange),
          const SizedBox(height: 10),
          const Text("No Zone Assigned", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text("Please contact Admin", style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildActionBtn(BuildContext context, IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        if (label == "Add DM") {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateDMScreen(districtId: '', districtName: '')));
        } else if (label == "Assign Zone") {
          Navigator.push(context, MaterialPageRoute(builder: (_) => AssignDistrictsScreen(zoneId: assignedZoneId)));
        } else if (label == "Reports") {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ZoneAnalyticsScreen()));
        } else if (label == "Repayment") {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const RepaymentReportScreen()));
        }
      },
      child: Column(
        children: [
          Container(
            height: 60, width: 60,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))]),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 10),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF475569))),
        ],
      ),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return FloatingActionButton.extended(
      backgroundColor: const Color(0xFF1A1F3D),
      icon: const Icon(Icons.add, color: Colors.white),
      label: Text("Create New DM", style: GoogleFonts.plusJakartaSans(color: Colors.white)),
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateDMScreen(districtId: '', districtName: ''))),
    );
  }

  String compactCurrency(double amount) {
    if (amount >= 10000000) return "₹ ${(amount / 10000000).toStringAsFixed(1)}Cr";
    if (amount >= 100000) return "₹ ${(amount / 100000).toStringAsFixed(1)}L";
    return "₹ ${(amount / 1000).toStringAsFixed(1)}K";
  }
}