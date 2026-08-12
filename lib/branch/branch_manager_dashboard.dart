import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kulu_app/branch/submit_report_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// 🔥 IMPORTANT: Import your Login Screen here
import '../View/login_page.dart';

// --- IMPORTS ---
import 'assigned_abm_screen.dart';
import 'daily_operations_screen.dart';
import 'financial_review_screen.dart';
import 'loan_approval_screen.dart';

class BranchManagerDashboard extends StatefulWidget {
  const BranchManagerDashboard({super.key});

  @override
  State<BranchManagerDashboard> createState() => _BranchManagerDashboardState();
}

class _BranchManagerDashboardState extends State<BranchManagerDashboard> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // User data variables
  String userName = "";
  String userEmail = "";
  String branchName = "";
  String branchId = "";
  String empId = "";
  String role = "";
  bool isLoading = true;

  // Financial data variables
  double vaultBalance = 0.0;
  double todayCollection = 0.0;
  double todayDisbursed = 0.0;

  // Field Officers data
  List<Map<String, dynamic>> fieldOfficers = [];

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  // Fetch ALL data dynamically
  Future<void> _fetchAllData() async {
    await _fetchUserData();
    await _fetchFinancialData();
    await _fetchFieldOfficersData();
  }

  // Fetch current user data from Firebase using EMAIL
  Future<void> _fetchUserData() async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null && currentUser.email != null) {
        print("🔍 Current User Email: ${currentUser.email}");

        // Query Firestore by email
        QuerySnapshot userQuery = await _db
            .collection('users')
            .where('email', isEqualTo: currentUser.email)
            .limit(1)
            .get();

        print("📄 Documents found: ${userQuery.docs.length}");

        if (userQuery.docs.isNotEmpty) {
          DocumentSnapshot userDoc = userQuery.docs.first;
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

          print("✅ User Data: $userData");

          setState(() {
            userName = userData['name'] ?? 'User';
            userEmail = userData['email'] ?? currentUser.email ?? '';
            empId = userData['empId'] ?? 'Not Available';
            role = userData['role'] ?? 'Branch Manager';
          });

          // Fetch branch data dynamically
          if (userData.containsKey('assignedBranchId')) {
            branchId = userData['assignedBranchId'];
            await _fetchBranchData(branchId);
          } else if (userData.containsKey('assignedBranchName')) {
            setState(() {
              branchName = userData['assignedBranchName'];
            });
          } else {
            // Try to find branch from branches collection
            await _findBranchByManager(currentUser.uid);
          }

          setState(() {
            isLoading = false;
          });
        } else {
          print("❌ No user document found");
          setState(() {
            userName = currentUser.displayName ?? 'User';
            userEmail = currentUser.email ?? '';
            branchName = 'No Branch Assigned';
            empId = 'Not Available';
            isLoading = false;
          });
        }
      } else {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        }
      }
    } catch (e) {
      print("❌ Error fetching user data: $e");
      User? currentUser = FirebaseAuth.instance.currentUser;
      setState(() {
        userName = currentUser?.displayName ?? 'User';
        userEmail = currentUser?.email ?? '';
        branchName = 'Error Loading Branch';
        isLoading = false;
      });
    }
  }

  // Fetch branch data from branches collection
  Future<void> _fetchBranchData(String branchId) async {
    try {
      DocumentSnapshot branchDoc = await _db.collection('branches').doc(branchId).get();

      if (branchDoc.exists) {
        Map<String, dynamic> branchData = branchDoc.data() as Map<String, dynamic>;
        setState(() {
          branchName = branchData['name'] ?? branchData['branchName'] ?? 'Unknown Branch';
        });
        print("✅ Branch found: $branchName");
      }
    } catch (e) {
      print("❌ Error fetching branch: $e");
    }
  }

  // Find branch by manager ID
  Future<void> _findBranchByManager(String managerId) async {
    try {
      QuerySnapshot branchQuery = await _db
          .collection('branches')
          .where('managerId', isEqualTo: managerId)
          .limit(1)
          .get();

      if (branchQuery.docs.isNotEmpty) {
        DocumentSnapshot branchDoc = branchQuery.docs.first;
        Map<String, dynamic> branchData = branchDoc.data() as Map<String, dynamic>;

        setState(() {
          branchId = branchDoc.id;
          branchName = branchData['name'] ?? branchData['branchName'] ?? 'Unknown Branch';
        });
        print("✅ Branch found by manager: $branchName");
      } else {
        setState(() {
          branchName = 'No Branch Assigned';
        });
      }
    } catch (e) {
      print("❌ Error finding branch: $e");
    }
  }

  // Fetch financial data dynamically
  Future<void> _fetchFinancialData() async {
    if (branchId.isEmpty) {
      print("⚠️ No branch ID, skipping financial data");
      return;
    }

    try {
      // Get today's date
      DateTime now = DateTime.now();
      DateTime startOfDay = DateTime(now.year, now.month, now.day);
      DateTime endOfDay = startOfDay.add(const Duration(days: 1));

      // Fetch vault balance from branches collection
      DocumentSnapshot branchDoc = await _db.collection('branches').doc(branchId).get();
      if (branchDoc.exists) {
        Map<String, dynamic>? branchData = branchDoc.data() as Map<String, dynamic>?;
        setState(() {
          vaultBalance = (branchData?['vaultBalance'] ?? 0).toDouble();
        });
      }

      // Fetch today's collections
      QuerySnapshot collectionsQuery = await _db
          .collection('transactions')
          .where('branchId', isEqualTo: branchId)
          .where('type', isEqualTo: 'collection')
          .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
          .where('createdAt', isLessThan: endOfDay)
          .get();

      double totalCollection = 0.0;
      for (var doc in collectionsQuery.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        totalCollection += (data['amount'] ?? 0).toDouble();
      }

      // Fetch today's disbursements
      QuerySnapshot disbursementsQuery = await _db
          .collection('transactions')
          .where('branchId', isEqualTo: branchId)
          .where('type', isEqualTo: 'disbursement')
          .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
          .where('createdAt', isLessThan: endOfDay)
          .get();

      double totalDisbursed = 0.0;
      for (var doc in disbursementsQuery.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        totalDisbursed += (data['amount'] ?? 0).toDouble();
      }

      setState(() {
        todayCollection = totalCollection;
        todayDisbursed = totalDisbursed;
      });

      print("💰 Vault: ₹$vaultBalance | Collection: ₹$totalCollection | Disbursed: ₹$totalDisbursed");
    } catch (e) {
      print("❌ Error fetching financial data: $e");
    }
  }

  // Fetch Field Officers data dynamically
  Future<void> _fetchFieldOfficersData() async {
    if (branchId.isEmpty) {
      print("⚠️ No branch ID, skipping field officers data");
      return;
    }

    try {
      // Query members who are Field Officers under this branch
      QuerySnapshot foQuery = await _db
          .collection('members')
          .where('branchId', isEqualTo: branchId)
          .where('role', isEqualTo: 'Field Officer')
          .limit(10)
          .get();

      List<Map<String, dynamic>> foList = [];

      for (var doc in foQuery.docs) {
        Map<String, dynamic> foData = doc.data() as Map<String, dynamic>;

        // Fetch user details
        String uid = foData['uid'] ?? '';
        String foName = 'Unknown';

        if (uid.isNotEmpty) {
          QuerySnapshot userQuery = await _db
              .collection('users')
              .where('uid', isEqualTo: uid)
              .limit(1)
              .get();

          if (userQuery.docs.isNotEmpty) {
            Map<String, dynamic> userData = userQuery.docs.first.data() as Map<String, dynamic>;
            foName = userData['name'] ?? 'Unknown';
          }
        }

        // Fetch today's collection progress
        DateTime now = DateTime.now();
        DateTime startOfDay = DateTime(now.year, now.month, now.day);
        DateTime endOfDay = startOfDay.add(const Duration(days: 1));

        QuerySnapshot collectionsQuery = await _db
            .collection('transactions')
            .where('collectedBy', isEqualTo: uid)
            .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
            .where('createdAt', isLessThan: endOfDay)
            .get();

        double collected = 0.0;
        for (var txn in collectionsQuery.docs) {
          Map<String, dynamic> txnData = txn.data() as Map<String, dynamic>;
          collected += (txnData['amount'] ?? 0).toDouble();
        }

        double target = (foData['dailyTarget'] ?? 30000).toDouble();
        double progress = target > 0 ? (collected / target) : 0.0;

        foList.add({
          'name': foName,
          'route': foData['assignedRoute'] ?? 'No Route',
          'collected': collected,
          'target': target,
          'progress': progress,
        });
      }

      setState(() {
        fieldOfficers = foList;
      });

      print("👥 Field Officers loaded: ${foList.length}");
    } catch (e) {
      print("❌ Error fetching field officers: $e");
    }
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) {
      return "Good Morning";
    } else if (hour < 17) {
      return "Good Afternoon";
    } else {
      return "Good Evening";
    }
  }

  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleLogout();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F9FF),
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: _handleLogout,
          ),
          title: isLoading
              ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Loading...", style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
              Text("Dashboard", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(branchName, style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
              Text("Dashboard", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
            ],
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: const Icon(Icons.notifications_none_rounded, color: Colors.white),
            ),
            IconButton(
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Stack(
          children: [
            // 1. HEADER BACKGROUND
            Container(
              height: 320,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF60A5FA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
              ),
              child: Stack(
                children: [
                  Positioned(top: -60, right: -40, child: CircleAvatar(radius: 100, backgroundColor: Colors.white.withOpacity(0.1))),
                  Positioned(bottom: 40, left: -20, child: CircleAvatar(radius: 60, backgroundColor: Colors.white.withOpacity(0.1))),
                ],
              ),
            ),

            // 2. MAIN CONTENT
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 110, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // USER INFO CARD
                  if (!isLoading)
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E40AF).withOpacity(0.12),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: const Color(0xFF2563EB),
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
                                Text(_getGreeting(), style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(userName, style: GoogleFonts.plusJakartaSans(fontSize: 18, color: const Color(0xFF1E3A8A), fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text("EMP ID: $empId", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(role, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF1D4ED8))),
                          ),
                        ],
                      ),
                    ),

                  // --- HERO CARD: VAULT & CASH FLOW (DYNAMIC) ---
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: const Color(0xFF1E40AF).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 10))],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Vault Balance", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Text(
                                  "₹ ${vaultBalance.toStringAsFixed(0)}",
                                  style: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E3A8A), fontSize: 28, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(14)),
                              child: const Icon(Icons.lock_outline_rounded, color: Color(0xFF2563EB), size: 28),
                            )
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Divider(height: 1, color: Color(0xFFE5E7EB)),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(child: _buildCashStat("Today's Collection", "+ ₹ ${(todayCollection / 1000).toStringAsFixed(0)}k", Colors.green)),
                            Container(width: 1, height: 40, color: const Color(0xFFE5E7EB)),
                            Expanded(child: _buildCashStat("Disbursed Today", "- ₹ ${(todayDisbursed / 1000).toStringAsFixed(0)}k", Colors.red)),
                          ],
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // --- QUICK ACTIONS ---
                  Text("Daily Operations", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildActionBtn(context, Icons.payments_outlined, "Disburse", Colors.blue),
                      _buildActionBtn(context, Icons.people_alt_outlined, "ABM assign", Colors.orange),
                      _buildActionBtn(context, Icons.qr_code_scanner, "Verify Cash", Colors.teal),
                      _buildActionBtn(context, Icons.description_outlined, "EOD Report", Colors.purple),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // --- FIELD OFFICER TRACKING (DYNAMIC) ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Field Officer Progress", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(20)),
                        child: Text("Live View", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF1D4ED8))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // Display dynamic field officers or placeholder
                  if (fieldOfficers.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          "No field officers found",
                          style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 14),
                        ),
                      ),
                    )
                  else
                    ...fieldOfficers.map((fo) => _buildFOCard(
                      fo['name'],
                      fo['route'],
                      fo['progress'],
                      "₹ ${(fo['collected'] / 1000).toStringAsFixed(0)}k / ₹ ${(fo['target'] / 1000).toStringAsFixed(0)}k",
                    )),

                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF1E3A8A),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
          label: const Text("Approve Loans", style: TextStyle(color: Colors.white)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const LoanApprovalScreen()),
            );
          },
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildCashStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildActionBtn(BuildContext context, IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        if (label == "ABM assign") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AssignedABMScreen()));
        } else if (label == "Verify Cash") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const DailyOperationsScreen()));
        } else if (label == "Disburse") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const FinancialReviewScreen()));
        } else if (label == "EOD Report") {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const SubmitReportScreen()));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Opening $label...")));
        }
      },
      child: Column(
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 10),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF475569))),
        ],
      ),
    );
  }

  Widget _buildFOCard(String name, String route, double progress, String amounts) {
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
          CircleAvatar(
            backgroundColor: const Color(0xFFEFF6FF),
            child: Text(name[0], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF1E293B))),
                const SizedBox(height: 4),
                Text(route, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amounts, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF1E293B))),
              const SizedBox(height: 6),
              SizedBox(
                width: 80,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation(progress < 0.6 ? Colors.orange : const Color(0xFF2563EB)),
                  ),
                ),
              )
            ],
          )
        ],
      ),
    );
  }
}