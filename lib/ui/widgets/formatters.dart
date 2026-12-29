/// Okuma süresini (saniye) Türkçe okunaklı formata çevirir.
String formatReadingDuration(int totalSeconds) {
  if (totalSeconds <= 0) return '0 dk';
  if (totalSeconds < 60) return '< 1 dk';
  final totalMinutes = totalSeconds ~/ 60;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes dk';
  if (minutes == 0) return '$hours sa';
  return '$hours sa $minutes dk';
}

/// Dakika ağırlıklı kısa okuma süresi biçimlendiricisi (grafik etiketleri için).
String formatMinutesShort(int totalSeconds) {
  if (totalSeconds <= 0) return '0 dk';
  final totalMinutes = (totalSeconds / 60).round();
  if (totalMinutes <= 0) return '< 1 dk';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes dk';
  if (minutes == 0) return '$hours sa';
  return '$hours sa $minutes dk';
}

const List<String> _turkishMonths = [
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

const List<String> _turkishShortMonths = [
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

const List<String> _turkishShortWeekdays = [
  'Pzt',
  'Sal',
  'Çar',
  'Per',
  'Cum',
  'Cmt',
  'Paz',
];

const List<String> _turkishFullWeekdays = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

/// `29 Aralık, Salı` biçiminde Türkçe tam tarih döndürür.
String formatTurkishFullDate(DateTime date) {
  final month = _turkishMonths[(date.month - 1).clamp(0, 11)];
  final weekday = _turkishFullWeekdays[(date.weekday - 1).clamp(0, 6)];
  return '${date.day} $month, $weekday';
}

/// `14 Ara` biçiminde kısa Türkçe gün/ay döndürür.
String formatTurkishShortDate(DateTime date) {
  final month = _turkishShortMonths[(date.month - 1).clamp(0, 11)];
  return '${date.day} $month';
}

/// `Pzt`..`Paz` kısa Türkçe gün adı.
String shortTurkishWeekday(DateTime date) {
  return _turkishShortWeekdays[(date.weekday - 1).clamp(0, 6)];
}

/// `Pazartesi`..`Pazar` tam Türkçe gün adı.
String fullTurkishWeekday(DateTime date) {
  return _turkishFullWeekdays[(date.weekday - 1).clamp(0, 6)];
}

/// Günün saatine göre editoryal Türkçe selamlama döndürür.
String timeOfDayGreeting(DateTime now) {
  final hour = now.hour;
  if (hour >= 5 && hour < 12) return 'Günaydın';
  if (hour >= 12 && hour < 18) return 'İyi günler';
  if (hour >= 18 && hour < 23) return 'İyi akşamlar';
  return 'İyi geceler';
}
