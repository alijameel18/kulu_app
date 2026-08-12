import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:toastification/toastification.dart';

class AssignBranchManagerScreen extends StatefulWidget {
  const AssignBranchManagerScreen({super.key});

  @override
  State<AssignBranchManagerScreen> createState() => _AssignBranchManagerScreenState();
}

class _AssignBranchManagerScreenState extends State<AssignBranchManagerScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  int _selectedTabIndex = 0;
  String _searchQuery = "";

  final Color kPrimary = const Color(0xFF4F46E5);
  final Color kNavy = const Color(0xFF0F172A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Branch Assignments",
            style: GoogleFonts.plusJakartaSans(
                color: kNavy, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: Column(
        children: [
          // 1. Search Bar
          Padding(
            padding: const EdgeInsets.all(20),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search branch name...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
          ),

          // 2. Tabs
          _buildCustomTabs(),
          const SizedBox(height: 16),

          // 3. Dynamic List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection('branches').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var branches = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = (data['name'] ?? "").toString().toLowerCase();

                  // Helper to check vacancy
                  bool isVacant = data['managerId'] == null ||
                      data['managerId'].toString().trim().isEmpty;

                  bool matchesSearch = name.contains(_searchQuery);

                  if (_selectedTabIndex == 1) return matchesSearch && isVacant;
                  if (_selectedTabIndex == 2) return matchesSearch && !isVacant;
                  return matchesSearch;
                }).toList();

                if (branches.isEmpty) {
                  return Center(
                    child: Text("No branches found",
                        style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: branches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (ctx, index) => _buildBranchCard(branches[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- CARD WIDGET ---
  Widget _buildBranchCard(QueryDocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    bool isVacant = data['managerId'] == null || data['managerId'].toString().trim().isEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 15,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: isVacant
                  ? Colors.orange.withOpacity(0.1)
                  : kPrimary.withOpacity(0.1),
              child: Icon(Icons.storefront_rounded,
                  color: isVacant ? Colors.orange : kPrimary),
            ),
            title: Text(data['name'] ?? "Branch Name",
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
            subtitle: Text(
                "Code: ${data['code'] ?? data['branchId'] ?? doc.id.replaceAll('br_', '').toUpperCase()}",
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          Padding(
            padding: const EdgeInsets.all(12),
            child: isVacant
                ? _buildVacantFooter(doc.id, data['name'] ?? "Unknown")
                : _buildActiveManagerFooter(data),
          ),
        ],
      ),
    );
  }

  Widget _buildVacantFooter(String branchId, String branchName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text("Position Vacant",
            style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 12)),
        ElevatedButton(
          onPressed: () => _showCandidateSheet(context, branchId, branchName),
          style: ElevatedButton.styleFrom(
            backgroundColor: kNavy,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          child: const Text("Assign", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  Widget _buildActiveManagerFooter(Map<String, dynamic> data) {
    return Row(
      children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 16),
        const SizedBox(width: 6),
        Text("Mgr: ${data['managerName']}",
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold, fontSize: 13)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6)
          ),
          child: const Text("Active",
              style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  // --- 🚀 CANDIDATE SHEET (STRICTLY FILTERED) ---
  void _showCandidateSheet(BuildContext context, String branchId, String branchName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Assign Manager",
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    Text("Available for $branchName",
                        style: const TextStyle(color: Colors.grey)),
                  ],
                ),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)
                )
              ],
            ),
            const SizedBox(height: 20),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                // 1. Get ALL users with role "Branch Manager"
                stream: _db.collection('users')
                    .where('role', isEqualTo: 'Branch Manager')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return _buildEmptyState("No Branch Managers found.");
                  }

                  // 2. 🔥 STRICT FILTERING LOGIC
                  // We iterate through all managers and REMOVE anyone who already has a branch assigned.
                  var candidates = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;

                    // Check if 'assignedBranchId' exists and has a value
                    dynamic assignedId = data['assignedBranchId'];

                    // If assignedId is NOT null AND NOT empty string -> User is Busy.
                    bool isAlreadyAssigned = assignedId != null && assignedId.toString().trim().isNotEmpty;

                    // If they are assigned, return false (exclude them).
                    // If they are NOT assigned, return true (include them).
                    return !isAlreadyAssigned;
                  }).toList();

                  if (candidates.isEmpty) {
                    return _buildEmptyState("All managers are already assigned.");
                  }

                  return ListView.separated(
                    itemCount: candidates.length,
                    separatorBuilder: (_,__) => const Divider(),
                    itemBuilder: (context, index) {
                      var candData = candidates[index].data() as Map<String, dynamic>;
                      String name = candData['name'] ?? "Unknown";
                      String email = candData['email'] ?? "";

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: kPrimary.withOpacity(0.1),
                          child: Text(name.isNotEmpty ? name[0].toUpperCase() : "U",
                              style: TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(email),
                        trailing: ElevatedButton(
                          onPressed: () => _finalizeAssignment(
                              branchId, branchName, candidates[index].id, name),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimary,
                            shape: const CircleBorder(),
                            padding: const EdgeInsets.all(12),
                          ),
                          child: const Icon(Icons.add, color: Colors.white),
                        ),
                      );
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off_outlined, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(msg, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  // 🚀 UPDATE DATABASE
  Future<void> _finalizeAssignment(
      String bId, String bName, String mId, String mName) async {

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator())
    );

    try {
      WriteBatch batch = _db.batch();

      // 1. Update the Branch: Set the manager ID
      batch.update(_db.collection('branches').doc(bId), {
        'managerId': mId,
        'managerName': mName,
      });

      // 2. Update the User: Set the Assigned Branch ID
      // 🔥 This is CRITICAL. This update triggers the StreamBuilder filter in the next screen.
      batch.update(_db.collection('users').doc(mId), {
        'assignedBranchId': bId,
        'assignedBranchName': bName,
      });

      await batch.commit();

      if(mounted) {
        Navigator.pop(context); // Close loading
        Navigator.pop(context); // Close sheet

        // toastification.show(
        //   context: context,
        //   type: ToastificationType.success,
        //   title: const Text("Success"),
        //   description: Text("$mName assigned to $bName"),
        //   autoCloseDuration: const Duration(seconds: 3),
        // );
      }
    } catch (e) {
      if(mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red)
        );
      }
    }
  }

  Widget _buildCustomTabs() {
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(25)),
      child: Row(
        children: ["All", "Vacant", "Active"].asMap().entries.map((e) {
          bool sel = _selectedTabIndex == e.key;
          return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTabIndex = e.key),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      color: sel ? kPrimary : Colors.transparent,
                      borderRadius: BorderRadius.circular(20)),
                  child: Center(
                      child: Text(e.value,
                          style: TextStyle(
                              color: sel ? Colors.white : Colors.grey,
                              fontWeight: FontWeight.bold))),
                ),
              ));
        }).toList(),
      ),
    );
  }
}