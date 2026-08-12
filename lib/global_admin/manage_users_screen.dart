import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'create_ceo_screen.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text("User Management",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
      ),
      body: Column(
        children: [
          // 1. SEARCH BAR
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by name, role or email...",
                hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          // 2. FIRESTORE USER LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // 👇 Query: Get all users EXCEPT 'Member' and 'Global Admin' (Self)
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', whereIn: [
                'CEO',
                'Zonal Manager',
                'District Manager',
                'Branch',
                'ABM',
                'Field Officer'
              ])
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.people_outline, size: 60, color: Colors.grey),
                        const SizedBox(height: 10),
                        Text("No Staff Found", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                // Client-side filtering for Search
                var users = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = (data['name'] ?? '').toLowerCase();
                  String email = (data['email'] ?? '').toLowerCase();
                  String role = (data['role'] ?? '').toLowerCase();
                  return name.contains(_searchText) || email.contains(_searchText) || role.contains(_searchText);
                }).toList();

                if (users.isEmpty) {
                  return Center(child: Text("No matching results", style: GoogleFonts.plusJakartaSans(color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    var userData = users[index].data() as Map<String, dynamic>;
                    String docId = users[index].id;
                    return _buildUserCard(userData, docId);
                  },
                );
              },
            ),
          ),
        ],
      ),

      // 3. CREATE NEW USER BUTTON
      // floatingActionButton: FloatingActionButton.extended(
      //   onPressed: () {
      //     _showAddOptions(context);
      //   },
      //   backgroundColor: const Color(0xFF0F172A),
      //   icon: const Icon(Icons.add, color: Colors.white),
      //   label: Text("Add User", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.white)),
      // ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🃏 USER CARD WIDGET
  // ---------------------------------------------------------------------------
  Widget _buildUserCard(Map<String, dynamic> user, String docId) {
    bool isActive = user['isActive'] ?? true; // Default to true if missing
    String role = user['role'] ?? 'Staff';
    Color roleColor = _getRoleColor(role);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 4, offset: const Offset(0, 2))],
        border: Border.all(color: isActive ? Colors.transparent : Colors.red.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Avatar
            Container(
              height: 50, width: 50,
              decoration: BoxDecoration(
                color: roleColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  (user['name'] ?? 'U').substring(0, 1).toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: roleColor
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user['name'] ?? 'Unknown',
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isActive ? const Color(0xFF0F172A) : Colors.grey
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: roleColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          role,
                          style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: roleColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!isActive)
                        Text("DEACTIVATED", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(user['email'] ?? '', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),

            // Toggle Switch
            Column(
              children: [
                Switch.adaptive(
                  value: isActive,
                  activeColor: Colors.green,
                  onChanged: (val) {
                    _toggleUserStatus(docId, user['name'], val);
                  },
                ),
                Text(
                  isActive ? "Active" : "Inactive",
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      color: isActive ? Colors.green : Colors.grey
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ⚙️ LOGIC
  // ---------------------------------------------------------------------------

  Color _getRoleColor(String role) {
    switch (role) {
      case 'CEO': return Colors.purple;
      case 'Zonal Manager': return Colors.indigo;
      case 'District Manager': return Colors.blue;
      case 'Branch': return Colors.teal;
      case 'ABM': return Colors.cyan;
      case 'Field Officer': return Colors.green;
      default: return Colors.grey;
    }
  }

  void _toggleUserStatus(String docId, String name, bool newStatus) async {
    try {
      // Update Firestore
      await FirebaseFirestore.instance.collection('users').doc(docId).update({
        'isActive': newStatus
      });

      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: newStatus ? Colors.green : Colors.redAccent,
              content: Text(
                newStatus ? "$name has been Activated." : "$name has been Deactivated.",
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              duration: const Duration(seconds: 2),
            )
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update status")));
    }
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Create New User", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            // LINK TO CREATE CEO
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFF3E8FF), child: Icon(Icons.person_add, color: Colors.purple)),
              title: Text("Create CEO Account", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
              subtitle: const Text("Top level executive access"),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateCEOScreen()));
              },
            ),

            // Note: You can add more ListTiles here to link to "Create ZM", "Create DM" screens if you want the Global Admin to create them directly.
          ],
        ),
      ),
    );
  }
}