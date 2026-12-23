/// Bir kitabın belirli bir sayfasına eklenmiş yer imi ve isteğe bağlı not.
class Bookmark {
  const Bookmark({
    this.id,
    required this.bookId,
    required this.pageNumber,
    this.note = '',
    required this.createdAt,
  });

  final int? id;
  final int bookId;
  final int pageNumber;
  final String note;
  final DateTime createdAt;

  Bookmark copyWith({
    int? id,
    int? bookId,
    int? pageNumber,
    String? note,
    DateTime? createdAt,
  }) {
    return Bookmark(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'book_id': bookId,
      'page_number': pageNumber,
      'note': note,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Bookmark.fromMap(Map<String, Object?> map) {
    return Bookmark(
      id: map['id'] as int?,
      bookId: map['book_id'] as int,
      pageNumber: map['page_number'] as int,
      note: (map['note'] as String?) ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Bookmark &&
            other.id == id &&
            other.bookId == bookId &&
            other.pageNumber == pageNumber &&
            other.note == note &&
            other.createdAt == createdAt);
  }

  @override
  int get hashCode => Object.hash(id, bookId, pageNumber, note, createdAt);
}
