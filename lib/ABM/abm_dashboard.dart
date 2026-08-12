import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kulu_app/ABM/track_emi_collection_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import your Login Screen
import '../View/login_page.dart';

// --- NAVIGATIONS ---
import 'LoanRequestsListScreen.dart';
import 'assign_task_screen.dart';
import 'verify_member_screen.dart';
import 'manage_field_officers_screen.dart';
import 'assign_members_screen.dart';

class ABMDashboard extends StatefulWidget {
  const ABMDashboard({super.key});

  @override
  State<ABMDashboard> createState() => _ABMDashboardState();
}

class _ABMDashboardState extends State<ABMDashboard> {
  // User data variables
  String userName = "";
  String userEmail = "";
  String branchName = "";
  String empId = "";
  String role = "";
  bool isLoading = true;

  // Dynamic data variables
  double totalCollection = 0.0;
  double collectionProgress = 0.0;
  List<Map<String, dynamic>> teamMembers = [];
  List<Map<String, dynamic>> pendingApprovals = [];
  String currentUserId = "";

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // Fetch current user data from Firebase using EMAIL
  Future<void> _fetchUserData() async {
    try {
      // Get current user from Firebase Auth
      User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null && currentUser.email != null) {
        print("Current User Email: ${currentUser.email}");

        QuerySnapshot userQuery = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: currentUser.email)
            .limit(1)
            .get();

        print("Documents found: ${userQuery.docs.length}");

        if (userQuery.docs.isNotEmpty) {
          DocumentSnapshot userDoc = userQuery.docs.first;
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

          print("User Data found: $userData");

          setState(() {
            currentUserId = userDoc.id;
            userName = userData['name'] ?? 'User';
            userEmail = userData['email'] ?? currentUser.email ?? '';
            branchName = userData['assignedBranchName'] ?? userData['branch'] ?? 'Not Assigned';
            empId = userData['empId'] ?? userData['employeeId'] ?? 'Not Available';
            role = userData['role'] ?? '';
          });

          // Fetch dynamic data after user data is loaded
          await _fetchDynamicData();
        } else {
          print("No user document found for email: ${currentUser.email}");
          setState(() {
            userName = currentUser.displayName ?? 'User';
            userEmail = currentUser.email ?? '';
            branchName = 'Not Assigned';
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
      print("Error fetching user data: $e");

      User? currentUser = FirebaseAuth.instance.currentUser;

      setState(() {
        userName = currentUser?.displayName ?? 'User';
        userEmail = currentUser?.email ?? '';
        branchName = 'Not Assigned';
        empId = 'Not Available';
        isLoading = false;
      });
    }
  }

  // Fetch all dynamic data
  Future<void> _fetchDynamicData() async {
    await Future.wait([
      _fetchTotalCollection(),
      _fetchTeamMembers(),
      _fetchPendingApprovals(),
    ]);

    setState(() {
      isLoading = false;
    });
  }

  // Fetch total collection from transactions
  Future<void> _fetchTotalCollection() async {
    try {
      QuerySnapshot transactionsSnapshot = await FirebaseFirestore.instance
          .collection('transactions')
          .where('branchName', isEqualTo: branchName)
          .where('status', isEqualTo: 'completed')
          .get();

      double total = 0.0;
      for (var doc in transactionsSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        total += (data['amount'] ?? 0).toDouble();
      }

      // Calculate progress (example: target is 150000)
      double target = 150000.0;
      double progress = total / target;
      if (progress > 1.0) progress = 1.0;

      setState(() {
        totalCollection = total;
        collectionProgress = progress;
      });
    } catch (e) {
      print("Error fetching total collection: $e");
    }
  }

  // Fetch team members (Field Officers under this ABM)
  Future<void> _fetchTeamMembers() async {
    try {
      QuerySnapshot teamSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Field Officer')
          .where('assignedBranchName', isEqualTo: branchName)
          .get();

      List<Map<String, dynamic>> members = [];
      for (var doc in teamSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        members.add({
          'id': doc.id,
          'name': data['name'] ?? 'Unknown',
          'isOnline': data['status'] == 'Active',
          'email': data['email'] ?? '',
        });
      }

      setState(() {
        teamMembers = members;
      });
    } catch (e) {
      print("Error fetching team members: $e");
    }
  }

  // Fetch pending approvals
  Future<void> _fetchPendingApprovals() async {
    try {
      // Fetch pending member registrations
      QuerySnapshot membersSnapshot = await FirebaseFirestore.instance
          .collection('members')
          .where('status', isEqualTo: 'Pending')
          .where('branchName', isEqualTo: branchName)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      // Fetch pending loan requests
      QuerySnapshot loansSnapshot = await FirebaseFirestore.instance
          .collection('loan_requests')
          .where('status', isEqualTo: 'Pending')
          .where('branchName', isEqualTo: branchName)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      List<Map<String, dynamic>> approvals = [];

      // Add member registrations
      for (var doc in membersSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        approvals.add({
          'id': doc.id,
          'type': 'Member Registration',
          'title': 'Member Registration',
          'subtitle': data['name'] ?? 'Unknown',
          'time': _getTimeAgo(data['createdAt']),
          'isKyc': true,
        });
      }

      // Add loan requests
      for (var doc in loansSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        double amount = (data['loanAmount'] ?? 0).toDouble();
        approvals.add({
          'id': doc.id,
          'type': 'Loan Disbursal',
          'title': 'Loan Disbursal',
          'subtitle': '${data['memberName'] ?? 'Unknown'} - ₹${_formatAmount(amount)}',
          'time': _getTimeAgo(data['createdAt']),
          'isKyc': false,
        });
      }

      // Sort by time
      approvals.sort((a, b) {
        return a['time'].compareTo(b['time']);
      });

      setState(() {
        pendingApprovals = approvals;
      });
    } catch (e) {
      print("Error fetching pending approvals: $e");
    }
  }

  // Helper function to format amount
  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}k';
    }
    return amount.toStringAsFixed(0);
  }

  // Helper function to get time ago
  String _getTimeAgo(dynamic timestamp) {
    if (timestamp == null) return 'Just now';

    DateTime dateTime;
    if (timestamp is Timestamp) {
      dateTime = timestamp.toDate();
    } else if (timestamp is String) {
      dateTime = DateTime.parse(timestamp);
    } else {
      return 'Just now';
    }

    Duration diff = DateTime.now().difference(dateTime);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} mins ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
    } else {
      return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
    }
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) {
      return "Good Morning,";
    } else if (hour < 17) {
      return "Good Afternoon,";
    } else {
      return "Good Evening,";
    }
  }

  // ✅ LOGOUT METHOD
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
        backgroundColor: const Color(0xFFF8FAFC),
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
            onPressed: _handleLogout,
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF0D9488),
                  child: isLoading
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : "U",
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLoading ? "Loading..." : _getGreeting(),
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      isLoading ? "Loading..." : userName,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 22),
            ),
            IconButton(
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _fetchDynamicData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderSection(),
                Transform.translate(
                  offset: const Offset(0, -60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildHeroCard(),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -30),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildUserInfoCard(),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("My Squad", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                            Text("View Map", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0D9488))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(left: 20),
                        child: Row(
                          children: [
                            ...teamMembers.map((member) => _buildTeamAvatar(
                              member['name'],
                              member['isOnline'],
                            )),
                            _buildAddMemberButton(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Quick Actions", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionCard(
                              label: "Verify KYC",
                              icon: Icons.verified_user_outlined,
                              iconColor: const Color(0xFF0D9488),
                              bgColor: const Color(0xFFCCFBF1),
                              onTap: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const VerifyMemberScreen()));
                              },
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: _buildActionCard(
                              label: "Track Team",
                              icon: Icons.map_outlined,
                              iconColor: const Color(0xFF4F46E5),
                              bgColor: const Color(0xFFE0E7FF),
                              onTap: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageFieldOfficersScreen()));
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionCard(
                              label: "Loan Check",
                              icon: Icons.fact_check,
                              iconColor: const Color(0xFFF59E0B),
                              bgColor: const Color(0xFFFEF3C7),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const LoanRequestsListScreen()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: _buildActionCard(
                              label: "Assign FO",
                              icon: Icons.assignment_ind_outlined,
                              iconColor: const Color(0xFFEC4899),
                              bgColor: const Color(0xFFFCE7F3),
                              onTap: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const AssignMembersScreen()));
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionCard(
                              label: "Audit",
                              icon: Icons.checklist_rtl_rounded,
                              iconColor: const Color(0xFFEC4899),
                              bgColor: const Color(0xFFFCE7F3),
                              onTap: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const TrackEMICollectionScreen()));
                              },
                            ),
                          ),
                          const SizedBox(width: 15),
                          const Expanded(child: SizedBox()),
                        ],
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Waiting for Approval", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                      const SizedBox(height: 15),
                      if (isLoading)
                        const Center(child: CircularProgressIndicator(color: Color(0xFF0D9488)))
                      else if (pendingApprovals.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Text(
                              "No pending approvals",
                              style: GoogleFonts.plusJakartaSans(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        ...pendingApprovals.map((approval) => _buildTaskTile(
                          approval['title'],
                          approval['subtitle'],
                          approval['time'],
                          approval['isKyc'],
                        )),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF115E59), Color(0xFF0D9488)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40)),
      ),
    );
  }

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Total Collection", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                isLoading
                    ? const CircularProgressIndicator(color: Color(0xFF0D9488))
                    : Text(
                  "₹ ${_formatCollection(totalCollection)}",
                  style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontSize: 28, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 60,
            width: 60,
            child: CircularProgressIndicator(
              value: collectionProgress,
              strokeWidth: 8,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF0D9488)),
            ),
          )
        ],
      ),
    );
  }

  String _formatCollection(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(2)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}k';
    }
    return amount.toStringAsFixed(0);
  }

  Widget _buildUserInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: isLoading
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: CircularProgressIndicator(color: Color(0xFF0D9488)),
        ),
      )
          : Column(
        children: [
          _buildInfoRow(Icons.badge_outlined, "Employee ID", empId),
          const Divider(height: 20),
          _buildInfoRow(Icons.business_outlined, "Branch", branchName),
          const Divider(height: 20),
          _buildInfoRow(Icons.email_outlined, "Email", userEmail),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFCCFBF1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF0D9488), size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTeamAvatar(String name, bool isOnline) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFF0D9488),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              if (isOnline)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(name, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF475569))),
        ],
      ),
    );
  }

  Widget _buildAddMemberButton() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade300)),
      child: const Icon(Icons.add, color: Color(0xFF0F172A)),
    );
  }

  Widget _buildActionCard({required String label, required IconData icon, required Color iconColor, required Color bgColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 22)),
            const SizedBox(height: 12),
            Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF0F172A))),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskTile(String title, String subtitle, String time, bool isKyC) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 5)]),
      child: Row(
        children: [
          Icon(isKyC ? Icons.person_search : Icons.attach_money, color: Colors.blue),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), Text(subtitle, style: const TextStyle(fontSize: 12))])),
          Text(time, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}