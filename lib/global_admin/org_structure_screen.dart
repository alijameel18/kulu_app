import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// --- THEME CONSTANTS ---
const Color kNavy = Color(0xFF0F172A);
const Color kSlateBG = Color(0xFFF8FAFC);
const Color kSlateText = Color(0xFF64748B);
const Color kAccentBlue = Color(0xFF3B82F6);
const Color kAccentOrange = Color(0xFFF59E0B);
const Color kAccentIndigo = Color(0xFF6366F1);

class OrgStructureScreen extends StatefulWidget {
  const OrgStructureScreen({super.key});

  @override
  State<OrgStructureScreen> createState() => _OrgStructureScreenState();
}

class _OrgStructureScreenState extends State<OrgStructureScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() { if (mounted) setState(() {}); });
  }

  // 🔥 HELPER: Clean ID Generation
  String _slugify(String prefix, String input) {
    return "${prefix.toLowerCase()}_${input.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlateBG,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kNavy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Org Structure",
            style: GoogleFonts.plusJakartaSans(color: kNavy, fontWeight: FontWeight.bold, fontSize: 18)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
              labelColor: Colors.white,
              unselectedLabelColor: kSlateText,
              labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: const [Tab(text: "Zones"), Tab(text: "Districts"), Tab(text: "Branches")],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStructureList('zones', 'Zone', kAccentBlue, Icons.explore_rounded),
          _buildStructureList('districts', 'District', kAccentOrange, Icons.corporate_fare_rounded),
          _buildStructureList('branches', 'Branch', kAccentIndigo, Icons.location_on_rounded),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_tabController.index == 0) _showZoneSheet();
          if (_tabController.index == 1) _showDistrictSheet();
          if (_tabController.index == 2) _showBranchSheet();
        },
        backgroundColor: kNavy,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text("Add ${_getCurrentLabel()}",
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  String _getCurrentLabel() => _tabController.index == 0 ? "Zone" : (_tabController.index == 1 ? "District" : "Branch");

  // ---------------------------------------------------------------------------
  // 📋 LIST COMPONENT
  // ---------------------------------------------------------------------------
  Widget _buildStructureList(String collection, String type, Color accent, IconData icon) {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection(collection).orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var docs = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
          itemCount: docs.length + 1,
          itemBuilder: (ctx, index) {
            if (index == 0) return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text("Total ${type}s: ${docs.length}", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: kNavy)),
            );

            var doc = docs[index - 1];
            var data = doc.data() as Map<String, dynamic>;
            bool isActive = data['status'] != 'Inactive';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: kNavy.withOpacity(0.03), blurRadius: 10)]),
              child: ListTile(
                onTap: () {
                  if (type == 'Zone') {
                    _drillDown(context, "${data['name']} Districts", 'districts', doc.id, 'District', kAccentOrange, Icons.corporate_fare_rounded);
                  } else if (type == 'District') {
                    _drillDown(context, "${data['name']} Branches", 'branches', doc.id, 'Branch', kAccentIndigo, Icons.location_on_rounded);
                  }
                },
                contentPadding: const EdgeInsets.all(12),
                leading: Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: accent.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: accent),
                ),
                title: Text(data['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: isActive ? kNavy : kSlateText)),
                subtitle: Text(type == 'Zone' ? "Code: ${data['code']}" : "Parent: ${data['parentName']}", style: GoogleFonts.plusJakartaSans(fontSize: 12)),
                trailing: Switch.adaptive(
                  value: isActive,
                  activeColor: Colors.green,
                  onChanged: (v) => _db.collection(collection).doc(doc.id).update({'status': v ? 'Active' : 'Inactive'}),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _drillDown(BuildContext ctx, String title, String coll, String pId, String type, Color acc, IconData ico) {
    Navigator.push(ctx, MaterialPageRoute(builder: (ctx) => SubLevelListScreen(title: title, collection: coll, parentId: pId, type: type, accent: acc, icon: ico)));
  }

  // ---------------------------------------------------------------------------
  // 📝 MISSING UI SHEETS (FIXED)
  // ---------------------------------------------------------------------------

  void _showZoneSheet() {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    _styledSheet(title: "New Zone", icon: Icons.explore_rounded, children: [
      _buildField("Zone Name", "e.g. North Pole", nameCtrl),
      const SizedBox(height: 16),
      _buildField("Zone Code", "e.g. NP-01", codeCtrl),
      const SizedBox(height: 24),
      _buildSaveButton(() async {
        String id = _slugify("zone", codeCtrl.text);
        await _db.collection('zones').doc(id).set({'name': nameCtrl.text, 'code': codeCtrl.text.toUpperCase(), 'status': 'Active', 'createdAt': FieldValue.serverTimestamp()});
        Navigator.pop(context);
      }),
    ]);
  }

  void _showDistrictSheet() {
    final nameCtrl = TextEditingController();
    String? sID, sName;
    _styledSheet(title: "New District", icon: Icons.corporate_fare_rounded, children: [
      StatefulBuilder(builder: (ctx, setLocal) => StreamBuilder<QuerySnapshot>(
        stream: _db.collection('zones').where('status', isEqualTo: 'Active').snapshots(),
        builder: (ctx, snap) => _buildDropdown("Assign to Zone", sID, snap, (id, name) => setLocal(() { sID = id; sName = name; })),
      )),
      const SizedBox(height: 16),
      _buildField("District Name", "e.g. Arctic Circle", nameCtrl),
      const SizedBox(height: 24),
      _buildSaveButton(() async {
        String id = _slugify("dist", nameCtrl.text);
        await _db.collection('districts').doc(id).set({'name': nameCtrl.text, 'parentId': sID, 'parentName': sName, 'status': 'Active', 'createdAt': FieldValue.serverTimestamp()});
        Navigator.pop(context);
      }),
    ]);
  }

  void _showBranchSheet() {
    final nameCtrl = TextEditingController();
    String? sID, sName;
    _styledSheet(title: "New Branch", icon: Icons.location_on_rounded, children: [
      StatefulBuilder(builder: (ctx, setLocal) => StreamBuilder<QuerySnapshot>(
        stream: _db.collection('districts').where('status', isEqualTo: 'Active').snapshots(),
        builder: (ctx, snap) => _buildDropdown("Assign to District", sID, snap, (id, name) => setLocal(() { sID = id; sName = name; })),
      )),
      const SizedBox(height: 16),
      _buildField("Branch Name", "e.g. Igloo Base", nameCtrl),
      const SizedBox(height: 24),
      _buildSaveButton(() async {
        String id = _slugify("br", nameCtrl.text);
        await _db.collection('branches').doc(id).set({'name': nameCtrl.text, 'parentId': sID, 'parentName': sName, 'status': 'Active', 'createdAt': FieldValue.serverTimestamp()});
        Navigator.pop(context);
      }),
    ]);
  }

  // --- UI HELPERS ---
  void _styledSheet({required String title, required IconData icon, required List<Widget> children}) {
    showModalBottomSheet(context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))), builder: (ctx) => Padding(padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(ctx).viewInsets.bottom + 24), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))), Row(children: [Icon(icon, color: kNavy), const SizedBox(width: 12), Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold))]), const SizedBox(height: 24), ...children])));
  }

  Widget _buildField(String label, String hint, TextEditingController ctrl) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), const SizedBox(height: 8), TextField(controller: ctrl, decoration: InputDecoration(hintText: hint, filled: true, fillColor: const Color(0xFFF1F5F9), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))]);

  Widget _buildDropdown(String label, String? val, AsyncSnapshot<QuerySnapshot> snap, Function(String, String) onSelect) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), const SizedBox(height: 8), DropdownButtonFormField<String>(value: val, decoration: InputDecoration(filled: true, fillColor: const Color(0xFFF1F5F9), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)), items: !snap.hasData ? [] : snap.data!.docs.map((d) => DropdownMenuItem(value: d.id, child: Text(d['name']), onTap: () => onSelect(d.id, d['name']))).toList(), onChanged: (v) {})]);

  Widget _buildSaveButton(VoidCallback on) => SizedBox(width: double.infinity, height: 55, child: ElevatedButton(onPressed: on, style: ElevatedButton.styleFrom(backgroundColor: kNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Text("Save Information", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))));
}

