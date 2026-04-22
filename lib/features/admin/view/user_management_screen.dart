import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  Future<void> updateUserRole(String uid, String newRole) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'role': newRole});
  }

  Future<void> deleteUser(String uid) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .delete();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text("User Management"),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .snapshots(),

        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final users = snapshot.data!.docs;

          if (users.isEmpty) {
            return const Center(
                child: Text("No users found"));
          }

          return ListView.builder(
            itemCount: users.length,

            itemBuilder: (context, index) {

              final userDoc = users[index];
              final data =
              userDoc.data() as Map<String, dynamic>;

              final email = data['email'] ?? 'No Email';
              final role = data['role'] ?? 'student';

              return Card(
                margin: const EdgeInsets.all(10),

                child: ListTile(
                  title: Text(email),
                  subtitle: Text("Role: $role"),

                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      /// Role Dropdown
                      DropdownButton<String>(
                        value: role,

                        items: const [

                          DropdownMenuItem(
                            value: 'student',
                            child: Text('student'),
                          ),

                          DropdownMenuItem(
                            value: 'teacher',
                            child: Text('teacher'),
                          ),

                          DropdownMenuItem(
                            value: 'hod',
                            child: Text('hod'),
                          ),

                        ],

                        onChanged: (value) {

                          if (value != null) {
                            updateUserRole(
                                userDoc.id, value);
                          }

                        },
                      ),

                      const SizedBox(width: 10),

                      /// Delete User
                      IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          deleteUser(userDoc.id);
                        },
                      ),

                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}