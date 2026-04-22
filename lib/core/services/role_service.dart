import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RoleService {

  static Future<String?> getUserRole() async {

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>;

    return data['role'];
  }

  static Future<bool> isSuperAdmin() async {
    return await getUserRole() == 'superAdmin';
  }

  static Future<bool> isAdmin() async {
    final role = await getUserRole();
    return role == 'admin' || role == 'superAdmin';
  }

  static Future<bool> isTeacher() async {
    final role = await getUserRole();
    return role == 'teacher';
  }

  static Future<bool> isStudent() async {
    return await getUserRole() == 'student';
  }
}