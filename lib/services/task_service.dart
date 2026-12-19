
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'notification_service.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notificationService =
  NotificationService();

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    return user.uid;
  }

  // Add Task
  Future<void> addTask({
    required String title,
    required String description,
    DateTime? dueDate,
    String priority = 'Medium',
  }) async {
    final docRef = await _firestore.collection('tasks').add({
      'title': title,
      'description': description,
      'isCompleted': false,
      'priority': priority,
      'userId': _userId,
      'createdAt': FieldValue.serverTimestamp(),
      'dueDate': dueDate != null
          ? Timestamp.fromDate(dueDate)
          : null,
    });

    if (dueDate != null && dueDate.isAfter(DateTime.now())) {
      try {
        await _notificationService.scheduleTaskReminder(
          taskId: docRef.id,
          title: title,
          reminderDateTime: dueDate,
        );
      } catch (e) {
        debugPrint('Reminder scheduling failed: $e');
      }
    }
  }

  // Get Tasks
  Stream<QuerySnapshot<Map<String, dynamic>>> getTasks() {
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: _userId)
        .snapshots();
  }

  // Update Task
  Future<void> updateTask({
    required String taskId,
    required String title,
    required String description,
    DateTime? dueDate,
    String? priority,
  }) async {
    final updateData = <String, dynamic>{
      'title': title,
      'description': description,
      'dueDate': dueDate != null
          ? Timestamp.fromDate(dueDate)
          : null,
    };

    if (priority != null) {
      updateData['priority'] = priority;
    }

    await _firestore
        .collection('tasks')
        .doc(taskId)
        .update(updateData);

    await _notificationService.cancelTaskReminder(taskId);

    if (dueDate != null && dueDate.isAfter(DateTime.now())) {
      try {
        await _notificationService.scheduleTaskReminder(
          taskId: taskId,
          title: title,
          reminderDateTime: dueDate,
        );
      } catch (e) {
        debugPrint('Reminder rescheduling failed: $e');
      }
    }
  }

  // Toggle Task Completion
  Future<void> toggleTask({
    required String taskId,
    required bool isCompleted,
  }) async {
    final newStatus = !isCompleted;

    final taskRef = _firestore.collection('tasks').doc(taskId);
    final taskSnapshot = await taskRef.get();

    await taskRef.update({
      'isCompleted': newStatus,
    });

    if (newStatus) {
      await _notificationService.cancelTaskReminder(taskId);
    } else {
      final data = taskSnapshot.data();
      final dueDate = data?['dueDate'];

      if (dueDate is Timestamp) {
        final dateTime = dueDate.toDate();

        if (dateTime.isAfter(DateTime.now())) {
          try {
            await _notificationService.scheduleTaskReminder(
              taskId: taskId,
              title: data?['title'] ?? 'Task Reminder',
              reminderDateTime: dateTime,
            );
          } catch (e) {
            debugPrint('Reminder rescheduling failed: $e');
          }
        }
      }
    }
  }

  // Delete Task
  Future<void> deleteTask(String taskId) async {
    await _firestore.collection('tasks').doc(taskId).delete();

    await _notificationService.cancelTaskReminder(taskId);
  }
}
