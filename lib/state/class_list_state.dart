import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/class_model.dart';
import '../services/firestore_service.dart';

/// The teacher's class list, kept one step away from the widget tree.
class ClassListState extends ChangeNotifier {
  ClassListState({
    required AppUser teacher,
    FirestoreService? service,
  })  : _teacher = teacher,
        _service = service ?? FirestoreService() {
    _subscribe();
  }

  final AppUser _teacher;
  final FirestoreService _service;
  StreamSubscription<List<ClassModel>>? _subscription;

  final List<ClassModel> _classes = <ClassModel>[];
  bool _loading = true;
  String? _error;
  bool _creating = false;

  List<ClassModel> get classes => List<ClassModel>.unmodifiable(_classes);
  bool get loading => _loading;
  String? get error => _error;
  bool get creating => _creating;
  bool get isEmpty => !_loading && _classes.isEmpty;

  void _subscribe() {
    _subscription = _service.teacherClasses(_teacher.uid).listen(
      (List<ClassModel> value) {
        _classes
          ..clear()
          ..addAll(value);
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loading = false;
        _error = 'Could not load your classes. $error';
        notifyListeners();
      },
    );
  }

  Future<bool> createClass({
    required String name,
    required String section,
  }) async {
    _creating = true;
    notifyListeners();
    try {
      await _service.createClass(
        name: name,
        section: section,
        teacherId: _teacher.uid,
        teacherName: _teacher.name,
      );
      return true;
    } on DataFailure catch (failure) {
      _error = failure.message;
      return false;
    } finally {
      _creating = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
