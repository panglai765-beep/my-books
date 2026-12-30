class BookItem {
  final int? id;
  final String title;
  final String author;
  final String category;
  final String ownership; // owned, wishlist, borrowed
  final String purchaseDate;
  final String shop;
  final int price;
  final String status; // reading, completed, want, paused
  final int currentPage;
  final int totalPages;
  final String startDate;
  final String finishDate;
  final int rating;
  final int colorValue;
  final String summary;
  final int createdAt;

  BookItem({
    this.id,
    required this.title,
    required this.author,
    this.category = 'ကိုယ်ရည်ကိုယ်သွေး',
    this.ownership = 'owned',
    this.purchaseDate = '',
    this.shop = '',
    this.price = 0,
    this.status = 'reading',
    this.currentPage = 0,
    this.totalPages = 250,
    this.startDate = '',
    this.finishDate = '',
    this.rating = 0,
    this.colorValue = 0xFF92400E,
    this.summary = '',
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  double get progress {
    if (totalPages <= 0) return 0;
    final p = currentPage / totalPages;
    if (p < 0) return 0;
    if (p > 1) return 1;
    return p;
  }

  int get progressPercent => (progress * 100).round();

  BookItem copyWith({
    int? id,
    String? title,
    String? author,
    String? category,
    String? ownership,
    String? purchaseDate,
    String? shop,
    int? price,
    String? status,
    int? currentPage,
    int? totalPages,
    String? startDate,
    String? finishDate,
    int? rating,
    int? colorValue,
    String? summary,
    int? createdAt,
  }) {
    return BookItem(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      category: category ?? this.category,
      ownership: ownership ?? this.ownership,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      shop: shop ?? this.shop,
      price: price ?? this.price,
      status: status ?? this.status,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      startDate: startDate ?? this.startDate,
      finishDate: finishDate ?? this.finishDate,
      rating: rating ?? this.rating,
      colorValue: colorValue ?? this.colorValue,
      summary: summary ?? this.summary,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'author': author,
      'category': category,
      'ownership': ownership,
      'purchaseDate': purchaseDate,
      'shop': shop,
      'price': price,
      'status': status,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'startDate': startDate,
      'finishDate': finishDate,
      'rating': rating,
      'colorValue': colorValue,
      'summary': summary,
      'createdAt': createdAt,
    };
  }

  factory BookItem.fromMap(Map<String, dynamic> map) {
    return BookItem(
      id: map['id'] as int?,
      title: (map['title'] ?? '') as String,
      author: (map['author'] ?? '') as String,
      category: (map['category'] ?? 'အခြား') as String,
      ownership: (map['ownership'] ?? 'owned') as String,
      purchaseDate: (map['purchaseDate'] ?? '') as String,
      shop: (map['shop'] ?? '') as String,
      price: (map['price'] ?? 0) as int,
      status: (map['status'] ?? 'reading') as String,
      currentPage: (map['currentPage'] ?? 0) as int,
      totalPages: (map['totalPages'] ?? 250) as int,
      startDate: (map['startDate'] ?? '') as String,
      finishDate: (map['finishDate'] ?? '') as String,
      rating: (map['rating'] ?? 0) as int,
      colorValue: (map['colorValue'] ?? 0xFF92400E) as int,
      summary: (map['summary'] ?? '') as String,
      createdAt: (map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch) as int,
    );
  }
}

class BookQuote {
  final int? id;
  final int bookId;
  final String text;
  final String page;
  final String note;
  final int createdAt;

  BookQuote({
    this.id,
    required this.bookId,
    required this.text,
    this.page = '',
    this.note = '',
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'bookId': bookId,
      'text': text,
      'page': page,
      'note': note,
      'createdAt': createdAt,
    };
  }

  factory BookQuote.fromMap(Map<String, dynamic> map) {
    return BookQuote(
      id: map['id'] as int?,
      bookId: map['bookId'] as int,
      text: (map['text'] ?? '') as String,
      page: (map['page'] ?? '') as String,
      note: (map['note'] ?? '') as String,
      createdAt: (map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch) as int,
    );
  }
}

class ChapterNote {
  final int? id;
  final int bookId;
  final String title;
  final String page;
  final String body;
  final int createdAt;

  ChapterNote({
    this.id,
    required this.bookId,
    required this.title,
    this.page = '',
    required this.body,
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'bookId': bookId,
      'title': title,
      'page': page,
      'body': body,
      'createdAt': createdAt,
    };
  }

  factory ChapterNote.fromMap(Map<String, dynamic> map) {
    return ChapterNote(
      id: map['id'] as int?,
      bookId: map['bookId'] as int,
      title: (map['title'] ?? '') as String,
      page: (map['page'] ?? '') as String,
      body: (map['body'] ?? '') as String,
      createdAt: (map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch) as int,
    );
  }
}

class AppConstants {
  static const List<String> categories = [
    'ကိုယ်ရည်ကိုယ်သွေး',
    'စိတ်ပညာ',
    'ဒဿနိက',
    'ဝတ္ထု',
    'စီးပွားရေး',
    'ဘာသာရေး',
    'သမိုင်း',
    'အခြား',
  ];

  static const List<int> coverColors = [
    0xFF92400E, // Amber brown
    0xFF065F46, // Emerald
    0xFF3730A3, // Indigo
    0xFF9F1239, // Rose
    0xFF334155, // Slate
    0xFF115E59, // Teal
  ];

  static String statusLabel(String status) {
    switch (status) {
      case 'reading':
        return 'ဖတ်နေဆဲ';
      case 'completed':
        return 'ဖတ်ပြီး';
      case 'want':
        return 'ဖတ်ရန်စာရင်း';
      case 'paused':
        return 'ခဏရပ်ထား';
      default:
        return status;
    }
  }

  static String ownershipLabel(String ownership) {
    switch (ownership) {
      case 'owned':
        return 'ဝယ်ထားပြီး';
      case 'wishlist':
        return 'ဝယ်ရန်စာရင်း';
      case 'borrowed':
        return 'ငှားဖတ် / E-book';
      default:
        return ownership;
    }
  }

  static String todayIso() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatMmk(int amount) {
    if (amount <= 0) return '—';
    final s = amount.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final revIdx = s.length - i;
      if (i > 0 && revIdx % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return '${buf.toString()} ကျပ်';
  }
}
