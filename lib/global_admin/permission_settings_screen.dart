import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PermissionSettingsScreen extends StatefulWidget {
  final String roleName;
  final String roleDesc; // Added Description
  final String roleId;
  final Color roleColor;
  final IconData roleIcon;
  final Map<String, dynamic> currentPermissions;

  const PermissionSettingsScreen({
    super.key,
    required this.roleName,
    required this.roleDesc, // Required now
    required this.roleId,
    required this.roleColor,
    required this.roleIcon,
    required this.currentPermissions,
  });

  @override
  State<PermissionSettingsScreen> createState() => _PermissionSettingsScreenState();
}

class _PermissionSettingsScreenState extends State<PermissionSettingsScreen> {
  late Map<String, dynamic> permissionGroups;
  late TextEditingController _nameController;
  late TextEditingController _descController;
  bool _isSaving = false;
  bool _isEditingDetails = false; // Toggle to show text fields

  @override
  void initState() {
    super.initState();
    permissionGroups = _deepCopyPermissions(widget.currentPermissions);
    _nameController = TextEditingController(text: widget.roleName);
    _descController = TextEditingController(text: widget.roleDesc);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ... (Keep _deepCopyPermissions helper) ...
  Map<String, dynamic> _deepCopyPermissions(Map<String, dynamic> source) {
    Map<String, dynamic> newMap = {};
    source.forEach((key, value) {
      if (value is List) {
        List<Map<String, dynamic>> newList = [];
        for (var item in value) {
          if (item is Map) {
            newList.add(Map<String, dynamic>.from(item));
          }
        }
        newMap[key] = newList;
      }
    });
    return newMap;
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);

    try {
      await FirebaseFirestore.instance.collection('roles').doc(widget.roleId).update({
        'roleName': _nameController.text.trim(),
        'description': _descController.text.trim(),
        'permissions': permissionGroups,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Role updated successfully!"), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text("Edit Role", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: Icon(_isEditingDetails ? Icons.check : Icons.edit_note, color: Colors.blue),
            onPressed: () {
              setState(() {
                _isEditingDetails = !_isEditingDetails;
              });
            },
          )
        ],
      ),
      body: Column(
        children: [
          // 1. HEADER (Editable)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: widget.roleColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(widget.roleIcon, color: widget.roleColor, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _isEditingDetails
                      ? Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
                        decoration: const InputDecoration(hintText: "Role Name", border: InputBorder.none, isDense: true),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _descController,
                        style: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.grey),
                        decoration: const InputDecoration(hintText: "Description", border: InputBorder.none, isDense: true),
                        maxLines: 2,
                      ),
                    ],
                  )
                      : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_nameController.text, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                      Text(_descController.text, style: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                )
              ],
            ),
          ),

          // 2. PERMISSIONS LIST
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: permissionGroups.keys.map((key) {
                List<dynamic> groupItems = permissionGroups[key];
                return _buildSection(key, groupItems);
              }).toList()..add(const SizedBox(height: 80)),
            ),
          ),
        ],
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveChanges,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 5,
            ),
            child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : Text("Save Changes", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  // ... (Keep _buildSection same as before) ...
  Widget _buildSection(String title, List<dynamic> perms) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4),
          child: Text(
            title.toUpperCase(),
            style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF64748B),
                letterSpacing: 1.2
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: perms.asMap().entries.map((entry) {
              int idx = entry.key;
              Map<String, dynamic> perm = entry.value as Map<String, dynamic>; // Cast safely

              return Column(
                children: [
                  SwitchListTile.adaptive(
                    activeColor: widget.roleColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    title: Text(perm['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15, color: const Color(0xFF1E293B))),
                    // Handle case where description might be missing
                    subtitle: perm['desc'] != null
                        ? Text(perm['desc'], style: GoogleFonts.plusJakartaSans(fontSize: 12, color: const Color(0xFF94A3B8)))
                        : null,
                    value: perm['active'] ?? false, // Default to false if null
                    onChanged: (val) {
                      setState(() {
                        // Update the local map state
                        perm['active'] = val;
                      });
                    },
                  ),
                  if (idx != perms.length - 1)
                    const Divider(height: 1, indent: 20, endIndent: 20, color: Color(0xFFF1F5F9)),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}