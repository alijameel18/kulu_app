import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AssignZoneScreen extends StatefulWidget {
  const AssignZoneScreen({super.key});

  @override
  State<AssignZoneScreen> createState() => _AssignZoneScreenState();
}

class _AssignZoneScreenState extends State<AssignZoneScreen> {
  // Default placeholder image
  final String _defaultImage = 'https://images.unsplash.com/photo-1477959858617-67f85cf4f1df?q=80&w=2144&auto=format&fit=crop';

  // Loading state
  bool _isUpdating = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text("Zone Assignments",
            style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      // 🔥 1. STREAM ZONES FROM FIRESTORE
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('zones').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF0F172A)));
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error loading data", style: GoogleFonts.inter(color: Colors.red)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          var docs = snapshot.data!.docs;

          // Calculate Stats dynamically
          int totalZones = docs.length;
          int vacantZones = docs.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            return data['managerId'] == null || data['managerId'] == "";
          }).length;

          return Column(
            children: [
              // 2. DYNAMIC SUMMARY HEADER
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: Colors.white,
                child: Row(
                  children: [
                    _buildSummaryItem("Total Zones", "$totalZones", Colors.blue),
                    Container(height: 40, width: 1, color: Colors.grey.shade200, margin: const EdgeInsets.symmetric(horizontal: 20)),
                    _buildSummaryItem("Vacant", "$vacantZones", Colors.orange),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 3. ZONES LIST
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    String docId = docs[index].id;
                    return _buildZoneCard(data, docId);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.map_outlined, size: 60, color: Colors.grey),
          const SizedBox(height: 10),
          Text("No Zones Found", style: GoogleFonts.inter(color: Colors.grey)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🗺️ ZONE CARD
  // ---------------------------------------------------------------------------
  Widget _buildZoneCard(Map<String, dynamic> zone, String docId) {
    String managerName = zone['managerName'] ?? "";
    String? currentManagerId = zone['managerId'];
    bool isAssigned = (currentManagerId != null && currentManagerId.isNotEmpty);
    String imageUrl = zone['image'] ?? _defaultImage;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          // Image Header
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                child: Image.network(
                  imageUrl,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(height: 120, color: Colors.grey.shade300, child: const Center(child: Icon(Icons.image_not_supported, color: Colors.grey))),
                ),
              ),

              // Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                    ),
                  ),
                ),
              ),

              Positioned(
                bottom: 16, left: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(zone['name'] ?? "Unknown Zone", style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.white70, size: 14),
                        const SizedBox(width: 4),
                        Text(zone['code'] ?? "No Code", style: GoogleFonts.inter(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 12, right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isAssigned ? Colors.green : Colors.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAssigned ? "Active" : "Vacant",
                    style: GoogleFonts.inter(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            ],
          ),

          // Manager Details Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  height: 45, width: 45,
                  decoration: BoxDecoration(
                    color: isAssigned ? const Color(0xFFF1F5F9) : const Color(0xFFFFF7ED),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAssigned ? Icons.person : Icons.person_off_outlined,
                    color: isAssigned ? const Color(0xFF0F172A) : Colors.orange,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Zonal Manager", style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                      Text(
                        isAssigned ? managerName : "Not Assigned",
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isAssigned ? const Color(0xFF0F172A) : Colors.redAccent
                        ),
                      ),
                    ],
                  ),
                ),

                // Action Button
                TextButton(
                  onPressed: () {
                    _showAssignSheet(zone['name'] ?? "Zone", docId, currentManagerId);
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    isAssigned ? "Change" : "Assign",
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.inter(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 📝 DYNAMIC ASSIGNMENT SHEET
  // ---------------------------------------------------------------------------
  void _showAssignSheet(String zoneName, String zoneDocId, String? currentManagerId) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          height: 500,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Assign Manager", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))
                ],
              ),
              const SizedBox(height: 8),
              Text("Select a manager for $zoneName", style: GoogleFonts.inter(color: Colors.grey)),
              const SizedBox(height: 20),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('role', isEqualTo: 'Zonal Manager')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(child: Text("No Zonal Managers found", style: GoogleFonts.inter(color: Colors.grey)));
                      }

                      var managers = snapshot.data!.docs;

                      return ListView.separated(
                        itemCount: managers.length,
                        separatorBuilder: (c, i) => Divider(color: Colors.grey.shade100, height: 1),
                        itemBuilder: (ctx, i) {
                          var mgr = managers[i].data() as Map<String, dynamic>;
                          String mgrName = mgr['name'] ?? "Unknown";
                          String mgrId = managers[i].id;

                          // Check assignments
                          String? assignedZoneId = mgr['assignedZoneId'];
                          String? assignedZoneName = mgr['assignedZoneName'];

                          bool isCurrent = (mgrId == currentManagerId);
                          bool isAssignedToOther = (assignedZoneId != null && assignedZoneId.isNotEmpty && !isCurrent);

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(vertical: 4),
                            leading: CircleAvatar(
                                backgroundColor: isCurrent ? Colors.green.withOpacity(0.1) : const Color(0xFFF1F5F9),
                                child: Icon(Icons.person, size: 20, color: isCurrent ? Colors.green : Colors.black)
                            ),
                            title: Text(mgrName, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                            subtitle: isCurrent
                                ? Text("Currently Assigned", style: GoogleFonts.inter(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w500))
                                : isAssignedToOther
                                ? Text("Assigned to $assignedZoneName", style: GoogleFonts.inter(color: Colors.orange.shade800, fontSize: 12, fontWeight: FontWeight.w500))
                                : Text(mgr['email'] ?? "", style: GoogleFonts.inter(color: Colors.grey, fontSize: 12)),

                            trailing: isCurrent
                                ? const Icon(Icons.check_circle, color: Colors.green)
                                : ElevatedButton(
                              onPressed: _isUpdating ? null : () {
                                _handleAssignment(
                                    targetZoneId: zoneDocId,
                                    targetZoneName: zoneName,
                                    newManagerId: mgrId,
                                    newManagerName: mgrName,
                                    oldManagerId: currentManagerId,
                                    newManagerOldZoneId: assignedZoneId
                                );
                                Navigator.pop(ctx);
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F172A),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
                              ),
                              child: const Text("Select", style: TextStyle(color: Colors.white, fontSize: 12)),
                            ),
                          );
                        },
                      );
                    }
                ),
              )
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // ✅ CORRECTED TRANSACTION LOGIC (READ ALL -> THEN WRITE ALL)
  // ---------------------------------------------------------------------------
  Future<void> _handleAssignment({
    required String targetZoneId,
    required String targetZoneName,
    required String newManagerId,
    required String newManagerName,
    String? oldManagerId,
    String? newManagerOldZoneId
  }) async {

    setState(() => _isUpdating = true);

    // Feedback to user
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Processing Assignment..."), duration: Duration(milliseconds: 1000)));
    }

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {

        // --- 1. PREPARE REFERENCES ---
        DocumentReference targetZoneRef = FirebaseFirestore.instance.collection('zones').doc(targetZoneId);
        DocumentReference newMgrRef = FirebaseFirestore.instance.collection('users').doc(newManagerId);

        DocumentReference? oldMgrRef;
        if (oldManagerId != null && oldManagerId.isNotEmpty) {
          oldMgrRef = FirebaseFirestore.instance.collection('users').doc(oldManagerId);
        }

        DocumentReference? oldZoneRef;
        if (newManagerOldZoneId != null && newManagerOldZoneId.isNotEmpty) {
          oldZoneRef = FirebaseFirestore.instance.collection('zones').doc(newManagerOldZoneId);
        }

        // --- 2. READ PHASE (MUST DO ALL READS HERE FIRST) ---

        // Read New Manager & Target Zone
        DocumentSnapshot newMgrSnapshot = await transaction.get(newMgrRef);
        DocumentSnapshot targetZoneSnapshot = await transaction.get(targetZoneRef);

        // Read Old Manager (if exists)
        DocumentSnapshot? oldMgrSnapshot;
        if (oldMgrRef != null) {
          oldMgrSnapshot = await transaction.get(oldMgrRef);
        }

        // Read New Manager's Previous Zone (if exists)
        DocumentSnapshot? oldZoneSnapshot;
        if (oldZoneRef != null) {
          oldZoneSnapshot = await transaction.get(oldZoneRef);
        }

        // --- 3. VALIDATION PHASE ---
        if (!newMgrSnapshot.exists) throw Exception("New Manager does not exist in database!");
        if (!targetZoneSnapshot.exists) throw Exception("Target Zone does not exist in database!");

        // --- 4. WRITE PHASE (ALL UPDATES HAPPEN HERE) ---

        // Unassign Old Manager (Only if the user actually exists)
        if (oldMgrRef != null && oldMgrSnapshot != null && oldMgrSnapshot.exists) {
          transaction.update(oldMgrRef, {
            'assignedZoneId': null,
            'assignedZoneName': null
          });
        }

        // Vacate New Manager's Old Zone (Only if the zone actually exists)
        if (oldZoneRef != null && oldZoneSnapshot != null && oldZoneSnapshot.exists) {
          transaction.update(oldZoneRef, {
            'managerId': null,
            'managerName': ""
          });
        }

        // Assign New Manager
        transaction.update(newMgrRef, {
          'assignedZoneId': targetZoneId,
          'assignedZoneName': targetZoneName,
        });

        // Update Target Zone
        transaction.update(targetZoneRef, {
          'managerName': newManagerName,
          'managerId': newManagerId,
          'assignedAt': FieldValue.serverTimestamp(),
        });
      });

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Assigned $newManagerName to $targetZoneName"),
              backgroundColor: Colors.green,
            )
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if(mounted) setState(() => _isUpdating = false);
    }
  }
}