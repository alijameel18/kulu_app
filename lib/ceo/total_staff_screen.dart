import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TotalStaffScreen extends StatefulWidget {
  const TotalStaffScreen({super.key});

  @override
  State<TotalStaffScreen> createState() => _TotalStaffScreenState();
}

class _TotalStaffScreenState extends State<TotalStaffScreen> {
  // --- STATE ---
  int _selectedFilterIndex = 0;
  final List<String> _filters = [
    "All",
    "Zonal Manager",
    "District Manager",
    "Branch Manager",
    "Field Officer"
  ];

  // Helper function to map role to color
  Color _getRoleColor(String role) {
    if (role.contains('Zonal')) return Colors.purple;
    if (role.contains('District')) return Colors.orange;
    if (role.contains('Branch')) return Colors.blue;
    if (role.contains('Field')) return Colors.green;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text("Staff Directory",
            style: GoogleFonts.inter(
                color: const Color(0xFF0F172A),
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search, color: Colors.grey)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.sort, color: Colors.grey)),
        ],
      ),

      // 🔥 1. STREAM BUILDER
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          // Loading State
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
          }

          // Empty State
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No Staff Members Found"));
          }

          var allDocs = snapshot.data!.docs;

          // 🧠 FILTER LOGIC
          var filteredDocs = allDocs.where((doc) {
            if (_selectedFilterIndex == 0) return true; // Show All
            var data = doc.data() as Map<String, dynamic>;
            String role = data['role'] ?? "";
            return role == _filters[_selectedFilterIndex];
          }).toList();

          // Calculate Dynamic Stats
          int totalStaff = allDocs.length;
          int activeStaff = allDocs.where((d) => (d.data() as Map<String, dynamic>)['isActive'] == true).length;
          double activePercentage = totalStaff == 0 ? 0 : (activeStaff / totalStaff);

          return Column(
            children: [
              // 2. SUMMARY HERO SECTION (Dynamic)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Total Employees",
                              style: GoogleFonts.inter(
                                  color: Colors.grey,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text("$totalStaff",
                              style: GoogleFonts.inter(
                                  color: const Color(0xFF0F172A),
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4)),
                                child: Text("Active: $activeStaff",
                                    style: GoogleFonts.inter(
                                        color: Colors.green,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                    // Visual Chart
                    SizedBox(
                      height: 60,
                      width: 60,
                      child: Stack(
                        children: [
                          Center(
                              child: CircularProgressIndicator(
                                  value: activePercentage,
                                  color: const Color(0xFF0F172A),
                                  backgroundColor: const Color(0xFFF1F5F9),
                                  strokeWidth: 6)),
                          Center(
                              child: Text("${(activePercentage * 100).toInt()}%",
                                  style: GoogleFonts.inter(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12))),
                        ],
                      ),
                    )
                  ],
                ),
              ),

              // 3. HORIZONTAL FILTER TABS
              Container(
                height: 60,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    bool isSelected = _selectedFilterIndex == index;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedFilterIndex = index;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF0F172A)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : Colors.grey.shade300),
                          boxShadow: isSelected
                              ? [
                            BoxShadow(
                                color: const Color(0xFF0F172A)
                                    .withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4))
                          ]
                              : [],
                        ),
                        child: Text(
                          _filters[index],
                          style: GoogleFonts.inter(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                              fontSize: 13),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 4. STAFF LIST (Filtered)
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    var data = filteredDocs[index].data() as Map<String, dynamic>;
                    return _buildStaffCard(data);
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navigate to add user screen or show dialog
        },
        backgroundColor: const Color(0xFF0F172A),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 👤 STAFF CARD WIDGET (Dynamic)
  // ---------------------------------------------------------------------------
  Widget _buildStaffCard(Map<String, dynamic> staff) {
    String name = staff['name'] ?? "Unknown";
    String role = staff['role'] ?? "N/A";
    String email = staff['email'] ?? "";
    bool isActive = staff['isActive'] ?? false;

    // Determine location context (Zone, District, or Branch)
    String location = "HQ";
    if (staff.containsKey('assignedZoneName')) location = staff['assignedZoneName'];
    // Add logic here for districts/branches if those fields exist later

    Color roleColor = _getRoleColor(role);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name.substring(0, 1).toUpperCase() : "?",
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: roleColor),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: const Color(0xFF0F172A))),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(role,
                        style: GoogleFonts.inter(
                            fontSize: 12, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on,
                        size: 12, color: Colors.grey.shade400),
                    const SizedBox(width: 2),
                    Text(location.isNotEmpty ? location : "Unassigned",
                        style: GoogleFonts.inter(
                            fontSize: 11, color: Colors.grey.shade500)),
                  ],
                )
              ],
            ),
          ),

          // Actions & Status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.green.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isActive ? "Active" : "Inactive",
                  style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isActive ? Colors.green : Colors.orange),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildIconBtn(Icons.phone, Colors.blue),
                  const SizedBox(width: 8),
                  _buildIconBtn(Icons.email, Colors.indigo), // Changed to email
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildIconBtn(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}