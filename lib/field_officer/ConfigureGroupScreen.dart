import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ✅ Ensure this file exists in your project
import 'AddMembersToGroupScreen.dart';

// --- THEME COLORS ---
const Color kNavy = Color(0xFF0F172A);
const Color kAccentIndigo = Color(0xFF4F46E5);
const Color kSoftBlue = Color(0xFFE0E7FF);
const Color kSlateBG = Color(0xFFF1F5F9);
const Color kSlateText = Color(0xFF64748B);

// 🔥 DATA MODEL CLASS
class JLGGroup {
  String id;
  String groupName;
  int interval;
  int minSize;
  int maxSize;
  int currentMemberCount;
  int currentBatchNumber;
  int totalBatchesCreated;
  String status;

  JLGGroup({
    required this.id,
    required this.groupName,
    required this.interval,
    required this.minSize,
    required this.maxSize,
    this.currentMemberCount = 0,
    this.currentBatchNumber = 1,
    this.totalBatchesCreated = 0,
    this.status = 'Active',
  });

  Map<String, dynamic> toMap() {
    return {
      'groupId': id,
      'groupName': groupName,
      'interval': interval,
      'minSize': minSize,
      'maxSize': maxSize,
      'currentMemberCount': currentMemberCount,
      'currentBatchNumber': currentBatchNumber,
      'totalBatchesCreated': totalBatchesCreated,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class ConfigureGroupScreen extends StatefulWidget {
  const ConfigureGroupScreen({super.key});

  @override
  State<ConfigureGroupScreen> createState() => _ConfigureGroupScreenState();
}

class _ConfigureGroupScreenState extends State<ConfigureGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _groupNameController = TextEditingController();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Configuration State
  int _selectedInterval = 5;
  double _maxSize = 15; // Default max size
  bool _isLoading = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  String _generateGroupId(String name) {
    String slug = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    String timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    return "group_${slug}_$timestamp";
  }

  // 🚀 SAVE TO FIRESTORE
  Future<void> _initializeGroup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // 1. Get Current User ID
      String? currentUid = FirebaseAuth.instance.currentUser?.uid;

      String groupId = _generateGroupId(_groupNameController.text);

      JLGGroup groupData = JLGGroup(
        id: groupId,
        groupName: _groupNameController.text.trim(),
        interval: _selectedInterval,
        minSize: 5,
        maxSize: _maxSize.toInt(),
        currentMemberCount: 0,
        currentBatchNumber: 1,
        totalBatchesCreated: 0,
        status: 'Active',
      );

      // 2. Prepare Data and Add 'createdBy'
      Map<String, dynamic> dataToSave = groupData.toMap();
      dataToSave['createdBy'] = currentUid; // 🔥 Stores your ID so you can see it later

      // 3. Save Group to Firestore
      await _db.collection('groups').doc(groupId).set(dataToSave);

      // 4. Create First Batch document
      await _db.collection('batches').doc('${groupId}_batch_1').set({
        'batchId': '${groupId}_batch_1',
        'groupId': groupId,
        'batchNumber': 1,
        'memberCount': 0,
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Group Configured! Proceeding to add members..."),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddMembersToGroupScreen(
              groupId: groupId,
              groupName: _groupNameController.text,
              interval: _selectedInterval,
              maxSize: _maxSize.toInt(),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Calculate estimated batches dynamically
    int estimatedBatches = (_maxSize / _selectedInterval).ceil();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(), // Close keyboard on tap
      child: Scaffold(
        backgroundColor: kSlateBG,
        appBar: AppBar(
          backgroundColor: kSlateBG,
          elevation: 0,
          leading: const BackButton(color: kNavy),
          title: Text(
            "New Group Setup",
            style: GoogleFonts.plusJakartaSans(color: kNavy, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader("GROUP IDENTITY"),
                const SizedBox(height: 12),
                _buildNameInput(),

                const SizedBox(height: 32),
                _buildSectionHeader("BATCH CONFIGURATION"),
                const SizedBox(height: 12),
                _buildIntervalSelector(),

                const SizedBox(height: 24),
                _buildSizeSlider(estimatedBatches),

                const SizedBox(height: 24),
                _buildLivePreview(estimatedBatches),

                const SizedBox(height: 100), // Spacing for bottom button
              ],
            ),
          ),
        ),
        bottomNavigationBar: _buildBottomButton(),
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: kSlateText,
      ),
    );
  }

  Widget _buildNameInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: TextFormField(
        controller: _groupNameController,
        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: kNavy),
        decoration: InputDecoration(
          hintText: "e.g. Lotus SHG Group",
          hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400),
          prefixIcon: const Icon(Icons.groups_rounded, color: kAccentIndigo),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        validator: (val) => val!.isEmpty ? "Please enter a group name" : null,
      ),
    );
  }

  Widget _buildIntervalSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "How many members per batch?",
          style: GoogleFonts.plusJakartaSans(fontSize: 14, color: kNavy, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [5, 10, 15].map((val) => _buildIntervalOption(val)).toList(),
        ),
      ],
    );
  }

  Widget _buildIntervalOption(int value) {
    bool isSelected = _selectedInterval == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedInterval = value;
            if (_maxSize < value) _maxSize = value.toDouble();
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 12),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? kNavy : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? kNavy : Colors.grey.shade300),
            boxShadow: isSelected
                ? [BoxShadow(color: kNavy.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                : [],
          ),
          child: Column(
            children: [
              Text(
                "$value",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : kNavy,
                ),
              ),
              Text(
                "Members",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color: isSelected ? Colors.white70 : kSlateText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSizeSlider(int estimatedBatches) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Total Group Limit", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: kNavy)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: kSoftBlue, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  "${_maxSize.toInt()} Members",
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: kAccentIndigo),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: kAccentIndigo,
              inactiveTrackColor: kSoftBlue,
              thumbColor: kNavy,
              overlayColor: kAccentIndigo.withOpacity(0.2),
              trackHeight: 6,
            ),
            child: Slider(
              value: _maxSize,
              min: 5,
              max: 50,
              divisions: 9, // Steps of 5
              label: _maxSize.toInt().toString(),
              onChanged: (val) {
                if (val >= _selectedInterval) {
                  setState(() => _maxSize = val);
                }
              },
            ),
          ),
          Center(
            child: Text(
              "Allows for approx $estimatedBatches batches",
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreview(int estimatedBatches) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED), // Soft orange background
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFEDD5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline_rounded, size: 20, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                "How it works",
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.orange.shade800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "• Batch 1 will contain members 1 to $_selectedInterval.\n"
                "• Batch 2 will unlock after Batch 1 is processed.\n"
                "• You can add up to ${_maxSize.toInt()} members in this group.",
            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.brown.shade700, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _initializeGroup,
            style: ElevatedButton.styleFrom(
              backgroundColor: kNavy,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Create & Add Members",
                  style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}