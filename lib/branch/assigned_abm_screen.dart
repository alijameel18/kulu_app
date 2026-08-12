import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'add_abm_screen.dart';

class AssignedABMScreen extends StatefulWidget {
  const AssignedABMScreen({Key? key}) : super(key: key);

  @override
  _AssignedABMScreenState createState() => _AssignedABMScreenState();
}

class _AssignedABMScreenState extends State<AssignedABMScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Dynamic Data
  List<Map<String, dynamic>> _abmList = [];
  bool _isLoading = true;
  String _branchId = "";
  String _branchName = "";
  String _districtId = "";
  int _totalFOs = 0;
  int _totalActiveLoans = 0;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchBranchAndABMs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 🔥 FETCH BRANCH INFO & ABMs DYNAMICALLY - IMPROVED
  // ---------------------------------------------------------------------------
  Future<void> _fetchBranchAndABMs() async {
    setState(() => _isLoading = true);

    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null || currentUser.email == null) {
        throw "No authenticated user";
      }

      print("🔍 Current User: ${currentUser.email}");

      // 1. Get current user's info
      QuerySnapshot userQuery = await _db
          .collection('users')
          .where('email', isEqualTo: currentUser.email)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        throw "User document not found";
      }

      Map<String, dynamic> userData = userQuery.docs.first.data() as Map<String, dynamic>;
      String userRole = userData['role'] ?? '';

      print("👤 User Role: $userRole");

      // 2. Determine branch/district based on role
      if (userRole == 'Branch Manager') {
        // For Branch Manager: Find their branch
        if (userData.containsKey('assignedBranchId')) {
          _branchId = userData['assignedBranchId'];
        } else {
          // Try to find branch where this user is the manager
          QuerySnapshot branchQuery = await _db
              .collection('branches')
              .where('managerId', isEqualTo: currentUser.uid)
              .limit(1)
              .get();

          if (branchQuery.docs.isNotEmpty) {
            _branchId = branchQuery.docs.first.id;
            Map<String, dynamic> branchData = branchQuery.docs.first.data() as Map<String, dynamic>;
            _branchName = branchData['name'] ?? branchData['branchName'] ?? '';
          }
        }

        // Fetch branch name
        if (_branchId.isNotEmpty && _branchName.isEmpty) {
          DocumentSnapshot branchDoc = await _db.collection('branches').doc(_branchId).get();
          if (branchDoc.exists) {
            Map<String, dynamic> branchData = branchDoc.data() as Map<String, dynamic>;
            _branchName = branchData['name'] ?? branchData['branchName'] ?? '';
            _districtId = branchData['districtId'] ?? '';
          }
        }

        print("🏢 Branch ID: $_branchId | Branch Name: $_branchName");

      } else if (userRole == 'District Manager') {
        // For District Manager: Find their district
        QuerySnapshot memberQuery = await _db
            .collection('members')
            .where('uid', isEqualTo: currentUser.uid)
            .limit(1)
            .get();

        if (memberQuery.docs.isNotEmpty) {
          Map<String, dynamic> memberData = memberQuery.docs.first.data() as Map<String, dynamic>;
          _districtId = memberData['districtId'] ?? '';
        }

        if (_districtId.isEmpty) {
          // Try districts collection
          QuerySnapshot districtQuery = await _db
              .collection('districts')
              .where('managerId', isEqualTo: currentUser.uid)
              .limit(1)
              .get();

          if (districtQuery.docs.isNotEmpty) {
            _districtId = districtQuery.docs.first.id;
          }
        }

        print("📍 District ID: $_districtId");
      }

      // 3. Fetch ABMs
      await _fetchABMs();

    } catch (e) {
      print("❌ Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchABMs() async {
    try {
      List<QuerySnapshot> abmQueries = [];

      // METHOD 1: Search by branchId
      if (_branchId.isNotEmpty) {
        print("🔍 Searching ABMs by branchId: $_branchId");
        QuerySnapshot query1 = await _db
            .collection('members')
            .where('branchId', isEqualTo: _branchId)
            .where('role', isEqualTo: 'ABM')
            .get();
        abmQueries.add(query1);
        print("   Found ${query1.docs.length} ABMs");
      }

      // METHOD 2: Search by districtId
      if (_districtId.isNotEmpty && abmQueries.isEmpty) {
        print("🔍 Searching ABMs by districtId: $_districtId");
        QuerySnapshot query2 = await _db
            .collection('members')
            .where('districtId', isEqualTo: _districtId)
            .where('role', isEqualTo: 'ABM')
            .get();
        abmQueries.add(query2);
        print("   Found ${query2.docs.length} ABMs");
      }

      // METHOD 3: Get all users with role ABM and filter manually
      if (abmQueries.isEmpty || abmQueries.first.docs.isEmpty) {
        print("🔍 Searching all users with role ABM");
        QuerySnapshot query3 = await _db
            .collection('users')
            .where('role', isEqualTo: 'ABM')
            .get();

        print("   Found ${query3.docs.length} ABM users");

        // Now fetch their member records
        for (var userDoc in query3.docs) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          String uid = userData['uid'] ?? userDoc.id;

          QuerySnapshot memberQuery = await _db
              .collection('members')
              .where('uid', isEqualTo: uid)
              .limit(1)
              .get();

          if (memberQuery.docs.isNotEmpty) {
            await _processABM(memberQuery.docs.first, userData);
          } else {
            // No member record, create from user data
            await _processABMFromUser(userDoc);
          }
        }

        setState(() {});
        return;
      }

      // Process ABMs from members collection
      if (abmQueries.isNotEmpty) {
        for (var doc in abmQueries.first.docs) {
          await _processABM(doc, null);
        }
      }

      setState(() {});
      print("✅ Total ABMs loaded: ${_abmList.length}");

    } catch (e) {
      print("❌ Error fetching ABMs: $e");
    }
  }

  Future<void> _processABM(DocumentSnapshot doc, Map<String, dynamic>? existingUserData) async {
    try {
      Map<String, dynamic> abmData = doc.data() as Map<String, dynamic>;
      String uid = abmData['uid'] ?? '';

      // Fetch user details
      String abmName = 'Unknown';
      String abmEmail = '';
      String abmPhone = '';
      String empId = abmData['empId'] ?? 'ABM-${doc.id.substring(0, 6)}';

      if (existingUserData != null) {
        abmName = existingUserData['name'] ?? 'Unknown';
        abmEmail = existingUserData['email'] ?? '';
        abmPhone = existingUserData['phone'] ?? '';
        empId = existingUserData['empId'] ?? empId;
      } else if (uid.isNotEmpty) {
        QuerySnapshot userQuery = await _db
            .collection('users')
            .where('uid', isEqualTo: uid)
            .limit(1)
            .get();

        if (userQuery.docs.isNotEmpty) {
          Map<String, dynamic> userData = userQuery.docs.first.data() as Map<String, dynamic>;
          abmName = userData['name'] ?? 'Unknown';
          abmEmail = userData['email'] ?? '';
          abmPhone = userData['phone'] ?? '';
          empId = userData['empId'] ?? empId;
        }
      }

      // Count FOs (simplified - just count, don't fetch loans yet for performance)
      int fosManaged = 0;
      try {
        QuerySnapshot foQuery = await _db
            .collection('members')
            .where('abmId', isEqualTo: doc.id)
            .where('role', isEqualTo: 'Field Officer')
            .get();
        fosManaged = foQuery.docs.length;
        _totalFOs += fosManaged;
      } catch (e) {
        print("   Could not count FOs: $e");
      }

      _abmList.add({
        'id': doc.id,
        'documentId': doc.id,
        'name': abmName,
        'empId': empId,
        'image': 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(abmName)}&background=2563EB&color=fff',
        'email': abmEmail,
        'phone': abmPhone,
        'fos_managed': fosManaged,
        'active_loans': 0, // Will be updated if needed
        'collection_rate': 0.85, // Default placeholder
        'status': abmData['status'] ?? 'Active',
        'uid': uid,
      });

    } catch (e) {
      print("❌ Error processing ABM: $e");
    }
  }

  Future<void> _processABMFromUser(DocumentSnapshot userDoc) async {
    try {
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

      _abmList.add({
        'id': userDoc.id,
        'documentId': userDoc.id,
        'name': userData['name'] ?? 'Unknown',
        'empId': userData['empId'] ?? 'ABM-${userDoc.id.substring(0, 6)}',
        'image': 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(userData['name'] ?? 'ABM')}&background=2563EB&color=fff',
        'email': userData['email'] ?? '',
        'phone': userData['phone'] ?? '',
        'fos_managed': 0,
        'active_loans': 0,
        'collection_rate': 0.0,
        'status': userData['status'] ?? 'Active',
        'uid': userData['uid'] ?? userDoc.id,
      });
    } catch (e) {
      print("❌ Error processing ABM from user: $e");
    }
  }

  List<Map<String, dynamic>> _getFilteredABMs() {
    if (_searchController.text.isEmpty) {
      return _abmList;
    }

    String query = _searchController.text.toLowerCase();
    return _abmList.where((abm) {
      return abm['name'].toLowerCase().contains(query) ||
          abm['empId'].toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> filteredABMs = _getFilteredABMs();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E3A8A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "My ABM Team",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF1E3A8A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF64748B)),
            onPressed: () {
              setState(() {
                _abmList.clear();
                _totalFOs = 0;
                _totalActiveLoans = 0;
              });
              _fetchBranchAndABMs();
            },
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // 1. SUMMARY METRICS
          _buildSummaryHeader(),

          // 2. SEARCH BAR
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: "Search by Name or ID...",
                hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400),
                prefixIcon: Icon(Icons.search, color: Colors.grey.shade400),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // 3. ABM LIST
          Expanded(
            child: filteredABMs.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    "No ABMs found",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Tap + to add an ABM",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            )
                : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: filteredABMs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) => _buildABMCard(filteredABMs[index]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1E3A8A),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddAbmScreen(
                branchId: _branchId.isNotEmpty ? _branchId : "default_branch",
                branchName: _branchName.isNotEmpty ? _branchName : "Default Branch",
              ),
            ),
          ).then((_) {
            // Refresh after adding
            setState(() {
              _abmList.clear();
              _totalFOs = 0;
            });
            _fetchBranchAndABMs();
          });
        },
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildSummaryHeader() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildHeaderStat("Total ABMs", "${_abmList.length}"),
          Container(height: 30, width: 1, color: Colors.grey.shade200),
          _buildHeaderStat("Field Officers", "$_totalFOs"),
          Container(height: 30, width: 1, color: Colors.grey.shade200),
          _buildHeaderStat("Active Loans", "$_totalActiveLoans"),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E3A8A),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildABMCard(Map<String, dynamic> data) {
    bool isOnLeave = data['status'] == 'On Leave';
    bool isLowPerf = data['collection_rate'] < 0.8;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: const Color(0xFF2563EB),
                      child: Text(
                        data['name'].isNotEmpty ? data['name'][0].toUpperCase() : 'A',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: isOnLeave ? Colors.orange : Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              data['name'],
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          if (isOnLeave)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                "On Leave",
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            )
                        ],
                      ),
                      Text(
                        data['empId'],
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.groups_outlined, size: 14, color: Colors.blue.shade700),
                          const SizedBox(width: 4),
                          Text(
                            "${data['fos_managed']} FOs",
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Icon(Icons.assignment_turned_in_outlined, size: 14, color: Colors.blue.shade700),
                          const SizedBox(width: 4),
                          Text(
                            "${data['active_loans']} Loans",
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Collection Rate",
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      "${(data['collection_rate'] * 100).toInt()}%",
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isLowPerf ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: data['collection_rate'].clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation(
                      isLowPerf ? Colors.red : const Color(0xFF2563EB),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: data['phone'].isNotEmpty
                        ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Calling ${data['phone']}...")),
                      );
                    }
                        : null,
                    icon: const Icon(Icons.phone_outlined, size: 16),
                    label: const Text("Call"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Chat with ${data['name']}...")),
                      );
                    },
                    icon: const Icon(Icons.message_outlined, size: 16),
                    label: const Text("Chat"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}