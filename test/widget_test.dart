// Unit tests for the data models.
//
// These are pure Dart tests: they need no Firebase and no running app.

import 'package:flutter_test/flutter_test.dart';

import 'package:intern_management_system/models/task_model.dart';
import 'package:intern_management_system/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('fromJson reads every field', () {
      final user = UserModel.fromJson({
        'id': 'u1',
        'name': 'Sara',
        'email': 'sara@example.com',
        'role': 'intern',
        'progressPercentage': 40,
      });

      expect(user.id, 'u1');
      expect(user.name, 'Sara');
      expect(user.email, 'sara@example.com');
      expect(user.role, 'intern');
      expect(user.progressPercentage, 40);
    });

    test('toJson can be read back with fromJson', () {
      const user = UserModel(
        id: 'u1',
        name: 'Sara',
        email: 'sara@example.com',
        role: 'admin',
        progressPercentage: 75,
      );

      final restored = UserModel.fromJson(user.toJson());

      expect(restored.id, 'u1');
      expect(restored.name, 'Sara');
      expect(restored.role, 'admin');
      expect(restored.progressPercentage, 75);
    });

    test('fromJson falls back to safe defaults', () {
      final user = UserModel.fromJson({});

      expect(user.role, 'intern');
      expect(user.progressPercentage, 0);
      expect(user.name, '');
    });
  });

  group('TaskModel', () {
    const task = TaskModel(
      id: 't1',
      title: 'Write report',
      description: 'Draft the weekly report',
      status: 'Pending',
      assignedToUserId: 'u1',
    );

    test('isCompleted is false while Pending', () {
      expect(task.isCompleted, isFalse);
    });

    test('copyWith(status: Completed) marks it completed', () {
      final completed = task.copyWith(status: 'Completed');

      expect(completed.isCompleted, isTrue);
      expect(completed.id, 't1');
    });

    test('toJson keeps the assigned user id', () {
      expect(task.toJson()['assignedToUserId'], 'u1');
      expect(task.toJson()['status'], 'Pending');
    });
  });
}
