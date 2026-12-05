/// Vietnamese date, weight, age, and relative time formatters.
abstract final class VnFormatters {
  static String dateFull(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  static String dateShort(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d thg $m';
  }

  static String weekdayDate(DateTime date) {
    final weekday = switch (date.weekday) {
      DateTime.monday => 'Thứ Hai',
      DateTime.tuesday => 'Thứ Ba',
      DateTime.wednesday => 'Thứ Tư',
      DateTime.thursday => 'Thứ Năm',
      DateTime.friday => 'Thứ Sáu',
      DateTime.saturday => 'Thứ Bảy',
      _ => 'Chủ Nhật',
    };
    return '$weekday, ${dateFull(date)}';
  }

  static String weightKg(double value) {
    return '${value.toStringAsFixed(1).replaceAll('.', ',')} kg';
  }

  static String weightDelta(double delta) {
    final sign = delta > 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1).replaceAll('.', ',')} kg';
  }

  static String relativeDue(DateTime dueDate, DateTime reference) {
    final today = DateTime(reference.year, reference.month, reference.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Ngày mai';
    if (diff > 1) return 'Còn $diff ngày';
    if (diff == -1) return 'Trễ 1 ngày';
    return 'Quá hạn ${diff.abs()} ngày';
  }

  static String petAge(DateTime birthDate, DateTime reference) {
    var years = reference.year - birthDate.year;
    var months = reference.month - birthDate.month;
    if (reference.day < birthDate.day) {
      months -= 1;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    if (years <= 0) {
      return '${months.clamp(1, 11)} tháng tuổi';
    }
    if (months == 0) {
      return '$years tuổi';
    }
    return '$years tuổi $months tháng';
  }

  static String greetingForHour(int hour) {
    if (hour < 11) return 'Chào buổi sáng';
    if (hour < 14) return 'Chào buổi trưa';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }
}
