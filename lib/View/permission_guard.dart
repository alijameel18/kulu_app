import 'package:flutter/material.dart';

import '../services/auth_services.dart';

class PermissionGuard extends StatelessWidget {
  final String permissionKey;
  final Widget child;
  final Widget? fallbackChild;

  const PermissionGuard({
    super.key,
    required this.permissionKey,
    required this.child,
    this.fallbackChild,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      // ✅ Use single parameter: checkPermission(permissionKey)
      future: AuthService().checkPermission(permissionKey),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final hasPermission = snapshot.data ?? false;

        if (hasPermission) {
          return child;
        } else {
          return fallbackChild ?? _buildAccessDenied();
        }
      },
    );
  }

  Widget _buildAccessDenied() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.block, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Access Denied',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You do not have permission to access this feature.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}