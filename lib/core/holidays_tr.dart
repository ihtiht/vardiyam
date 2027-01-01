class TrHoliday {
  final DateTime date;
  final String name;
  final bool isReligious;

  const TrHoliday(this.date, this.name, {this.isReligious = false});
}

/// 2026–2029 Türkiye resmi ve dini tatilleri (çevrimdışı yerleşik liste).
class TurkishHolidays {
  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static final List<TrHoliday> all = _buildAll();

  static final Map<String, TrHoliday> _byDate = {
    for (final h in all) _key(h.date): h,
  };

  static TrHoliday? forDate(DateTime d) => _byDate[_key(d)];

  static List<TrHoliday> upcomingFrom(DateTime from, {int limit = 16}) {
    final start = DateTime.utc(from.year, from.month, from.day);
    return all
        .where((h) => !h.date.isBefore(start))
        .take(limit)
        .toList();
  }

  static List<TrHoliday> _buildAll() {
    final list = <TrHoliday>[];
    for (final year in [2026, 2027, 2028, 2029]) {
      list.addAll([
        TrHoliday(DateTime.utc(year, 1, 1), 'Yılbaşı'),
        TrHoliday(DateTime.utc(year, 4, 23), 'Ulusal Egemenlik ve Çocuk Bayramı'),
        TrHoliday(DateTime.utc(year, 5, 1), 'Emek ve Dayanışma Günü'),
        TrHoliday(DateTime.utc(year, 5, 19), 'Atatürk\'ü Anma, Gençlik ve Spor Bayramı'),
        TrHoliday(DateTime.utc(year, 7, 15), 'Demokrasi ve Millî Birlik Günü'),
        TrHoliday(DateTime.utc(year, 8, 30), 'Zafer Bayramı'),
        TrHoliday(DateTime.utc(year, 10, 29), 'Cumhuriyet Bayramı'),
      ]);
    }

    // Ramazan & Kurban Bayramları (yaklaşık / Diyanet takvimine uyumlu tarihler)
    list.addAll([
      // 2026
      TrHoliday(DateTime.utc(2026, 3, 20), 'Ramazan Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2026, 3, 21), 'Ramazan Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2026, 3, 22), 'Ramazan Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2026, 5, 27), 'Kurban Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2026, 5, 28), 'Kurban Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2026, 5, 29), 'Kurban Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2026, 5, 30), 'Kurban Bayramı 4. Gün', isReligious: true),

      // 2027
      TrHoliday(DateTime.utc(2027, 3, 9), 'Ramazan Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2027, 3, 10), 'Ramazan Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2027, 3, 11), 'Ramazan Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2027, 5, 16), 'Kurban Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2027, 5, 17), 'Kurban Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2027, 5, 18), 'Kurban Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2027, 5, 19), 'Kurban Bayramı 4. Gün', isReligious: true),

      // 2028
      TrHoliday(DateTime.utc(2028, 2, 26), 'Ramazan Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2028, 2, 27), 'Ramazan Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2028, 2, 28), 'Ramazan Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2028, 5, 5), 'Kurban Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2028, 5, 6), 'Kurban Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2028, 5, 7), 'Kurban Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2028, 5, 8), 'Kurban Bayramı 4. Gün', isReligious: true),

      // 2029
      TrHoliday(DateTime.utc(2029, 2, 14), 'Ramazan Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2029, 2, 15), 'Ramazan Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2029, 2, 16), 'Ramazan Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2029, 4, 24), 'Kurban Bayramı 1. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2029, 4, 25), 'Kurban Bayramı 2. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2029, 4, 26), 'Kurban Bayramı 3. Gün', isReligious: true),
      TrHoliday(DateTime.utc(2029, 4, 27), 'Kurban Bayramı 4. Gün', isReligious: true),
    ]);

    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }
}
