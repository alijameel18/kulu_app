import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart'; // For formatting Date/Time

class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";
  String _selectedFilter = 'All';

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Activity Logs",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
        actions: [
          IconButton(onPressed: (){}, icon: const Icon(Icons.download_rounded, color: Colors.blue)),
        ],
      ),
      body: Column(
        children: [
          // 1. SEARCH & FILTER
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            color: const Color(0xFFF8FAFC),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search logs (User, Action)...",
                      hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 14),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ["All", "Security", "Financial", "System", "Critical"].map((filter) {
                      bool isSelected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          label: Text(filter),
                          labelStyle: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : const Color(0xFF0F172A)
                          ),
                          selected: isSelected,
                          onSelected: (val) => setState(() => _selectedFilter = filter),
                          backgroundColor: Colors.white,
                          selectedColor: const Color(0xFF0F172A),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey.shade300)
                          ),
                          showCheckmark: false,
                        ),
                      );
                    }).toList(),
                  ),
                )
              ],
            ),
          ),

          // 2. TIMELINE LIST (STREAM BUILDER)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('activity_logs').orderBy('timestamp', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_toggle_off, size: 50, color: Colors.grey.shade300),
                        const SizedBox(height: 10),
                        Text("No logs found", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                // Filtering Logic (Client Side for simplicity with Search + Chips)
                var logs = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String action = (data['action'] ?? '').toLowerCase();
                  String user = (data['user'] ?? '').toLowerCase();
                  String type = (data['type'] ?? 'System');

                  bool matchesSearch = action.contains(_searchText) || user.contains(_searchText);
                  bool matchesFilter = _selectedFilter == 'All' || type == _selectedFilter;

                  return matchesSearch && matchesFilter;
                }).toList();

                if (logs.isEmpty) {
                  return Center(child: Text("No matching logs", style: GoogleFonts.plusJakartaSans(color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    return _buildTimelineLog(logs[index].data() as Map<String, dynamic>, index == logs.length - 1);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ⏳ TIMELINE LOG ITEM
  // ---------------------------------------------------------------------------
  Widget _buildTimelineLog(Map<String, dynamic> log, bool isLast) {
    Color typeColor;
    IconData typeIcon;
    String type = log['type'] ?? 'System';

    switch (type) {
      case 'Security':
        typeColor = Colors.blue;
        typeIcon = Icons.security;
        break;
      case 'Critical':
        typeColor = Colors.red;
        typeIcon = Icons.warning_amber_rounded;
        break;
      case 'Financial':
        typeColor = Colors.green;
        typeIcon = Icons.monetization_on_outlined;
        break;
      default:
        typeColor = Colors.grey;
        typeIcon = Icons.info_outline;
    }

    // Format Timestamp
    String timeString = "Just Now";
    if (log['timestamp'] != null) {
      DateTime dt = (log['timestamp'] as Timestamp).toDate();
      timeString = DateFormat('hh:mm a, MMM d').format(dt);
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Timeline
          Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: typeColor.withOpacity(0.5), width: 2),
                    boxShadow: [BoxShadow(color: typeColor.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2))]
                ),
                child: Icon(typeIcon, size: 16, color: typeColor),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: Colors.grey.shade200,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                  ),
                )
            ],
          ),
          const SizedBox(width: 16),

          // Right Content Card
          Expanded(
            child: GestureDetector(
              onTap: () => _showLogDetails(context, log, timeString),
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 4, offset: const Offset(0, 2))],
                    border: log['status'] == 'Failed' ? Border.all(color: Colors.red.shade100) : null
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(log['action'] ?? 'Unknown Action',
                              style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: log['status'] == 'Failed' ? Colors.red : const Color(0xFF0F172A)
                              )
                          ),
                        ),
                        Text(timeString, style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text("User: ${log['user'] ?? 'System'}", style: GoogleFonts.plusJakartaSans(fontSize: 13, color: const Color(0xFF64748B))),
                    const SizedBox(height: 8),
                    // Tag
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4)
                      ),
                      child: Text(type.toUpperCase(), style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: typeColor)),
                    )
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📝 BOTTOM SHEET: DETAILED VIEW
  // ---------------------------------------------------------------------------
  void _showLogDetails(BuildContext context, Map<String, dynamic> log, String time) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Log Details", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: log['status'] == 'Success' ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6)
                    ),
                    child: Text(log['status'] ?? 'Unknown', style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, fontWeight: FontWeight.bold,
                        color: log['status'] == 'Success' ? Colors.green : Colors.red
                    )),
                  )
                ],
              ),
              const SizedBox(height: 20),

              _buildDetailRow(Icons.event_note, "Event", log['action'] ?? '-'),
              _buildDetailRow(Icons.person, "Performed By", log['user'] ?? '-'),
              _buildDetailRow(Icons.access_time, "Timestamp", time),
              const Divider(height: 30),
              _buildDetailRow(Icons.laptop, "Device Info", log['device'] ?? 'Unknown Device'),
              _buildDetailRow(Icons.wifi, "IP Address", log['ip'] ?? 'Unknown IP'),

              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF0F172A)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                  child: Text("Close", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.w600)),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 2),
              Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
            ],
          )
        ],
      ),
    );
  }
}