import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// --- THEME COLORS ---
const Color kNavy = Color(0xFF0F172A);
const Color kAccentIndigo = Color(0xFF4338CA);
const Color kSlateBG = Color(0xFFF8FAFC);
const Color kSuccess = Color(0xFF22C55E);

class AddMembersToGroupScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final int interval;
  final int maxSize;

  const AddMembersToGroupScreen({
    Key? key,
    required this.groupId,
    required this.groupName,
    required this.interval,
    required this.maxSize,
  }) : super(key: key);

  @override
  State<AddMembersToGroupScreen> createState() => _AddMembersToGroupScreenState();
}

class _AddMembersToGroupScreenState extends State<AddMembersToGroupScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Set<String> _selectedMemberIds = {};
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    double progress = _selectedMemberIds.length / widget.maxSize;

    return Scaffold(
      backgroundColor: kSlateBG,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kNavy, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Add Members",
          style: GoogleFonts.plusJakartaSans(
            color: kNavy,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. PROGRESS HEADER
          _buildProgressHeader(progress),

          // 2. MEMBER LIST
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection('members')
                  .where('status', isEqualTo: 'Verified')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: kNavy));
                }

                // Filter: Members NOT in a group
                var docs = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  return data['groupId'] == null;
                }).toList();

                if (docs.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 100), // Bottom padding for button
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    return _buildMemberCard(docs[index].id, data);
                  },
                );
              },
            ),
          ),
        ],
      ),

      // 3. BOTTOM FLOATING DOCK
      bottomNavigationBar: _buildBottomDock(),
    );
  }

  // --- WIDGETS ---

  Widget _buildProgressHeader(double progress) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Group Capacity",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
              Text(
                "${_selectedMemberIds.length}/${widget.maxSize}",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _selectedMemberIds.length == widget.maxSize ? Colors.red : kNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation(
                _selectedMemberIds.length == widget.maxSize ? Colors.red : kAccentIndigo,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Batch Size: ${widget.interval} members",
            style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberCard(String id, Map<String, dynamic> data) {
    bool isSelected = _selectedMemberIds.contains(id);
    String initials = (data['fullName'] ?? "U")[0].toUpperCase();

    return GestureDetector(
      onTap: () => _toggleSelection(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEEF2FF) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? kAccentIndigo : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected ? kAccentIndigo : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initials,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: isSelected ? Colors.white : kNavy,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['fullName'] ?? 'Unknown',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: kNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.phone, size: 12, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Text(
                        data['phone'] ?? '',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "VERIFIED",
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),

            // Checkbox
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? kAccentIndigo : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? kAccentIndigo : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.group_add_outlined, size: 40, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 16),
          Text(
            "No verified members available",
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Wait for ABM verification",
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomDock() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _selectedMemberIds.isEmpty || _isLoading ? null : _confirmAddMembers,
            style: ElevatedButton.styleFrom(
              backgroundColor: kNavy,
              disabledBackgroundColor: Colors.grey.shade300,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, size: 20),
                const SizedBox(width: 10),
                Text(
                  "Add ${_selectedMemberIds.length} Members",
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- LOGIC ---

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedMemberIds.contains(id)) {
        _selectedMemberIds.remove(id);
      } else {
        if (_selectedMemberIds.length < widget.maxSize) {
          _selectedMemberIds.add(id);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Group limit of ${widget.maxSize} reached!"),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      }
    });
  }

  Future<void> _confirmAddMembers() async {
    setState(() => _isLoading = true);

    try {
      WriteBatch batch = _db.batch();

      // Get current group count first (in case we added people before)
      DocumentSnapshot groupDoc = await _db.collection('groups').doc(widget.groupId).get();
      int startCount = groupDoc['currentMemberCount'] ?? 0;
      int counter = startCount;

      for (String memberId in _selectedMemberIds) {
        counter++;

        // 🧮 Calculate Batch Number
        // Example: Interval 5. Member 6 is Batch 2.
        int assignedBatch = ((counter - 1) / widget.interval).floor() + 1;

        DocumentReference memberRef = _db.collection('members').doc(memberId);

        batch.update(memberRef, {
          'groupId': widget.groupId,
          'groupName': widget.groupName,
          'batchNumber': assignedBatch,
          'joinedGroupAt': FieldValue.serverTimestamp(),
          'loanStatus': 'Eligible', // Ready for loan application
        });
      }

      // Update Group
      DocumentReference groupRef = _db.collection('groups').doc(widget.groupId);
      batch.update(groupRef, {
        'currentMemberCount': counter,
        'currentBatchNumber': ((counter - 1) / widget.interval).floor() + 1,
      });

      await batch.commit();

      if(mounted) {
        Navigator.pop(context); // Return to Dashboard
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Members added successfully!"),
            backgroundColor: kSuccess,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

    } catch (e) {
      debugPrint("Error: $e");
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }
}