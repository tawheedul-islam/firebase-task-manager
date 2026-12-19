
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TaskService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    return user.uid;
  }

  // CREATE: Add a new task
  Future<void> addTask({
    required String title,
    required String description,
  }) async {
    await _firestore.collection('tasks').add({
      'title': title,
      'description': description,
      'isCompleted': false,
      'userId': _userId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // READ: Get current user's tasks
  Stream<QuerySnapshot<Map<String, dynamic>>> getTasks() {
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: _userId)
        .snapshots();
  }

  // UPDATE: Edit a task
  Future<void> updateTask({
    required String taskId,
    required String title,
    required String description,
  }) async {
    await _firestore.collection('tasks').doc(taskId).update({
      'title': title,
      'description': description,
    });
  }

  // UPDATE: Change task completion status
  Future<void> toggleTask({
    required String taskId,
    required bool isCompleted,
  }) async {
    await _firestore.collection('tasks').doc(taskId).update({
      'isCompleted': !isCompleted,
    });
  }

  // DELETE: Remove a task
  Future<void> deleteTask(String taskId) async {
    await _firestore.collection('tasks').doc(taskId).delete();
  }
}
