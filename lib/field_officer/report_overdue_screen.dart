import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ReportOverdueScreen extends StatefulWidget {
  const ReportOverdueScreen({super.key});

  @override
  State<ReportOverdueScreen> createState() => _ReportOverdueScreenState();
}

class _ReportOverdueScreenState extends State<ReportOverdueScreen> {
  // 1. Reference to the Firestore collection
  // Ensure the collection name matches exactly what is in your Firebase Console (left column)
  final CollectionReference _membersRef = FirebaseFirestore.instance.collection('members');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Report Defaulters",
            style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF0E0D0D),
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ),
      // 2. StreamBuilder handles real-time data updates
      body: StreamBuilder<QuerySnapshot>(
        // Query: Get members where outstanding amount is greater than 0
        // You can add .where('assignedBranchId', isEqualTo: 'br_cognizant') to filter by branch
        stream: _membersRef
            .where('outstandingAmount', isGreaterThan: 0)
            .snapshots(),
        builder: (context, snapshot) {
          // A. Loading State
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // B. Error State
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // C. Data Processing
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No overdue members found."));
          }

          final docs = snapshot.data!.docs;

          // Calculate Dynamic Header Stats
          int criticalCount = 0;
          for (var doc in docs) {
            // Calculate days overdue dynamically from Timestamp
            final data = doc.data() as Map<String, dynamic>;
            Timestamp? dueTimestamp = data['dueDate']; // Ensure this field exists in DB
            int days = 0;
            if(dueTimestamp != null) {
              days = DateTime.now().difference(dueTimestamp.toDate()).inDays;
            }
            if (days > 60) criticalCount++;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. HERO ALERT CARD (Dynamic Stats)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B0909), Color(0xFFDC0C0C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF0C0B0B).withOpacity(0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 8))
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.warning_amber_rounded,
                            color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Action Required",
                              style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text("$criticalCount Critical Cases",
                              style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                        ],
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 2. LIST HEADER
                Text("Overdue Members",
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A))),
                const SizedBox(height: 12),

                // 3. LIST OF DEFAULTERS (Mapped from Firestore Docs)
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final docId = docs[index].id; // The document ID (e.g., mem_bharath...)

                    return _buildDefaulterCard(data, docId, context);
                  },
                ),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🚨 DEFAULTER CARD
  // ---------------------------------------------------------------------------
  Widget _buildDefaulterCard(Map<String, dynamic> data, String docId, BuildContext context) {
    // 1. Safe Data Extraction (Handle nulls)
    String name = data['name'] ?? 'Unknown Member';
    // Use docId or a specific 'memberId' field if it exists
    String displayId = data['uid'] ?? docId;

    // Convert Firestore numbers to Display format
    double amount = double.tryParse(data['outstandingAmount'].toString()) ?? 0.0;

    // Calculate Days Overdue from Timestamp
    int days = 0;
    if (data['dueDate'] != null && data['dueDate'] is Timestamp) {
      DateTime dueDate = (data['dueDate'] as Timestamp).toDate();
      days = DateTime.now().difference(dueDate).inDays;
      if (days < 0) days = 0; // Not overdue yet
    }

    // Determine Risk Color
    Color riskColor = days > 60 ? const Color(0xFFB91C1C) : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 8,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12)),
                child: Center(
                  child: Text(
                      name.isNotEmpty ? name.substring(0, 1).toUpperCase() : "?",
                      style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: const Color(0xFF121111))),
                ),
              ),
              const SizedBox(width: 16),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: const Color(0xFF0F172A))),
                    Text("ID: $displayId",
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: riskColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text("$days Days Overdue",
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: riskColor)),
                    )
                  ],
                ),
              ),

              // Amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("Outstanding",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 10, color: Colors.grey)),
                  Text("₹ ${amount.toStringAsFixed(0)}",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A))),
                ],
              )
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    // Add Launch Url Logic here for phone call
                  },
                  icon: const Icon(Icons.call, size: 16, color: Colors.black87),
                  label: Text("Call",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 12, color: Colors.black87)),
                  style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey.shade300)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showReportSheet(context, name),
                  icon: const Icon(Icons.report_problem_outlined,
                      size: 16, color: Colors.white),
                  label: Text("Report",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B0A0A), // Dark Red
                    elevation: 0,
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📝 BOTTOM SHEET: REPORT FORM (Kept mostly same, logic passes name)
  // ---------------------------------------------------------------------------
  void _showReportSheet(BuildContext context, String name) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 24,
            right: 24,
            top: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Report Default",
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A))),
            Text("For member: $name",
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 20),
            Text("Reason for Non-Payment",
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
              items: [
                "Medical Issue",
                "Loss of Income",
                "Willful Default",
                "Out of Station",
                "Others"
              ]
                  .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(e,
                      style: GoogleFonts.plusJakartaSans(fontSize: 14))))
                  .toList(),
              onChanged: (v) {},
              hint: Text("Select Reason",
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, color: Colors.grey)),
            ),
            const SizedBox(height: 16),
            Text("Remarks / Evidence",
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Add details or visit summary...",
                hintStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 14, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text("Report Submitted to Branch Manager"),
                      backgroundColor: Colors.redAccent));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF272323),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text("Submit Report",
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }
}