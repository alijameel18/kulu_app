import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class AssignDistrictsScreen extends StatefulWidget {
  const AssignDistrictsScreen({Key? key, required String zoneId}) : super(key: key);

  @override
  _AssignDistrictsScreenState createState() => _AssignDistrictsScreenState();
}

class _AssignDistrictsScreenState extends State<AssignDistrictsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  // Selection state
  String? _selectedManagerId;
  String? _selectedManagerName;
  final Set<String> _selectedDistrictIds = {};
  final Map<String, String> _selectedDistrictNames = {}; // To store names for the email
  String _searchQuery = "";
  bool _isSaving = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 📧 SMTP EMAIL LOGIC: Notify Manager of new Assignments
  // ---------------------------------------------------------------------------
  Future<void> _sendAssignmentEmail(String managerEmail, String managerName, List<String> districtNames) async {
    String username = 'alijameel2325@gmail.com';
    String appPassword = 'gicw qynv gnkg znsp';
    final smtpServer = gmail(username, appPassword);

    String districtsHtml = districtNames.map((name) => "<li>$name</li>").join("");

    final message = Message()
      ..from = Address(username, 'FinCore Zonal Operations')
      ..recipients.add(managerEmail)
      ..subject = 'New Territory Allocation: ${districtNames.length} Districts Assigned'
      ..html = '''
        <div style="font-family: sans-serif; padding: 20px; color: #333; max-width: 600px; border: 1px solid #eee; border-radius: 12px;">
          <h2 style="color: #4338CA;">Territory Update</h2>
          <p>Hello <b>$managerName</b>,</p>
          <p>Your regional administrator has updated your portfolio. You have been assigned management oversight for the following districts:</p>
          
          <ul style="background-color: #f8fafc; padding: 20px 40px; border-radius: 8px; color: #1e293b; font-weight: bold;">
            $districtsHtml
          </ul>
          
          <p>Please log in to your dashboard to review the branches and recovery targets for these new areas.</p>
          <hr style="border: none; border-top: 1px solid #eee; margin: 20px 0;">
          <p style="font-size: 12px; color: #888;">FinCore Management System - Automated Notification</p>
        </div>
      ''';

    try {
      await send(message, smtpServer);
      debugPrint("Assignment email sent to $managerEmail");
    } catch (e) {
      debugPrint("SMTP Error: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // 🚀 FIREBASE LOGIC: SAVE & NOTIFY
  // ---------------------------------------------------------------------------
  Future<void> _confirmAssignment() async {
    setState(() => _isSaving = true);

    try {
      // 1. Get Manager's email from users collection
      DocumentSnapshot managerDoc = await _db.collection('users').doc(_selectedManagerId).get();
      String managerEmail = managerDoc['email'] ?? "";

      // 2. Perform Batch Update in Firestore
      WriteBatch batch = _db.batch();
      List<String> assignedNames = [];

      for (String id in _selectedDistrictIds) {
        assignedNames.add(_selectedDistrictNames[id]!);
        DocumentReference ref = _db.collection('districts').doc(id);
        batch.update(ref, {
          'managerId': _selectedManagerId,
          'managerName': _selectedManagerName,
          'assignedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      // 3. Trigger Email Notification via SMTP
      if (managerEmail.isNotEmpty) {
        await _sendAssignmentEmail(managerEmail, _selectedManagerName!, assignedNames);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Allocation Finalized & Email Sent!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Allocate Districts",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildManagerSelector(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search districts...",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection('districts').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var docs = snapshot.data!.docs.where((doc) {
                  return doc['name'].toString().toLowerCase().contains(_searchQuery);
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    return _buildDistrictTile(docs[index].id, data);
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget _buildManagerSelector() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("SELECT DISTRICT MANAGER", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.grey, letterSpacing: 1.0)),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: _db.collection('users').where('role', isEqualTo: 'District Manager').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const LinearProgressIndicator();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(16)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedManagerId,
                    hint: const Text("Choose a Manager"),
                    isExpanded: true,
                    items: snapshot.data!.docs.map((doc) {
                      return DropdownMenuItem<String>(
                        value: doc.id,
                        onTap: () => _selectedManagerName = doc['name'],
                        child: Text(doc['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedManagerId = val),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDistrictTile(String docId, Map<String, dynamic> data) {
    bool isAssigned = data['managerId'] != null && data['managerId'] != "";
    bool isSelected = _selectedDistrictIds.contains(docId);

    return GestureDetector(
      onTap: () {
        if (isAssigned) return;
        setState(() {
          if (isSelected) {
            _selectedDistrictIds.remove(docId);
            _selectedDistrictNames.remove(docId);
          } else {
            _selectedDistrictIds.add(docId);
            _selectedDistrictNames[docId] = data['name'];
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? const Color(0xFF4338CA) : Colors.transparent, width: 2),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
        ),
        child: Row(
          children: [
            Container(
              height: 40, width: 40,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF4338CA) : (isAssigned ? Colors.grey.shade100 : const Color(0xFFEEF2FF)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isAssigned ? Icons.lock_outline : (isSelected ? Icons.check : Icons.map_outlined),
                color: isSelected ? Colors.white : (isAssigned ? Colors.grey : const Color(0xFF4338CA)),
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data['name'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isAssigned ? Colors.grey : const Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Text(isAssigned ? "Assigned to ${data['managerName']}" : "Available Area", style: TextStyle(fontSize: 12, color: isAssigned ? Colors.orange : Colors.grey)),
                ],
              ),
            ),
            if (!isAssigned)
              Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off, color: isSelected ? const Color(0xFF4338CA) : Colors.grey.shade300),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))]),
      child: SafeArea(
        child: Row(
          children: [
            Text("${_selectedDistrictIds.length} Selected", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const Spacer(),
            ElevatedButton(
              onPressed: (_selectedDistrictIds.isEmpty || _selectedManagerId == null || _isSaving) ? null : _confirmAssignment,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4338CA), padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Finalize Allocation", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}