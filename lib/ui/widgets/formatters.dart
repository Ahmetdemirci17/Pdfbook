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
