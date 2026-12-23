import 'dart:math' as math;

/// Kütüphanedeki bir PDF kitabını temsil eder.
class Book {
  const Book({
    this.id,
    required this.title,
    this.author = '',
    required this.filePath,
    this.coverPath,
    required this.totalPages,
    this.currentPage = 1,
    this.isFavorite = false,
    this.readingSeconds = 0,
    required this.addedAt,
    this.lastOpenedAt,
  });

  final int? id;
  final String title;
  final String author;
  final String filePath;
  final String? coverPath;
  final int totalPages;
  final int currentPage;
  final bool isFavorite;
  final int readingSeconds;
  final DateTime addedAt;
  final DateTime? lastOpenedAt;

  int get clampedPage {
    if (totalPages <= 0) return 1;
    return currentPage.clamp(1, totalPages);
  }

  /// 0.0 ile 1.0 arasında okuma ilerlemesi.
  double get progress {
    if (totalPages <= 0) return 0.0;
    if (totalPages == 1) return clampedPage >= 1 && lastOpenedAt != null ? 1.0 : 0.0;
    if (lastOpenedAt == null && clampedPage <= 1) return 0.0;
    return (clampedPage / totalPages).clamp(0.0, 1.0);
  }

  int get progressPercent => (progress * 100).round();

  bool get isFinished => totalPages > 0 && clampedPage >= totalPages && (lastOpenedAt != null || totalPages > 1);

  bool get isInProgress => !isFinished && (clampedPage > 1 || lastOpenedAt != null);

  int get remainingPages => math.max(0, totalPages - clampedPage);

  Book copyWith({
    int? id,
    String? title,
    String? author,
    String? filePath,
    String? coverPath,
    bool clearCoverPath = false,
    int? totalPages,
    int? currentPage,
    bool? isFavorite,
    int? readingSeconds,
    DateTime? addedAt,
    DateTime? lastOpenedAt,
    bool clearLastOpenedAt = false,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      filePath: filePath ?? this.filePath,
      coverPath: clearCoverPath ? null : (coverPath ?? this.coverPath),
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      isFavorite: isFavorite ?? this.isFavorite,
      readingSeconds: readingSeconds ?? this.readingSeconds,
      addedAt: addedAt ?? this.addedAt,
      lastOpenedAt: clearLastOpenedAt ? null : (lastOpenedAt ?? this.lastOpenedAt),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'author': author,
      'file_path': filePath,
      'cover_path': coverPath,
      'total_pages': totalPages,
      'current_page': clampedPage,
      'is_favorite': isFavorite ? 1 : 0,
      'reading_seconds': readingSeconds,
      'added_at': addedAt.millisecondsSinceEpoch,
      'last_opened_at': lastOpenedAt?.millisecondsSinceEpoch,
    };
  }

  factory Book.fromMap(Map<String, Object?> map) {
    final total = (map['total_pages'] as int?) ?? 0;
    final rawPage = (map['current_page'] as int?) ?? 1;
    final clamped = total > 0 ? rawPage.clamp(1, total) : 1;
    final lastOpenedMs = map['last_opened_at'] as int?;
    return Book(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? 'Adsız Kitap',
      author: (map['author'] as String?) ?? '',
      filePath: (map['file_path'] as String?) ?? '',
      coverPath: map['cover_path'] as String?,
      totalPages: total,
      currentPage: clamped,
      isFavorite: ((map['is_favorite'] as int?) ?? 0) == 1,
      readingSeconds: (map['reading_seconds'] as int?) ?? 0,
      addedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['added_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      ),
      lastOpenedAt: lastOpenedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastOpenedMs)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Book &&
            other.id == id &&
            other.title == title &&
            other.author == author &&
            other.filePath == filePath &&
            other.coverPath == coverPath &&
            other.totalPages == totalPages &&
            other.currentPage == currentPage &&
            other.isFavorite == isFavorite &&
            other.readingSeconds == readingSeconds &&
            other.addedAt == addedAt &&
            other.lastOpenedAt == lastOpenedAt);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        author,
        filePath,
        coverPath,
        totalPages,
        currentPage,
        isFavorite,
        readingSeconds,
        addedAt,
        lastOpenedAt,
      );
}
