import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class VerifyMemberScreen extends StatefulWidget {
  const VerifyMemberScreen({Key? key}) : super(key: key);

  @override
  _VerifyMemberScreenState createState() => _VerifyMemberScreenState();
}

class _VerifyMemberScreenState extends State<VerifyMemberScreen> with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _searchQuery = "";
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- 1. IMAGE VIEWER FUNCTION (NEW) ---
  void _viewDocument(BuildContext context, String title, String url) {
    if (url.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(10),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The Image with Zoom capability
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InteractiveViewer(
                  panEnabled: true,
                  boundaryMargin: const EdgeInsets.all(20),
                  minScale: 0.5,
                  maxScale: 4,
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(20),
                      child: const Text("Error loading image. Link might be broken."),
                    ),
                  ),
                ),
              ),
              // Close Button
              Positioned(
                top: 10,
                right: 10,
                child: CircleAvatar(
                  backgroundColor: Colors.black.withOpacity(0.7),
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
              ),
              // Title Tag
              Positioned(
                bottom: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Member Approvals",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF0D9488),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF0D9488),
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "Pending"),
            Tab(text: "History"),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search Name or Phone...",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          // Tabs Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMemberList(isHistory: false), // Pending Tab
                _buildMemberList(isHistory: true),  // History Tab
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberList({required bool isHistory}) {
    Query query = _firestore.collection('members');

    if (isHistory) {
      // Fetch Verified and Rejected for history
      query = query.where('status', whereIn: ['Verified', 'Rejected']);
    } else {
      // Fetch only Pending for main tab
      query = query.where('status', isEqualTo: 'Pending Verification');
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF0D9488)));
        }

        // Filter locally based on search
        var docs = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;
          String name = (data['fullName'] ?? '').toString().toLowerCase();
          String phone = (data['phone'] ?? '').toString().toLowerCase();
          return name.contains(_searchQuery) || phone.contains(_searchQuery);
        }).toList();

        // Sort: Newest verified/rejected first for history
        if (isHistory) {
          docs.sort((a, b) {
            var dataA = a.data() as Map<String, dynamic>;
            var dataB = b.data() as Map<String, dynamic>;
            Timestamp? timeA = dataA['verifiedAt'] as Timestamp?;
            Timestamp? timeB = dataB['verifiedAt'] as Timestamp?;
            if (timeA == null) return 1;
            if (timeB == null) return -1;
            return timeB.compareTo(timeA);
          });
        }

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(isHistory ? Icons.history : Icons.check_circle_outline, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 10),
                Text(isHistory ? "No history records" : "No pending approvals", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            return isHistory
                ? _buildHistoryCard(docs[index])
                : _buildMemberCard(docs[index]);
          },
        );
      },
    );
  }

  Widget _buildMemberCard(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return InkWell(
      onTap: () => _showMemberDetailsDialog(doc.id, data, isReadOnly: false),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Column(
          children: [
            _buildCardHeader(data),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showRejectDialog(doc.id, data['fullName']),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text("Reject"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _showApproveDialog(doc.id, data['fullName']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                      child: const Text("Approve", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    bool isApproved = data['status'] == 'Verified';

    return InkWell(
      onTap: () => _showMemberDetailsDialog(doc.id, data, isReadOnly: true),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isApproved ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Stack(
              children: [
                _buildCardHeader(data),
                Positioned(
                  top: 16, right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isApproved ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isApproved ? "Approved" : "Rejected",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 10, fontWeight: FontWeight.bold,
                          color: isApproved ? Colors.green[800] : Colors.red[800]
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (!isApproved && data['rejectionReason'] != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16,0,16,16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                child: Text("Reason: ${data['rejectionReason']}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.red)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardHeader(Map<String, dynamic> data) {
    String name = data['fullName'] ?? 'Unknown';
    String phone = data['phone'] ?? 'N/A';
    String address = data['address'] ?? 'No Address';
    String regBy = data['registeredBy'] != null
        ? "Reg ID: ...${data['registeredBy'].toString().substring(0,5)}"
        : 'Unknown';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFF1F5F9),
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
                const SizedBox(height: 4),
                Text("$phone • $address",
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    regBy,
                    style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF475569)),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- MEMBER DETAILS POPUP ---
  void _showMemberDetailsDialog(String docId, Map<String, dynamic> data, {required bool isReadOnly}) {

    String formattedDate = "Unknown";
    if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
      formattedDate = DateFormat('dd MMM yyyy').format((data['createdAt'] as Timestamp).toDate());
    }

    Map<String, dynamic> kycFiles = data['kycFiles'] != null ? data['kycFiles'] as Map<String, dynamic> : {};

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 650),
          child: Column(
            children: [
              // Popup Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF0F172A),
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(data['fullName'] ?? "Details", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
                  ],
                ),
              ),

              // Scrollable Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle("Personal Info"),
                      _buildDetailRow("Gender", data['gender']),
                      _buildDetailRow("DOB", data['dob']),
                      _buildDetailRow("Phone", data['phone']),
                      _buildDetailRow("Address", data['address']),
                      _buildDetailRow("Registered Date", formattedDate),

                      const Divider(height: 30),
                      _buildSectionTitle("Bank Details"),
                      _buildDetailRow("Bank Account", data['bankAccount']),
                      _buildDetailRow("IFSC Code", data['ifsc']),
                      _buildDetailRow("Address Proof Type", data['addressProofType']),

                      const Divider(height: 30),
                      _buildSectionTitle("KYC Documents"),
                      const SizedBox(height: 10),

                      if (kycFiles.isEmpty)
                        const Text("No documents uploaded", style: TextStyle(color: Colors.grey)),

                      // --- FIXED: DOCUMENT VIEWER LOOP ---
                      ...kycFiles.entries.map((entry) {
                        String label = entry.key.replaceAll('_', ' ').capitalize();
                        String url = entry.value.toString();

                        return InkWell(
                          onTap: () => _viewDocument(context, label, url), // CLICK TO VIEW
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade200)
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.image, size: 24, color: Color(0xFF0D9488)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      Text("Tap to view", style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.visibility, size: 20, color: Color(0xFF0F172A)),
                                  onPressed: () => _viewDocument(context, label, url), // CLICK ICON TO VIEW
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),

              // Actions Footer (Only if Pending)
              if (!isReadOnly)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () { Navigator.pop(context); _showRejectDialog(docId, data['fullName']); },
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.redAccent),
                              padding: const EdgeInsets.symmetric(vertical: 14)
                          ),
                          child: const Text("Reject"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () { Navigator.pop(context); _showApproveDialog(docId, data['fullName']); },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0D9488),
                              padding: const EdgeInsets.symmetric(vertical: 14)
                          ),
                          child: const Text("Approve", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0D9488))),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey[600]))),
          Expanded(child: Text(value ?? "N/A", style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)))),
        ],
      ),
    );
  }

  // --- ACTIONS ---
  void _showApproveDialog(String docId, String? name) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Approve Member?"),
          content: Text("Are you sure you want to verify $name? This will notify the Field Officer."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () { Navigator.pop(ctx); _updateStatus(docId, "Verified", null); },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text("Confirm", style: TextStyle(color: Colors.white)),
            )
          ],
        )
    );
  }

  void _showRejectDialog(String docId, String? name) {
    TextEditingController controller = TextEditingController();
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Reject Member?"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Reason for rejection (Field Officer will see this):"),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: "E.g. Blurred Image, Incorrect Name",
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                if(controller.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a reason")));
                  return;
                }
                Navigator.pop(ctx);
                _updateStatus(docId, "Rejected", controller.text.trim());
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Reject", style: TextStyle(color: Colors.white)),
            )
          ],
        )
    );
  }

  // --- 2. STATUS UPDATE FOR FIELD OFFICER ---
  Future<void> _updateStatus(String docId, String status, String? reason) async {
    try {
      // This data structure ensures the Field Officer app knows:
      // 1. Status is no longer 'Pending Verification'
      // 2. If Rejected, what the reason is.
      Map<String, dynamic> data = {
        'status': status,
        'verifiedAt': FieldValue.serverTimestamp()
      };

      if (reason != null) {
        data['rejectionReason'] = reason;
      }

      await _firestore.collection('members').doc(docId).update(data);

      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Member $status successfully"),
              backgroundColor: status == "Verified" ? Colors.green : Colors.red
          )
      );
    } catch (e) {
      debugPrint("Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }
}

// Helper to capitalize strings
extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}