// lib/services/permission_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class PermissionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> initializeRoles() async {
    print('Initializing default roles in Firestore...');

    try {
      // Check if roles collection exists or is empty
      QuerySnapshot rolesSnapshot = await _firestore.collection('roles').limit(1).get();

      if (rolesSnapshot.docs.isEmpty) {
        // Create default roles only if collection is empty
        await _createDefaultRoles();
        print('Default roles created successfully');
      } else {
        print('Roles already exist, skipping initialization');
      }
    } catch (e) {
      print('Error checking/creating roles: $e');
    }
  }

  Future<void> _createDefaultRoles() async {
    final defaultRoles = {
      'global_admin': {
        'roleName': 'Global Admin',
        'description': 'Full system access',
        'permissions': {
          'SYSTEM_REPORTS': [
            {'key': 'view_global_stats', 'name': 'View Global Stats', 'desc': 'Access global statistics', 'active': true},
            {'key': 'export_data', 'name': 'Export Data', 'desc': 'Export system data', 'active': true},
          ],
          'FINANCIAL_ACCESS': [
            {'key': 'approve_loans', 'name': 'Approve Loans', 'desc': 'Approve loan applications', 'active': true},
            {'key': 'disburse_funds', 'name': 'Disburse Funds', 'desc': 'Release funds', 'active': true},
            {'key': 'view_ledger', 'name': 'View Ledger', 'desc': 'View financial records', 'active': true},
          ],
          'USER_MANAGEMENT': [
            {'key': 'create_users', 'name': 'Create Users', 'desc': 'Create new users', 'active': true},
            {'key': 'edit_profiles', 'name': 'Edit Profiles', 'desc': 'Modify user profiles', 'active': true},
            {'key': 'delete_accounts', 'name': 'Delete Accounts', 'desc': 'Delete user accounts', 'active': true},
          ],
        },
        'createdAt': FieldValue.serverTimestamp(),
      },
      'abm': {
        'roleName': 'ABM',
        'description': 'Assistant Branch Manager',
        'permissions': {
          'SYSTEM_REPORTS': [
            {'key': 'view_global_stats', 'name': 'View Global Stats', 'desc': 'Access global statistics', 'active': false},
            {'key': 'export_data', 'name': 'Export Data', 'desc': 'Export system data', 'active': false},
          ],
          'FINANCIAL_ACCESS': [
            {'key': 'approve_loans', 'name': 'Approve Loans', 'desc': 'Approve loan applications', 'active': false},
            {'key': 'disburse_funds', 'name': 'Disburse Funds', 'desc': 'Release funds', 'active': true},
            {'key': 'view_ledger', 'name': 'View Ledger', 'desc': 'View financial records', 'active': true},
          ],
          'USER_MANAGEMENT': [
            {'key': 'create_users', 'name': 'Create Users', 'desc': 'Create new users', 'active': false},
            {'key': 'edit_profiles', 'name': 'Edit Profiles', 'desc': 'Modify user profiles', 'active': true},
            {'key': 'delete_accounts', 'name': 'Delete Accounts', 'desc': 'Delete user accounts', 'active': false},
          ],
        },
        'createdAt': FieldValue.serverTimestamp(),
      },
      'bm': {
        'roleName': 'Branch Manager',
        'description': 'Manages branch activities',
        'permissions': {
          'SYSTEM_REPORTS': [
            {'key': 'view_global_stats', 'name': 'View Global Stats', 'desc': 'Access global statistics', 'active': false},
            {'key': 'export_data', 'name': 'Export Data', 'desc': 'Export system data', 'active': true},
          ],
          'FINANCIAL_ACCESS': [
            {'key': 'approve_loans', 'name': 'Approve Loans', 'desc': 'Approve loan applications', 'active': true},
            {'key': 'disburse_funds', 'name': 'Disburse Funds', 'desc': 'Release funds', 'active': true},
            {'key': 'view_ledger', 'name': 'View Ledger', 'desc': 'View financial records', 'active': true},
          ],
          'USER_MANAGEMENT': [
            {'key': 'create_users', 'name': 'Create Users', 'desc': 'Create new users', 'active': true},
            {'key': 'edit_profiles', 'name': 'Edit Profiles', 'desc': 'Modify user profiles', 'active': true},
            {'key': 'delete_accounts', 'name': 'Delete Accounts', 'desc': 'Delete user accounts', 'active': false},
          ],
        },
        'createdAt': FieldValue.serverTimestamp(),
      },
      'fo': {
        'roleName': 'Field Officer',
        'description': 'Handles ground operations',
        'permissions': {
          'SYSTEM_REPORTS': [
            {'key': 'view_global_stats', 'name': 'View Global Stats', 'desc': 'Access global statistics', 'active': false},
            {'key': 'export_data', 'name': 'Export Data', 'desc': 'Export system data', 'active': false},
          ],
          'FINANCIAL_ACCESS': [
            {'key': 'approve_loans', 'name': 'Approve Loans', 'desc': 'Approve loan applications', 'active': false},
            {'key': 'disburse_funds', 'name': 'Disburse Funds', 'desc': 'Release funds', 'active': false},
            {'key': 'view_ledger', 'name': 'View Ledger', 'desc': 'View financial records', 'active': true},
          ],
          'USER_MANAGEMENT': [
            {'key': 'create_users', 'name': 'Create Users', 'desc': 'Create new users', 'active': false},
            {'key': 'edit_profiles', 'name': 'Edit Profiles', 'desc': 'Modify user profiles', 'active': false},
            {'key': 'delete_accounts', 'name': 'Delete Accounts', 'desc': 'Delete user accounts', 'active': false},
          ],
        },
        'createdAt': FieldValue.serverTimestamp(),
      },
    };

    // Create all roles
    for (var roleEntry in defaultRoles.entries) {
      String roleId = roleEntry.key;
      Map<String, dynamic> roleData = roleEntry.value;

      await _firestore.collection('roles').doc(roleId).set(roleData);
      print('Created role: $roleId');
    }
  }
}