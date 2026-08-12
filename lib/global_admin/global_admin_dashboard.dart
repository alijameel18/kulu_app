import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

// 🔥 IMPORTANT: Import your Login Screen here
import '../View/login_page.dart';

// Removed: RoleManagementScreen import
import 'package:kulu_app/global_admin/system_report_screen.dart';
import 'create_ceo_screen.dart';
import 'manage_users_screen.dart';
import 'org_structure_screen.dart';

class GlobalAdminDashboard extends StatelessWidget {
  const GlobalAdminDashboard({super.key});

  // ✅ CENTRALIZED LOGOUT METHOD
  Future<void> _handleLogout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
              (route) => false, // This removes all previous routes
        );
      }
    } catch (e) {
      print("Error signing out: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 1. Wrap the Scaffold with PopScope to handle the System Back Button
    return PopScope(
      canPop: false, // Prevents the app from closing immediately
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // Call the centralized logout method
        await _handleLogout(context);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          iconTheme: const IconThemeData(color: Color(0xFF0F172A)),

          // 🔥 2. AppBar Leading (Back Button) -> Calls Logout
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => _handleLogout(context),
          ),

          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Global Admin", style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
              Text("System Status: Online", style: GoogleFonts.inter(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 12)),
            ],
          ),
          actions: [
            IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded, color: Colors.black)),

            // 🔥 3. Explicit Logout Button
            IconButton(
              onPressed: () => _handleLogout(context),
              icon: const Icon(Icons.logout, color: Colors.black),
              tooltip: 'Logout',
            ),

            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFF0F172A),
                child: Icon(Icons.admin_panel_settings, size: 18, color: Colors.white),
              ),
            )
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // -----------------------------------------------------------------
              // 1. DYNAMIC SYSTEM HEALTH CARD
              // -----------------------------------------------------------------
              StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, snapshot) {
                    String totalCount = "...";
                    if (snapshot.hasData) {
                      totalCount = snapshot.data!.docs.length.toString();
                    }

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3393C3), Color(0xFF1E293B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: const Color(0xFF29418F).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Total System Users", style: GoogleFonts.inter(color: Colors.white70, fontSize: 14)),
                                const SizedBox(height: 8),
                                Text(totalCount, style: GoogleFonts.inter(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.arrow_upward, color: Colors.greenAccent, size: 14),
                                    Text(" Active Personnel", style: GoogleFonts.inter(color: Colors.greenAccent, fontSize: 12)),
                                  ],
                                )
                              ],
                            ),
                          ),
                          Container(
                            height: 50, width: 50,
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.people_alt, color: Colors.white, size: 28),
                          )
                        ],
                      ),
                    );
                  }
              ),

              const SizedBox(height: 30),

              // -----------------------------------------------------------------
              // 2. MANAGEMENT ACTIONS
              // -----------------------------------------------------------------
              Text("Organization Management", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
              const SizedBox(height: 15),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.5,
                mainAxisSpacing: 15,
                crossAxisSpacing: 15,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrgStructureScreen())),
                    child: _buildAdminAction(Icons.add_business, "Organization", "Zones & Branches", Colors.blue),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateCEOScreen())),
                    child: _buildAdminAction(Icons.person_add_alt, "Create CEO", "Top Management", Colors.purple),
                  ),
                  // ---------------------------------------------------------
                  // ❌ REMOVED: Roles & Perms
                  // ---------------------------------------------------------
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageUsersScreen())),
                    child: _buildAdminAction(Icons.people_alt, "Manage Users", "Active/Inactive", Colors.indigo),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SystemReportScreen())),
                    child: _buildAdminAction(Icons.analytics, "System Report", "Download PDF", Colors.blue),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // -----------------------------------------------------------------
              // 3. DYNAMIC HIERARCHY OVERVIEW
              // -----------------------------------------------------------------
              Text("Hierarchy Overview", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
              const SizedBox(height: 10),

              StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('zones').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                        child: Text("No Zones Created", style: GoogleFonts.inter(color: Colors.grey)),
                      );
                    }

                    var zones = snapshot.data!.docs;

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: zones.length,
                      itemBuilder: (context, index) {
                        var data = zones[index].data() as Map<String, dynamic>;
                        String zoneName = data['name'] ?? "Unnamed Zone";
                        String manager = data['managerName'] ?? "No Manager";
                        String code = data['code'] ?? "N/A";

                        return _buildHierarchyItem(
                            zoneName,
                            "Code: $code • Manager: $manager",
                            false
                        );
                      },
                    );
                  }
              ),

              const SizedBox(height: 30),

              // -----------------------------------------------------------------
              // 4. DYNAMIC AUDIT LOGS
              // -----------------------------------------------------------------
              Text("System Audit Logs", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('audit_logs')
                        .orderBy('timestamp', descending: true)
                        .limit(5)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Column(
                          children: [
                            _buildLogItem("System Initialized", "Just Now", Colors.green),
                            const Divider(height: 1),
                            _buildLogItem("Waiting for events...", "--", Colors.grey),
                          ],
                        );
                      }

                      var logs = snapshot.data!.docs;

                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: logs.length,
                        separatorBuilder: (c, i) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          var data = logs[index].data() as Map<String, dynamic>;
                          String action = data['action'] ?? "Unknown Action";
                          Timestamp? ts = data['timestamp'];
                          String time = ts != null
                              ? DateFormat('MMM d, h:mm a').format(ts.toDate())
                              : "Unknown time";

                          return _buildLogItem(action, time, Colors.blue);
                        },
                      );
                    }
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI Helpers ---

  Widget _buildAdminAction(IconData icon, String title, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
          Text(subtitle, style: GoogleFonts.inter(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildHierarchyItem(String title, String subtitle, bool isExpanded) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isExpanded,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.map_outlined, color: Color(0xFF64748B), size: 20),
          ),
          title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: Text(subtitle, style: GoogleFonts.inter(color: Colors.grey, fontSize: 12)),
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text("Districts details loaded here...", style: GoogleFonts.inter(color: Colors.grey)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildLogItem(String text, String time, Color indicatorColor) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Container(
            height: 8, width: 8,
            decoration: BoxDecoration(color: indicatorColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
          ),
          Text(time, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}