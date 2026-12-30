import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/book_models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('my_bookshelf_v1.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        author TEXT NOT NULL,
        category TEXT NOT NULL,
        ownership TEXT NOT NULL,
        purchaseDate TEXT NOT NULL,
        shop TEXT NOT NULL,
        price INTEGER NOT NULL,
        status TEXT NOT NULL,
        currentPage INTEGER NOT NULL,
        totalPages INTEGER NOT NULL,
        startDate TEXT NOT NULL,
        finishDate TEXT NOT NULL,
        rating INTEGER NOT NULL,
        colorValue INTEGER NOT NULL,
        summary TEXT NOT NULL,
        createdAt INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE quotes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bookId INTEGER NOT NULL,
        text TEXT NOT NULL,
        page TEXT NOT NULL,
        note TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        FOREIGN KEY (bookId) REFERENCES books (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE chapter_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bookId INTEGER NOT NULL,
        title TEXT NOT NULL,
        page TEXT NOT NULL,
        body TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        FOREIGN KEY (bookId) REFERENCES books (id) ON DELETE CASCADE
      )
    ''');

    await _seedStarterData(db);
  }

  Future<void> _seedStarterData(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final b1 = await db.insert('books', BookItem(
      title: 'Atomic Habits',
      author: 'James Clear',
      category: 'ကိုယ်ရည်ကိုယ်သွေး',
      ownership: 'owned',
      purchaseDate: '2026-10-02',
      shop: 'စာပေလောက',
      price: 18500,
      status: 'completed',
      currentPage: 320,
      totalPages: 320,
      startDate: '2026-10-05',
      finishDate: '2026-10-24',
      rating: 5,
      colorValue: 0xFF92400E,
      summary: 'နေ့စဉ် ၁% တိုးတက်အောင် အလေ့အကျင့်ကောင်းများ တည်ဆောက်နည်း။',
      createdAt: now - 3000,
    ).toMap());

    await db.insert('quotes', BookQuote(
      bookId: b1,
      text: 'You do not rise to the level of your goals. You fall to the level of your systems.',
      page: 'p.27',
      note: 'စနစ်ကောင်းတစ်ခု တည်ဆောက်ဖို့ အရေးကြီးဆုံး',
      createdAt: now - 2500,
    ).toMap());

    final b2 = await db.insert('books', BookItem(
      title: 'Man’s Search for Meaning',
      author: 'Viktor E. Frankl',
      category: 'စိတ်ပညာ',
      ownership: 'owned',
      purchaseDate: '2026-12-10',
      shop: 'Online Bookshop',
      price: 14000,
      status: 'reading',
      currentPage: 112,
      totalPages: 184,
      startDate: '2026-12-12',
      rating: 5,
      colorValue: 0xFF065F46,
      summary: 'ခက်ခဲတဲ့ အခြေအနေတွေကြားမှာ ဘဝရဲ့ အဓိပ္ပာယ်ကို ရှာဖွေခြင်း။',
      createdAt: now - 2000,
    ).toMap());

    await db.insert('quotes', BookQuote(
      bookId: b2,
      text: 'Between stimulus and response there is a space. In that space is our power to choose our response.',
      page: 'p.86',
      note: 'တုံ့ပြန်မှုကို ကိုယ်တိုင်ရွေးချယ်နိုင်စွမ်း',
      createdAt: now - 1500,
    ).toMap());

    await db.insert('books', BookItem(
      title: 'Meditations',
      author: 'Marcus Aurelius',
      category: 'ဒဿနိက',
      ownership: 'owned',
      purchaseDate: '2026-12-18',
      shop: 'မြစ်ကြီးနား စာအုပ်ဆိုင်',
      price: 12000,
      status: 'reading',
      currentPage: 68,
      totalPages: 256,
      startDate: '2026-12-20',
      rating: 4,
      colorValue: 0xFF3730A3,
      summary: 'Stoic အတွေးအခေါ်များနှင့် နေ့စဉ်စိတ်တည်ငြိမ်မှု လေ့ကျင့်ခန်း။',
      createdAt: now - 1000,
    ).toMap());
  }

  // Books CRUD
  Future<List<BookItem>> getAllBooks() async {
    final db = await database;
    final rows = await db.query('books', orderBy: 'createdAt DESC');
    return rows.map((e) => BookItem.fromMap(e)).toList();
  }

  Future<int> insertBook(BookItem book) async {
    final db = await database;
    return await db.insert('books', book.toMap());
  }

  Future<int> updateBook(BookItem book) async {
    final db = await database;
    return await db.update(
      'books',
      book.toMap(),
      where: 'id = ?',
      whereArgs: [book.id],
    );
  }

  Future<int> deleteBook(int id) async {
    final db = await database;
    return await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }

  // Quotes CRUD
  Future<List<BookQuote>> getAllQuotes() async {
    final db = await database;
    final rows = await db.query('quotes', orderBy: 'createdAt DESC');
    return rows.map((e) => BookQuote.fromMap(e)).toList();
  }

  Future<List<BookQuote>> getQuotesForBook(int bookId) async {
    final db = await database;
    final rows = await db.query(
      'quotes',
      where: 'bookId = ?',
      whereArgs: [bookId],
      orderBy: 'createdAt DESC',
    );
    return rows.map((e) => BookQuote.fromMap(e)).toList();
  }

  Future<int> insertQuote(BookQuote quote) async {
    final db = await database;
    return await db.insert('quotes', quote.toMap());
  }

  Future<int> deleteQuote(int id) async {
    final db = await database;
    return await db.delete('quotes', where: 'id = ?', whereArgs: [id]);
  }

  // Chapter Notes CRUD
  Future<List<ChapterNote>> getNotesForBook(int bookId) async {
    final db = await database;
    final rows = await db.query(
      'chapter_notes',
      where: 'bookId = ?',
      whereArgs: [bookId],
      orderBy: 'createdAt DESC',
    );
    return rows.map((e) => ChapterNote.fromMap(e)).toList();
  }

  Future<int> insertChapterNote(ChapterNote note) async {
    final db = await database;
    return await db.insert('chapter_notes', note.toMap());
  }

  Future<int> deleteChapterNote(int id) async {
    final db = await database;
    return await db.delete('chapter_notes', where: 'id = ?', whereArgs: [id]);
  }

  // JSON Backup Export & Import
  Future<String> exportBackupJson() async {
    final db = await database;
    final books = await db.query('books', orderBy: 'createdAt DESC');
    final quotes = await db.query('quotes', orderBy: 'createdAt DESC');
    final notes = await db.query('chapter_notes', orderBy: 'createdAt DESC');
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'books': books,
      'quotes': quotes,
      'chapter_notes': notes,
    });
  }

  Future<int> importBackupJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final booksList = (decoded['books'] as List<dynamic>? ?? []);
    final quotesList = (decoded['quotes'] as List<dynamic>? ?? []);
    final notesList = (decoded['chapter_notes'] as List<dynamic>? ?? []);

    final db = await database;
    int importedCount = 0;

    await db.transaction((txn) async {
      final Map<int, int> oldToNewBookId = {};
      for (final raw in booksList) {
        final m = Map<String, dynamic>.from(raw as Map);
        final oldId = m['id'] as int?;
        m.remove('id');
        final newId = await txn.insert('books', m);
        if (oldId != null) oldToNewBookId[oldId] = newId;
        importedCount++;
      }

      for (final raw in quotesList) {
        final m = Map<String, dynamic>.from(raw as Map);
        final oldBookId = m['bookId'] as int?;
        if (oldBookId != null && oldToNewBookId.containsKey(oldBookId)) {
          m.remove('id');
          m['bookId'] = oldToNewBookId[oldBookId];
          await txn.insert('quotes', m);
        }
      }

      for (final raw in notesList) {
        final m = Map<String, dynamic>.from(raw as Map);
        final oldBookId = m['bookId'] as int?;
        if (oldBookId != null && oldToNewBookId.containsKey(oldBookId)) {
          m.remove('id');
          m['bookId'] = oldToNewBookId[oldBookId];
          await txn.insert('chapter_notes', m);
        }
      }
    });

    return importedCount;
  }
}
