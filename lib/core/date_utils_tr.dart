class DateUtilsTr {
  static const List<String> months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static const List<String> monthsShort = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];

  static const List<String> weekdays = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static const List<String> weekdaysShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  static DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String formatLong(DateTime d) =>
      '${d.day} ${months[d.month - 1]} ${d.year}, ${weekdays[d.weekday - 1]}';

  static String formatShort(DateTime d) =>
      '${d.day} ${monthsShort[d.month - 1]} ${weekdaysShort[d.weekday - 1]}';

  static String formatDayMonth(DateTime d) => '${d.day} ${months[d.month - 1]}';

  static String formatMonthYear(DateTime d) => '${months[d.month - 1]} ${d.year}';

  static String formatTime(int minutesFromMidnight) {
    final normalized = ((minutesFromMidnight % 1440) + 1440) % 1440;
    final h = (normalized ~/ 60).toString().padLeft(2, '0');
    final m = (normalized % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatDurationRemaining(Duration d) {
    if (d.isNegative) return 'Başladı';
    final totalHours = d.inHours;
    final days = totalHours ~/ 24;
    final hours = totalHours % 24;
    final mins = d.inMinutes % 60;
    if (days > 0) return '$days gün $hours sa';
    if (hours > 0) return '$hours sa $mins dk';
    return '$mins dk';
  }
}
