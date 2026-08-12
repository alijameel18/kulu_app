import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../View/login_page.dart';
import 'assign_branch_manager_screen.dart';
import 'create_branch_screen.dart';
import 'district_performance_screen.dart';
import 'escalate_issue_screen.dart';

class DistrictManagerDashboard extends StatefulWidget {
  const DistrictManagerDashboard({super.key});

  @override
  State<DistrictManagerDashboard> createState() => _DistrictManagerDashboardState();
}

class _DistrictManagerDashboardState extends State<DistrictManagerDashboard> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // User data variables
  String userName = "User";
  String userEmail = "";
  String empId = "";
  String role = "";
  String phone = "";
  String? currentDistrictId;
  String currentDistrictName = "All Districts";
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null || user.email == null) {
        _handleLogout();
        return;
      }

      print("\n========== LOADING USER DATA ==========");
      print("Email: ${user.email}");

      // Query by email
      QuerySnapshot userQuery = await _db
          .collection('users')
          .where('email', isEqualTo: user.email)
          .get();

      print("Documents found: ${userQuery.docs.length}");

      if (userQuery.docs.isEmpty) {
        print("❌ No document found");
        _useFallbackData(user);
        return;
      }

      DocumentSnapshot userDoc = userQuery.docs.first;
      Map<String, dynamic>? userData = userDoc.data() as Map<String, dynamic>?;

      if (userData == null) {
        _useFallbackData(user);
        return;
      }

      print("✅ Document found: ${userDoc.id}");
      print("Data: $userData");

      String documentId = userDoc.id;

      setState(() {
        userName = userData['name']?.toString() ?? 'User';
        userEmail = userData['email']?.toString() ?? user.email ?? '';
        empId = documentId;
        role = userData['role']?.toString() ?? '';
        phone = userData['phone']?.toString() ?? '';
        currentDistrictId = userData['assignedDistrictId']?.toString();
        currentDistrictName = userData['assignedDistrictName']?.toString() ??
            userData['districtName']?.toString() ??
            'All Districts';
        isLoading = false;
      });

      print("✅ Loaded successfully:");
      print("  Name: $userName");
      print("  EmpId: $empId");
      print("  Role: $role");
      print("========== LOAD COMPLETE ==========\n");

    } catch (e) {
      print("❌ Error: $e");
      final user = FirebaseAuth.instance.currentUser;
      _useFallbackData(user);
    }
  }

  void _useFallbackData(User? user) {
    setState(() {
      userName = user?.displayName ?? 'User';
      userEmail = user?.email ?? '';
      empId = user?.uid.substring(0, 8).toUpperCase() ?? 'N/A';
      currentDistrictId = null;
      currentDistrictName = "All Districts";
      isLoading = false;
    });
  }

  // ✅ CENTRALIZED LOGOUT METHOD
  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
              (route) => false,
        );
      }
    } catch (e) {
      print("Error signing out: $e");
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
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF1F5F9),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF0F172A)),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // Call the centralized logout method
        await _handleLogout();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(),
        body: Stack(
          children: [
            _buildHeaderBackground(),
            _buildMainContent(),
          ],
        ),
        floatingActionButton: _buildFAB(context),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        onPressed: _handleLogout, // Use centralized logout
      ),
      title: Column(
        children: [
          Text(
            currentDistrictName,
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          Text(
            "Dashboard",
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: () {
            setState(() => isLoading = true);
            _loadUserData();
          },
        ),
        // ✅ LOGOUT BUTTON ADDED
        IconButton(
          onPressed: _handleLogout,
          icon: const Icon(Icons.logout, color: Colors.white),
          tooltip: 'Logout',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildMainContent() {
    return StreamBuilder<QuerySnapshot>(
      stream: currentDistrictId != null
          ? _db.collection('branches')
          .where('parentId', isEqualTo: currentDistrictId)
          .snapshots()
          : _db.collection('branches').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        var branchDocs = snapshot.data?.docs ?? [];
        double totalCollected = 0;
        double totalTarget = 0;

        for (var doc in branchDocs) {
          var data = doc.data() as Map<String, dynamic>?;
          if (data != null) {
            totalCollected += (data['recoveryAmount'] ?? 0).toDouble();
            totalTarget += (data['targetAmount'] ?? 0).toDouble();
          }
        }

        double achievementPercent = totalTarget > 0
            ? (totalCollected / totalTarget).clamp(0.0, 1.0)
            : 0.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 110, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildUserInfoCard(),
              const SizedBox(height: 20),
              _buildDynamicHeroCard(
                totalCollected,
                totalTarget,
                achievementPercent,
                branchDocs.length,
                branchDocs.length * 4,
              ),
              const SizedBox(height: 30),
              _buildSectionHeader("Management Console"),
              const SizedBox(height: 15),
              _buildQuickActionsRow(context),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionHeader("Branch Performance"),
                  Text(
                    "Live Updates",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              if (branchDocs.isEmpty)
                _buildEmptyState()
              else
                ...branchDocs.map((doc) {
                  var data = doc.data() as Map<String, dynamic>?;
                  return _buildBranchCard(data ?? {}, doc.id);
                }).toList(),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUserInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0xFF0F172A),
            child: Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : "U",
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  userName,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  "ID: $empId",
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (role.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                role,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDynamicHeroCard(double coll, double target, double pct, int br, int st) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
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
                    Text(
                      "Total District Recovery",
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.grey,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "₹ ${coll.toStringAsFixed(0)}",
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFF0F172A),
                  size: 30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
            color: const Color(0xFF0F172A),
            backgroundColor: const Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              "${(pct * 100).toStringAsFixed(1)}% Achieved",
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          const Divider(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMiniStat("Branches", br.toString()),
              _buildMiniStat("Staff", st.toString()),
              _buildMiniStat("NPA", "1.2%", isNegative: true),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBranchCard(Map<String, dynamic> data, String id) {
    double collected = (data['recoveryAmount'] ?? 0).toDouble();
    String branchName = data['name']?.toString() ?? id;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.store_rounded, color: Color(0xFF0F172A)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              branchName,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          Text(
            "₹ ${collected.toStringAsFixed(1)}",
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            Icon(Icons.store_mall_directory_outlined,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              "No branches found",
              style: GoogleFonts.plusJakartaSans(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBackground() {
    return Container(
      height: 220,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
    );
  }

  Widget _buildQuickActionsRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionBtn(context, Icons.store_mall_directory, "Add Branch", Colors.blue),
        _buildActionBtn(context, Icons.person_add_alt_1, "Assign BM", Colors.indigo),
        _buildActionBtn(context, Icons.bar_chart_rounded, "Reports", Colors.purple),
        _buildActionBtn(context, Icons.warning_amber_rounded, "Escalate", Colors.orange),
      ],
    );
  }

  Widget _buildActionBtn(BuildContext context, IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        if (label == "Add Branch") {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateManagerScreen(
                districtId: currentDistrictId ?? '',
                districtName: currentDistrictName,
              ),
            ),
          );
        } else if (label == "Assign BM") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AssignBranchManagerScreen()),
          );
        } else if (label == "Reports") {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DistrictPerformanceScreen(
                districtId: currentDistrictId ?? '',
              ),
            ),
          );
        } else if (label == "Escalate") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EscalateIssueScreen()),
          );
        }
      },
      child: Column(
        children: [
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String l, String v, {bool isNegative = false}) {
    return Column(
      children: [
        Text(
          v,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            color: isNegative ? Colors.red : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String t) {
    return Text(
      t,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF334155),
      ),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return FloatingActionButton.extended(
      backgroundColor: const Color(0xFF0F172A),
      icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
      label: Text(
        "Create Manager",
        style: GoogleFonts.plusJakartaSans(color: Colors.white),
      ),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const CreateManagerScreen(
            districtId: '',
            districtName: '',
          ),
        ),
      ),
    );
  }
}