import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Import your screens - adjust paths as needed
import 'permission_settings_screen.dart';
import 'create_role_screen.dart';

class RoleManagementScreen extends StatefulWidget {
  const RoleManagementScreen({super.key});

  @override
  State<RoleManagementScreen> createState() => _RoleManagementScreenState();
}

class _RoleManagementScreenState extends State<RoleManagementScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text(
          "Roles & Permissions",
          style: GoogleFonts.inter(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {}); // Refresh the list
            },
          ),
        ],
      ),

      // 👇 STREAM BUILDER FOR LIVE DATA
      body: StreamBuilder<QuerySnapshot>(
        stream: _db
            .collection('roles')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF0F172A),
              ),
            );
          }

          // Error state
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 60,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Error loading roles",
                    style: GoogleFonts.inter(
                      color: Colors.red,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: GoogleFonts.inter(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          // Empty state
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.folder_open,
                    size: 60,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No Roles Found",
                    style: GoogleFonts.inter(
                      color: Colors.grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Tap the + button to create a new role",
                    style: GoogleFonts.inter(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }

          final roles = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: roles.length,
            itemBuilder: (context, index) {
              // Convert Firestore Document to Map
              var roleData = roles[index].data() as Map<String, dynamic>;
              String roleId = roles[index].id;

              // Extract Active Permissions
              List<String> activePermissionNames = _extractActivePermissions(roleData);

              // Format display tags (show first 3, then "+X more")
              List<String> displayTags = _formatDisplayTags(activePermissionNames);

              return AnimatedListItem(
                index: index,
                child: _buildRoleCard(
                  title: roleData['roleName'] ?? 'Unknown Role',
                  description: roleData['description'] ?? 'No description provided',
                  displayTags: displayTags,
                  roleId: roleId,
                  rawPermissions: roleData['permissions'] ?? {},
                  isActive: roleData['isActive'] ?? true,
                  hierarchyLevel: roleData['hierarchyLevel'] ?? '',
                ),
              );
            },
          );
        },
      ),

      // FAB
      floatingActionButton: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (context, double value, child) {
          return Transform.scale(scale: value, child: child);
        },
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CreateRoleScreen(),
              ),
            );
          },
          backgroundColor: const Color(0xFF0F172A),
          elevation: 4,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            "Create Role",
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🔧 HELPER METHODS
  // ---------------------------------------------------------------------------

  /// Extract active permissions from role data
  List<String> _extractActivePermissions(Map<String, dynamic> roleData) {
    List<String> activePermissions = [];

    // Check if there's an active_permissions array (newer format)
    if (roleData['active_permissions'] != null) {
      try {
        List<dynamic> perms = roleData['active_permissions'];
        activePermissions = perms.cast<String>();
        return activePermissions;
      } catch (e) {
        debugPrint('Error parsing active_permissions: $e');
      }
    }

    // Fallback: Parse from permissions map (older format)
    if (roleData['permissions'] != null) {
      try {
        Map<String, dynamic> permMap = roleData['permissions'];
        permMap.forEach((category, value) {
          if (value is List) {
            for (var item in value) {
              if (item is Map && item['active'] == true) {
                activePermissions.add(item['name'] ?? '');
              }
            }
          }
        });
      } catch (e) {
        debugPrint('Error parsing permissions: $e');
      }
    }

    return activePermissions;
  }

  /// Format display tags (show first 3, then "+X more")
  List<String> _formatDisplayTags(List<String> activePermissions) {
    List<String> displayTags = [];

    if (activePermissions.isNotEmpty) {
      displayTags = activePermissions.take(3).toList();
      if (activePermissions.length > 3) {
        displayTags.add("+${activePermissions.length - 3} more");
      }
    }

    return displayTags;
  }

  // ---------------------------------------------------------------------------
  // 🃏 DYNAMIC ROLE CARD
  // ---------------------------------------------------------------------------
  Widget _buildRoleCard({
    required String title,
    required String description,
    required List<String> displayTags,
    required String roleId,
    required Map<String, dynamic> rawPermissions,
    required bool isActive,
    required String hierarchyLevel,
  }) {
    // Pick color based on title length for variety
    Color accentColor = Colors.primaries[title.length % Colors.primaries.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(
          color: isActive
              ? const Color(0xFFF1F5F9)
              : Colors.red.shade200,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            _navigateToPermissionSettings(
              title: title,
              description: description,
              roleId: roleId,
              accentColor: accentColor,
              rawPermissions: rawPermissions,
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon Container
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.work_outline,
                        color: accentColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Title and Description
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              if (!isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    "Inactive",
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            description,
                            style: GoogleFonts.inter(
                              color: const Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                          if (hierarchyLevel.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.layers,
                                  size: 12,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  hierarchyLevel,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Menu Button
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _navigateToPermissionSettings(
                            title: title,
                            description: description,
                            roleId: roleId,
                            accentColor: accentColor,
                            rawPermissions: rawPermissions,
                          );
                        } else if (value == 'delete') {
                          _showDeleteConfirmation(roleId, title);
                        } else if (value == 'toggle_status') {
                          _toggleRoleStatus(roleId, isActive);
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: Colors.blue, size: 20),
                              SizedBox(width: 10),
                              Text("Edit Role"),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'toggle_status',
                          child: Row(
                            children: [
                              Icon(
                                isActive ? Icons.block : Icons.check_circle,
                                color: isActive ? Colors.orange : Colors.green,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(isActive ? "Deactivate" : "Activate"),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red, size: 20),
                              SizedBox(width: 10),
                              Text("Delete Role"),
                            ],
                          ),
                        ),
                      ],
                      icon: Icon(
                        Icons.more_vert,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 12),

                // Active Permissions Chips
                if (displayTags.isNotEmpty) ...[
                  Text(
                    "Key Access:",
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: displayTags.map((perm) {
                      bool isMore = perm.startsWith('+');
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isMore
                              ? accentColor.withOpacity(0.1)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isMore
                                ? accentColor.withOpacity(0.3)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          perm,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: isMore
                                ? accentColor
                                : const Color(0xFF334155),
                            fontWeight: isMore
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  )
                ] else
                  Text(
                    "No active permissions set",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🎯 NAVIGATION & ACTIONS
  // ---------------------------------------------------------------------------

  void _navigateToPermissionSettings({
    required String title,
    required String description,
    required String roleId,
    required Color accentColor,
    required Map<String, dynamic> rawPermissions,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PermissionSettingsScreen(
          roleName: title,
          roleDesc: description,
          roleId: roleId,
          roleColor: accentColor,
          roleIcon: Icons.shield,
          currentPermissions: rawPermissions,
        ),
      ),
    );
  }

  void _showDeleteConfirmation(String roleId, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 12),
            const Text("Delete Role?"),
          ],
        ),
        content: Text(
          "Are you sure you want to delete '$title'?\n\nThis action cannot be undone and will affect all users with this role.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _db.collection('roles').doc(roleId).delete();
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 12),
                          Text("'$title' deleted successfully"),
                        ],
                      ),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Error deleting role: $e"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleRoleStatus(String roleId, bool currentStatus) async {
    try {
      await _db.collection('roles').doc(roleId).update({
        'isActive': !currentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !currentStatus
                  ? "Role activated successfully"
                  : "Role deactivated successfully",
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error updating role: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

// ---------------------------------------------------------------------------
// ✨ ANIMATION HELPER CLASS
// ---------------------------------------------------------------------------
class AnimatedListItem extends StatefulWidget {
  final int index;
  final Widget child;

  const AnimatedListItem({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<AnimatedListItem> createState() => _AnimatedListItemState();
}

class _AnimatedListItemState extends State<AnimatedListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.20),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuad),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    // Stagger animation based on index
    Future.delayed(Duration(milliseconds: widget.index * 100), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}