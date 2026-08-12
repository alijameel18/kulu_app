import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'add_officer_screen.dart';

class ManageFieldOfficersScreen extends StatefulWidget {
  const ManageFieldOfficersScreen({Key? key}) : super(key: key);

  @override
  _ManageFieldOfficersScreenState createState() => _ManageFieldOfficersScreenState();
}

class _ManageFieldOfficersScreenState extends State<ManageFieldOfficersScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = "";
  String? _myBranchId;
  String? _myBranchName;
  bool _isInitLoading = true;

  // --- Theme Colors ---
  final Color navy = const Color(0xFF0F172A);
  final Color indigo = const Color(0xFF4338CA);
  final Color slateBG = const Color(0xFFF8FAFC);
  final Color slateText = const Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _loadManagerContext();
  }

  Future<void> _loadManagerContext() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        var query = await _db.collection('users').where('uid', isEqualTo: user.uid).limit(1).get();
        if (query.docs.isNotEmpty) {
          var data = query.docs.first.data();
          setState(() {
            _myBranchId = data['assignedBranchId'];
            _myBranchName = data['assignedBranchName'];
            _isInitLoading = false;
          });
        }
      }
    } catch (e) {
      setState(() => _isInitLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitLoading) {
      return Scaffold(backgroundColor: slateBG, body: const Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: slateBG,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: navy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Field Team Overview",
            style: GoogleFonts.plusJakartaSans(color: navy, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('users')
            .where('role', isEqualTo: 'Field Officer')
            .where('assignedBranchId', isEqualTo: _myBranchId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          var allDocs = snapshot.data!.docs;
          int total = allDocs.length;
          int active = allDocs.where((d) => d['status'] == 'Active').length;
          int onLeave = allDocs.where((d) => d['status'] == 'On Leave').length;

          var filteredList = allDocs.where((doc) {
            var name = doc['name'].toString().toLowerCase();
            return name.contains(_searchQuery.toLowerCase());
          }).toList();

          return Column(
            children: [
              _buildModernSummary(total, active, onLeave),
              _buildSearchBar(),
              Expanded(
                child: filteredList.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    var data = filteredList[index].data() as Map<String, dynamic>;
                    return _buildOfficerCard(data);
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: navy,
        elevation: 4,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: Text("ADD OFFICER", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, letterSpacing: 1)),
        onPressed: () {
          if (_myBranchId != null) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => AddOfficerScreen(
              branchId: _myBranchId!,
              branchName: _myBranchName!,
            )));
          }
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 RE-DESIGNED COMPONENTS
  // ---------------------------------------------------------------------------

  Widget _buildModernSummary(int total, int active, int leave) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          _statTile("Total", total.toString(), Colors.blue, Icons.groups_rounded),
          const SizedBox(width: 12),
          _statTile("Active", active.toString(), Colors.green, Icons.bolt_rounded),
          const SizedBox(width: 12),
          _statTile("Leave", leave.toString(), Colors.orange, Icons.event_busy_rounded),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: navy.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 8),
            Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
            Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: slateText)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: "Search by officer name...",
          hintStyle: TextStyle(color: slateText, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, color: slateText, size: 20),
          filled: true,
          fillColor: const Color(0xFFF1F5F9),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _buildOfficerCard(Map<String, dynamic> data) {
    String name = data['name'] ?? "Officer";
    String route = data['assignedArea'] ?? "Route Unassigned";
    String status = data['status'] ?? "Active";
    num cash = data['cash_in_hand'] ?? 0;
    bool isOnline = status == 'Active';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: navy.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: indigo.withOpacity(0.1),
                child: Text(name[0].toUpperCase(),
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: indigo, fontSize: 22)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: navy)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.map_rounded, size: 14, color: slateText),
                        const SizedBox(width: 4),
                        Expanded(child: Text(route, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: slateText, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(isOnline),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("CASH HOLDING", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w800, color: slateText, letterSpacing: 0.5)),
                  const SizedBox(height: 4),
                  Text("₹ $cash", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w900, color: cash > 40000 ? Colors.red : navy)),
                ],
              ),
              Row(
                children: [
                  _actionIconButton(Icons.call_rounded, Colors.blue, () {}),
                  const SizedBox(width: 10),
                  _actionIconButton(Icons.chat_bubble_rounded, Colors.teal, () {}),
                  const SizedBox(width: 10),
                  _actionIconButton(Icons.near_me_rounded, indigo, () {}),
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(active ? "ONLINE" : "OFFLINE",
          style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w800, color: active ? const Color(0xFF166534) : slateText)),
    );
  }

  Widget _actionIconButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search_rounded, size: 64, color: navy.withOpacity(0.05)),
          const SizedBox(height: 16),
          Text("No Team Members Found", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: slateText)),
        ],
      ),
    );
  }
}