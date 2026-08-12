import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Sign in with email and password
  Future<Map<String, dynamic>?> signIn(String email, String password) async {
    try {
      // 1. Trim inputs
      email = email.trim();
      password = password.trim();

      // 2. Log in to Firebase Auth
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;

      if (user != null) {
        print("Firebase Auth successful. User UID: ${user.uid}");

        // 3. 🔥 Check both ways to find user data
        Map<String, dynamic>? userData = await _findUserData(user.uid, email);

        if (userData != null) {
          print("User data found: ${userData['role']} - ${userData['name']}");
          return userData;
        } else {
          print("No user data found in Firestore");
          // Optionally log out if no user data found
          await _auth.signOut();
          return null;
        }
      }

      return null;
    } on FirebaseAuthException catch (e) {
      // Handle specific auth errors
      String errorMessage = _getAuthErrorMessage(e.code);
      throw errorMessage;
    } catch (e) {
      throw "Login failed: ${e.toString()}";
    }
  }

  // 🔥 Helper method to find user data using multiple strategies
  Future<Map<String, dynamic>?> _findUserData(String uid, String email) async {
    try {
      // Strategy 1: Find by UID field (your current method)
      QuerySnapshot queryByUid = await _db
          .collection('users')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();

      if (queryByUid.docs.isNotEmpty) {
        print("Found user by UID field");
        return queryByUid.docs.first.data() as Map<String, dynamic>;
      }

      // Strategy 2: Find by email (in case UID field doesn't exist)
      QuerySnapshot queryByEmail = await _db
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (queryByEmail.docs.isNotEmpty) {
        print("Found user by email field");
        return queryByEmail.docs.first.data() as Map<String, dynamic>;
      }

      // Strategy 3: Check if document ID is the UID
      DocumentSnapshot docByUid = await _db.collection('users').doc(uid).get();
      if (docByUid.exists) {
        print("Found user by document ID (UID)");
        return docByUid.data() as Map<String, dynamic>;
      }

      return null;
    } catch (e) {
      print("Error finding user data: $e");
      return null;
    }
  }

  // Get current user data
  Future<Map<String, dynamic>?> getCurrentUserData() async {
    try {
      User? user = _auth.currentUser;

      if (user != null) {
        // Try to find user data
        return await _findUserData(user.uid, user.email ?? '');
      }

      return null;
    } catch (e) {
      print("Error getting current user: $e");
      return null;
    }
  }

  // Get current user role
  Future<String?> getCurrentUserRole() async {
    final userData = await getCurrentUserData();
    return userData?['role'] as String?;
  }

  // Check if user has specific permission
  Future<bool> hasPermission(String permissionKey) async {
    try {
      final role = await getCurrentUserRole();
      if (role == null) return false;

      // Get role permissions from Firestore
      DocumentSnapshot roleDoc = await _db
          .collection('roles')
          .doc(role.toLowerCase().replaceAll(' ', '_'))
          .get();

      if (!roleDoc.exists) return false;

      final roleData = roleDoc.data() as Map<String, dynamic>?;
      final permissions = roleData?['permissions'] as Map<String, dynamic>?;

      if (permissions == null) return false;

      // Search through all permission groups
      for (var group in permissions.values) {
        if (group is List) {
          for (var perm in group) {
            if (perm is Map &&
                perm['key'] == permissionKey &&
                perm['active'] == true) {
              return true;
            }
          }
        }
      }

      return false;
    } catch (e) {
      print("Error checking permission: $e");
      return false;
    }
  }

  // ✅ FIXED: Add checkPermission method (alias for hasPermission)
  Future<bool> checkPermission(String permissionKey) async {
    // Call hasPermission directly, don't create new AuthService instance
    return await hasPermission(permissionKey);
  }

  // Create new user (for admin/managers)
  Future<void> createUser({
    required String email,
    required String password,
    required String role,
    required String name,
    required String phone,
    String? branchId,
    String? districtId,
  }) async {
    try {
      // 1. Create user in Firebase Authentication
      UserCredential authUser = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // 2. Generate document ID (you can use UID or custom slug)
      String userId = authUser.user!.uid;

      // 3. Save user data to Firestore
      Map<String, dynamic> userData = {
        'uid': userId,
        'email': email.trim(),
        'role': role,
        'name': name.trim(),
        'phone': phone.trim(),
        'branchId': branchId,
        'districtId': districtId,
        'empId': _generateEmpId(role), // Optional: Generate employee ID
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to users collection with UID as document ID (recommended)
      await _db.collection('users').doc(userId).set(userData);

      print("User created successfully: $email");
    } catch (e) {
      print("Error creating user: $e");
      rethrow;
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String userId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await _db.collection('users').doc(userId).update(updates);
    } catch (e) {
      print("Error updating user profile: $e");
      rethrow;
    }
  }

  // Logout
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      print("Error signing out: $e");
      rethrow;
    }
  }

  // Get all users (for admin/managers)
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      QuerySnapshot snapshot = await _db.collection('users').get();
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print("Error getting all users: $e");
      return [];
    }
  }

  // Get users by role
  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('users')
          .where('role', isEqualTo: role)
          .get();

      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print("Error getting users by role: $e");
      return [];
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      print("Error resetting password: $e");
      rethrow;
    }
  }

  // Delete user (soft delete)
  Future<void> deleteUser(String userId) async {
    try {
      await _db.collection('users').doc(userId).update({
        'status': 'Inactive',
        'deletedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error deleting user: $e");
      rethrow;
    }
  }

  // Helper methods
  String _getAuthErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'network-request-failed':
        return 'Network error. Please check your connection';
      default:
        return 'Login failed. Please try again';
    }
  }

  String _generateEmpId(String role) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final roleCode = _getRoleCode(role);
    return 'EMP${roleCode}${timestamp.toString().substring(8)}';
  }

  String _getRoleCode(String role) {
    switch (role.toUpperCase()) {
      case 'GLOBAL ADMIN':
        return 'GA';
      case 'CEO':
        return 'CE';
      case 'ZONAL MANAGER':
        return 'ZM';
      case 'DISTRICT MANAGER':
        return 'DM';
      case 'BRANCH MANAGER':
        return 'BM';
      case 'ABM':
        return 'AB';
      case 'FIELD OFFICER':
        return 'FO';
      case 'MEMBER':
        return 'MB';
      default:
        return 'XX';
    }
  }
}