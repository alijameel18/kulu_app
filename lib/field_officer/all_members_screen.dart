import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class AllMembersScreen extends StatefulWidget {
  final String officerUid;

  const AllMembersScreen({super.key, required this.officerUid});

  @override
  State<AllMembersScreen> createState() => _AllMembersScreenState();
}

class _AllMembersScreenState extends State<AllMembersScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _searchQuery = "";
  String _selectedFilter = "All"; // All, Pending, Verified, Rejected

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Color(0xFF0F172A)),
        title: Text(
          "All Registrations",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. SEARCH BAR
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search Name or Phone...",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          // 2. FILTER CHIPS
          Container(
            height: 50,
            color: Colors.white,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _buildFilterChip("All"),
                _buildFilterChip("Pending"),
                _buildFilterChip("Verified"),
                _buildFilterChip("Rejected"),
              ],
            ),
          ),

          // 3. MEMBER LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('members')
                  .where('registeredBy', isEqualTo: widget.officerUid)
              // .orderBy('createdAt', descending: true) // ❌ REMOVED TO FIX CRASH
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  // Print error to console for debugging
                  debugPrint("Firestore Error: ${snapshot.error}");
                  return Center(
                    child: Text(
                      "Error: ${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var docs = snapshot.data!.docs;

                // 🔥 FIX: Manual Sort (Client Side)
                // This replaces the .orderBy() to avoid Index errors
                docs.sort((a, b) {
                  var dataA = a.data() as Map<String, dynamic>;
                  var dataB = b.data() as Map<String, dynamic>;
                  Timestamp timeA = dataA['createdAt'] ?? Timestamp.now();
                  Timestamp timeB = dataB['createdAt'] ?? Timestamp.now();
                  return timeB.compareTo(timeA); // Newest first
                });

                // FILTER LOCALLY
                var filteredDocs = docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = (data['fullName'] ?? '').toLowerCase();
                  String phone = (data['phone'] ?? '').toLowerCase();
                  String status = (data['status'] ?? 'Pending');

                  // Search Logic
                  bool matchesSearch = name.contains(_searchQuery) || phone.contains(_searchQuery);

                  // Filter Chip Logic
                  bool matchesFilter = _selectedFilter == "All" ||
                      (_selectedFilter == "Pending" && (status == "Pending" || status == "Pending Verification")) ||
                      status.toLowerCase() == _selectedFilter.toLowerCase();

                  return matchesSearch && matchesFilter;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 10),
                        Text("No members found", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    var data = filteredDocs[index].data() as Map<String, dynamic>;
                    return _buildMemberCard(data);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = _selectedFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (val) => setState(() => _selectedFilter = label),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF0F172A),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF0F172A),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.grey.shade300),
        ),
      ),
    );
  }

  Widget _buildMemberCard(Map<String, dynamic> data) {
    String status = data['status'] ?? "Pending";
    Color statusColor;
    Color statusBg;

    switch (status.toLowerCase()) {
      case 'verified':
      case 'approved':
        statusColor = Colors.green;
        statusBg = Colors.green.shade50;
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusBg = Colors.red.shade50;
        break;
      default:
        statusColor = Colors.orange;
        statusBg = Colors.orange.shade50;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 4)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFF1F5F9),
            child: Text(
              (data['fullName'] ?? "U")[0].toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data['fullName'] ?? "Unknown",
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  data['phone'] ?? "",
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                ),
                if (data['createdAt'] != null)
                  Text(
                    "Reg: ${DateFormat('dd MMM yyyy').format((data['createdAt'] as Timestamp).toDate())}",
                    style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey.shade400),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
            ),
          ),
        ],
      ),
    );
  }
}