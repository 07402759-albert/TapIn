import '../core/constants.dart';

/// Form validators used by the auth and class screens.
///
/// Keeping them out of the widgets means the same rule is applied everywhere a
/// value is entered, and each one can be unit-tested on its own.
class Validators {
  const Validators._();

  static final RegExp _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required.';
    }
    return null;
  }

  static String? email(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Email is required.';
    }
    if (!_emailPattern.hasMatch(text)) {
      return 'Enter a valid email, like juan@school.edu.';
    }
    return null;
  }

  static String? password(String? value) {
    final String text = value ?? '';
    if (text.isEmpty) {
      return 'Password is required.';
    }
    if (text.length < AppConstants.minPasswordLength) {
      return 'Use at least ${AppConstants.minPasswordLength} characters.';
    }
    return null;
  }

  static String? personName(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Full name is required.';
    }
    if (text.split(' ').where((String part) => part.isNotEmpty).length < 2) {
      return 'Enter your first and last name.';
    }
    return null;
  }

  static String? studentNumber(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Student number is required for students.';
    }
    if (text.length < 4) {
      return 'That student number looks too short.';
    }
    return null;
  }

  static String? className(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Class name is required.';
    }
    if (text.length > 60) {
      return 'Keep the class name under 60 characters.';
    }
    return null;
  }
}
