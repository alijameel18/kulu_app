import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore

class CreateRoleScreen extends StatefulWidget {
  const CreateRoleScreen({super.key});

  @override
  State<CreateRoleScreen> createState() => _CreateRoleScreenState();
}

class _CreateRoleScreenState extends State<CreateRoleScreen> {
  final _roleNameController = TextEditingController();
  final _descController = TextEditingController();
  String _selectedLevel = 'Operational'; // Default Hierarchy Level

  // Permission Data (Mutable state to track toggles)
  final Map<String, List<Map<String, dynamic>>> _permissionModules = {
    'User Management': [
      {'name': 'Create Users', 'active': false},
      {'name': 'Edit Profiles', 'active': false},
      {'name': 'Delete Accounts', 'active': false},
    ],
    'Financial Access': [
      {'name': 'Approve Loans', 'active': false},
      {'name': 'Disburse Funds', 'active': false},
      {'name': 'View Ledger', 'active': false},
    ],
    'System Reports': [
      {'name': 'View Global Stats', 'active': false},
      {'name': 'Export Data', 'active': false},
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF), // Lavender White
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF1E1B4B)),
        centerTitle: true,
        title: Text("Create New Role",
            style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF1E1B4B),
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. ROLE INFO CARD
            Text("Role Identity",
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF64748B))),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF4338CA).withOpacity(0.08),
                      blurRadius: 15,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Column(
                children: [
                  _buildTextField(
                      controller: _roleNameController,
                      label: "Role Name",
                      hint: "e.g. Regional Auditor",
                      icon: Icons.badge_outlined),
                  const SizedBox(height: 20),
                  _buildTextField(
                      controller: _descController,
                      label: "Description",
                      hint: "Briefly describe responsibilities...",
                      icon: Icons.description_outlined,
                      maxLines: 2),
                  const SizedBox(height: 20),

                  // Hierarchy Level Dropdown
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Hierarchy Level",
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF64748B))),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F7FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedLevel,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF4338CA)),
                            items: [
                              'Executive',
                              'Management',
                              'Operational',
                              'Field'
                            ].map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value,
                                    style: GoogleFonts.plusJakartaSans(
                                        color: const Color(0xFF1E1B4B),
                                        fontWeight: FontWeight.w500)),
                              );
                            }).toList(),
                            onChanged: (newValue) =>
                                setState(() => _selectedLevel = newValue!),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),

            const SizedBox(height: 32),

            // 2. PERMISSIONS MATRIX
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Access Control",
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF64748B))),
                Text("Grant permissions wisely",
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, color: const Color(0xFF94A3B8))),
              ],
            ),
            const SizedBox(height: 12),

            ..._permissionModules.keys.map((key) {
              return _buildPermissionGroup(key, _permissionModules[key]!);
            }),

            const SizedBox(height: 40),

            // 3. SUBMIT BUTTON
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E1B4B), // Dark Navy
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 8,
                  shadowColor: const Color(0xFF4338CA).withOpacity(0.4),
                ),
                child: Text("Create Role",
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 16)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🛠️ HELPER WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B))),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F7FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF1E1B4B), fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF94A3B8), fontSize: 14),
              prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
              border: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionGroup(
      String title, List<Map<String, dynamic>> permissions) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.lock_open_rounded,
                    color: Color(0xFF4338CA), size: 18),
              ),
              const SizedBox(width: 10),
              Text(title,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E1B4B))),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 8),
          ...permissions.map((perm) {
            return SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeColor: const Color(0xFF4338CA),
              title: Text(perm['name'],
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF334155))),
              value: perm['active'],
              onChanged: (val) {
                setState(() {
                  perm['active'] = val;
                });
              },
            );
          }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🔥 FIREBASE SUBMIT LOGIC
  // ---------------------------------------------------------------------------
  Future<void> _handleSubmit() async {
    if (_roleNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a Role Name"), backgroundColor: Colors.orange));
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator(color: Color(0xFF1E1B4B))),
      );

      // --- 1. PREPARE PERMISSIONS LIST (For easy querying later) ---
      List<String> simpleAccessList = [];
      _permissionModules.forEach((category, permissionsList) {
        for (var perm in permissionsList) {
          if (perm['active'] == true) {
            simpleAccessList.add(perm['name']);
          }
        }
      });

      // --- 2. GENERATE CUSTOM ID ---
      // Input: "District Manager" -> Output: "role_district_manager"
      String customDocId = 'role_${_roleNameController.text.trim().toLowerCase().replaceAll(' ', '_')}';

      // --- 3. PREPARE DATA MAP ---
      Map<String, dynamic> roleData = {
        'roleName': _roleNameController.text.trim(),
        'description': _descController.text.trim(),
        'hierarchyLevel': _selectedLevel,
        'createdAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'permissions': _permissionModules, // For UI editing
        'active_permissions': simpleAccessList, // For Querying
      };

      // --- 4. USE .doc().set() INSTEAD OF .add() ---
      await FirebaseFirestore.instance
          .collection('roles')
          .doc(customDocId) // <--- WE SET THE SPECIFIC ID HERE
          .set(roleData);   // <--- WE USE SET

      if (mounted) Navigator.pop(context); // Close loading

      // Show Success
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 50),
                const SizedBox(height: 20),
                const Text("Role Saved Successfully!", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 10),
                Text("Saved as ID: $customDocId", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
                  child: const Text("Done", style: TextStyle(color: Colors.white)),
                )
              ],
            ),
          ),
        );
      }

    } catch (e) {
      if (mounted) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    }
  }
}