import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AssignMembersScreen extends StatefulWidget {
  const AssignMembersScreen({Key? key}) : super(key: key);

  @override
  _AssignMembersScreenState createState() => _AssignMembersScreenState();
}

class _AssignMembersScreenState extends State<AssignMembersScreen> {
  // State
  final Set<String> _selectedIds = {};
  String _searchQuery = "";

  // Mock Data: Unassigned Members
  final List<Map<String, dynamic>> _unassignedMembers = [
    {'id': 'M-101', 'name': 'Ramesh Kumar', 'location': 'Sector 4, Jaipur', 'date': 'Today', 'image': 'https://i.pravatar.cc/150?img=60'},
    {'id': 'M-102', 'name': 'Sita Devi', 'location': 'Village Rampur', 'date': 'Today', 'image': 'https://i.pravatar.cc/150?img=44'},
    {'id': 'M-103', 'name': 'Anil Verma', 'location': 'Sector 4, Jaipur', 'date': 'Yesterday', 'image': 'https://i.pravatar.cc/150?img=33'},
    {'id': 'M-104', 'name': 'Pooja Singh', 'location': 'Industrial Area', 'date': 'Yesterday', 'image': 'https://i.pravatar.cc/150?img=5'},
    {'id': 'M-105', 'name': 'Gopal Das', 'location': 'Sector 4, Jaipur', 'date': '2 days ago', 'image': 'https://i.pravatar.cc/150?img=12'},
  ];

  // Mock Data: Field Officers
  final List<Map<String, dynamic>> _officers = [
    {'name': 'Ravi Kumar', 'route': 'Sector 4 & 5', 'load': 142, 'capacity': 160, 'image': 'https://i.pravatar.cc/150?img=11'},
    {'name': 'Sunita Meena', 'route': 'Village Rampur', 'load': 98, 'capacity': 150, 'image': 'https://i.pravatar.cc/150?img=5'},
    {'name': 'Amit Sharma', 'route': 'Industrial Area', 'load': 155, 'capacity': 160, 'image': 'https://i.pravatar.cc/150?img=3'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Assign Members", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)),
            Text("${_unassignedMembers.length} Pending Assignment", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                if(_selectedIds.length == _unassignedMembers.length) {
                  _selectedIds.clear();
                } else {
                  _selectedIds.addAll(_unassignedMembers.map((e) => e['id'] as String));
                }
              });
            },
            child: Text(
              _selectedIds.length == _unassignedMembers.length ? "Deselect All" : "Select All",
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF0D9488)),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // 1. SEARCH BAR
              Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                color: Colors.white,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: "Search by Name or Location...",
                    hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),

              // 2. LIST
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100), // Bottom padding for floating bar
                  itemCount: _unassignedMembers.length,
                  separatorBuilder: (_,__) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final member = _unassignedMembers[index];
                    return _buildMemberCard(member);
                  },
                ),
              ),
            ],
          ),

          // 3. FLOATING ACTION BAR
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _buildBottomBar(),
          )
        ],
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildMemberCard(Map<String, dynamic> member) {
    final isSelected = _selectedIds.contains(member['id']);

    return GestureDetector(
      onTap: () {
        setState(() {
          isSelected ? _selectedIds.remove(member['id']) : _selectedIds.add(member['id']);
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDFA) : Colors.white, // Light Teal if selected
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isSelected ? const Color(0xFF0D9488) : Colors.transparent,
              width: 1.5
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4)
            )
          ],
        ),
        child: Row(
          children: [
            // Custom Checkbox
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0D9488) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? const Color(0xFF0D9488) : Colors.grey.shade300),
              ),
              child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
            ),
            const SizedBox(width: 16),

            CircleAvatar(
              radius: 20,
              backgroundImage: NetworkImage(member['image']),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 12, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(member['location'], style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
              child: Text(member['date'], style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      // 1. Adjust height: 0 when empty, 100 when active
      height: _selectedIds.isEmpty ? 0 : 100,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          )
        ],
        borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24)
        ),
      ),
      // 2. THE FIX: Wrap content in SingleChildScrollView
      // This prevents the "Yellow/Black" tape error during the shrinking animation
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "${_selectedIds.length} Selected",
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    "Assign to an officer",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => _showOfficerSelectionSheet(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_add_alt_1, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      "Assign Now",
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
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

  // --- BOTTOM SHEET ---

  void _showOfficerSelectionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.65,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),

              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Select Field Officer", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                    Text("Capacity Load", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),

              const Divider(height: 1),

              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: _officers.length,
                  separatorBuilder: (_,__) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final fo = _officers[index];
                    double load = fo['load'] / fo['capacity'];
                    bool isFull = load >= 0.9;

                    return InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("${_selectedIds.length} members assigned to ${fo['name']}"), backgroundColor: Colors.green)
                        );
                        setState(() => _selectedIds.clear());
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade200),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(backgroundImage: NetworkImage(fo['image'])),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(fo['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                                  Text(fo['route'], style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text("${fo['load']}/${fo['capacity']}", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: isFull ? Colors.red : const Color(0xFF0D9488))),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 80,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(2),
                                    child: LinearProgressIndicator(
                                      value: load,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFF1F5F9),
                                      valueColor: AlwaysStoppedAnimation(isFull ? Colors.red : const Color(0xFF0D9488)),
                                    ),
                                  ),
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }
}