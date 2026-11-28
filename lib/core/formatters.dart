import 'package:intl/intl.dart';

/// Date and time formatting for the attendance screens.
///
/// Every timestamp is shown in the phone's local time; Firestore stores UTC.
class Formatters {
  const Formatters._();

  static final DateFormat _date = DateFormat('EEE, MMM d');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _dateTime = DateFormat('MMM d, h:mm a');
  static final DateFormat _dayMonth = DateFormat('MMM d');
  static final DateFormat _iso = DateFormat('yyyy-MM-dd');

  static String day(DateTime value) => _date.format(value.toLocal());
  static String clock(DateTime value) => _time.format(value.toLocal());
  static String dateTime(DateTime value) => _dateTime.format(value.toLocal());
  static String dayMonth(DateTime value) => _dayMonth.format(value.toLocal());
  static String isoDate(DateTime value) => _iso.format(value.toLocal());

  /// "just now", "4 min ago", "2 h ago", then the plain date.
  static String relative(DateTime value) {
    final Duration diff = DateTime.now().difference(value);
    if (diff.inSeconds < 45) {
      return 'just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} h ago';
    }
    if (diff.inDays == 1) {
      return 'yesterday';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    }
    return _date.format(value.toLocal());
  }

  /// "1 credit", "3 credits" — used by the summary cards.
  static String count(int value, String singular, [String? plural]) {
    final String word = value == 1 ? singular : (plural ?? '${singular}s');
    return '$value $word';
  }
}