// -----------------------------------------------------------------------------
// 🚀 DYNAMIC SUB-LEVEL LIST SCREEN
// -----------------------------------------------------------------------------
class SubLevelListScreen extends StatelessWidget {
  final String title, collection, parentId, type;
  final Color accent;
  final IconData icon;

  const SubLevelListScreen({super.key, required this.title, required this.collection, required this.parentId, required this.type, required this.accent, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlateBG,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, title: Text(title, style: GoogleFonts.plusJakartaSans(color: kNavy, fontWeight: FontWeight.bold, fontSize: 17))),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection(collection).where('parentId', isEqualTo: parentId).snapshots(),
        builder: (ctx, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("No items found here."));

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (ctx, index) {
              var data = docs[index].data() as Map<String, dynamic>;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: kNavy.withOpacity(0.03), blurRadius: 10)]),
                child: ListTile(
                  onTap: () {
                    if (type == 'District') {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => SubLevelListScreen(title: "${data['name']} Branches", collection: 'branches', parentId: docs[index].id, type: 'Branch', accent: kAccentIndigo, icon: Icons.location_on_rounded)));
                    }
                  },
                  leading: CircleAvatar(backgroundColor: accent.withOpacity(0.1), child: Icon(icon, color: accent, size: 20)),
                  title: Text(data['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15)),
                  subtitle: Text("Level: $type"),
                  trailing: type == 'District' ? const Icon(Icons.arrow_forward_ios, size: 12) : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}