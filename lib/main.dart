import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db/database_helper.dart';
import 'models/book_models.dart';
import 'screens/book_detail_screen.dart';
import 'widgets/book_form_sheet.dart';
import 'widgets/quick_quote_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyBookshelfApp());
}

class MyBookshelfApp extends StatefulWidget {
  const MyBookshelfApp({super.key});

  @override
  State<MyBookshelfApp> createState() => _MyBookshelfAppState();
}

class _MyBookshelfAppState extends State<MyBookshelfApp> {
  bool _darkMode = false;
  double _textScale = 1.0;
  int _yearlyGoal = 12;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _darkMode = prefs.getBool('dark_mode') ?? false;
      _textScale = prefs.getDouble('text_scale') ?? 1.0;
      _yearlyGoal = prefs.getInt('yearly_goal') ?? 12;
    });
  }

  Future<void> _setDarkMode(bool value) async {
    setState(() => _darkMode = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
  }

  Future<void> _setTextScale(double value) async {
    setState(() => _textScale = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('text_scale', value);
  }

  Future<void> _setYearlyGoal(int value) async {
    final clean = value.clamp(1, 500);
    setState(() => _yearlyGoal = clean);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('yearly_goal', clean);
  }

  @override
  Widget build(BuildContext context) {
    final lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFB45309),
        surface: const Color(0xFFFAF8F5),
      ),
      scaffoldBackgroundColor: const Color(0xFFFAF8F5),
    );

    final darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFD97706),
        brightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'စာအုပ်စင်',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(_textScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: HomeScreen(
        darkMode: _darkMode,
        textScale: _textScale,
        yearlyGoal: _yearlyGoal,
        onToggleDarkMode: _setDarkMode,
        onChangeTextScale: _setTextScale,
        onChangeYearlyGoal: _setYearlyGoal,
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool darkMode;
  final double textScale;
  final int yearlyGoal;
  final ValueChanged<bool> onToggleDarkMode;
  final ValueChanged<double> onChangeTextScale;
  final ValueChanged<int> onChangeYearlyGoal;

  const HomeScreen({
    super.key,
    required this.darkMode,
    required this.textScale,
    required this.yearlyGoal,
    required this.onToggleDarkMode,
    required this.onChangeTextScale,
    required this.onChangeYearlyGoal,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;
  List<BookItem> _books = [];
  List<BookQuote> _quotes = [];
  String _search = '';
  String _statusFilter = 'all';
  String _quoteSearch = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final books = await DatabaseHelper.instance.getAllBooks();
    final quotes = await DatabaseHelper.instance.getAllQuotes();
    if (mounted) {
      setState(() {
        _books = books;
        _quotes = quotes;
        _loading = false;
      });
    }
  }

  Future<void> _openAddBook() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const BookFormSheet(),
    );
    if (saved == true) await _refresh();
  }

  Future<void> _openQuickQuote() async {
    if (_books.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('စာအုပ်တစ်အုပ် အရင်ထည့်ပေးပါ')),
      );
      await _openAddBook();
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => QuickQuoteSheet(books: _books),
    );
    if (saved == true) {
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('စာသားမှတ်စု သိမ်းဆည်းပြီးပါပြီ')),
        );
      }
    }
  }

  Future<void> _quickMarkFinished(BookItem book) async {
    final updated = book.copyWith(
      status: 'completed',
      currentPage: book.totalPages,
      finishDate:
          book.finishDate.isEmpty ? AppConstants.todayIso() : book.finishDate,
    );
    await DatabaseHelper.instance.updateBook(updated);
    await _refresh();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('“${book.title}” ဖတ်ပြီးကြောင်း မှတ်သားပြီးပါပြီ')),
      );
    }
  }

  Future<void> _quickAdd10(BookItem book) async {
    final next = (book.currentPage + 10).clamp(0, book.totalPages);
    final isDone = next >= book.totalPages;
    final updated = book.copyWith(
      currentPage: next,
      status: isDone ? 'completed' : 'reading',
      finishDate: isDone && book.finishDate.isEmpty
          ? AppConstants.todayIso()
          : book.finishDate,
    );
    await DatabaseHelper.instance.updateBook(updated);
    await _refresh();
  }

  Future<void> _showGoalDialog() async {
    final ctrl = TextEditingController(text: widget.yearlyGoal.toString());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('နှစ်စဉ်စာဖတ်ရည်မှန်းချက်'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'တစ်နှစ်အတွင်း ဖတ်မည့်စာအုပ်အရေအတွက်',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('မလုပ်တော့ပါ'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim());
              if (val != null && val > 0) {
                widget.onChangeYearlyGoal(val);
              }
              Navigator.pop(ctx);
            },
            child: const Text('သိမ်းမည်'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBackupDialog() async {
    final importCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup & Restore (JSON)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  final jsonStr =
                      await DatabaseHelper.instance.exportBackupJson();
                  await Clipboard.setData(ClipboardData(text: jsonStr));
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'JSON Backup ကို Clipboard ထဲ Copy ကူးပြီးပါပြီ'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.copy_all_rounded),
                label: const Text('Backup JSON Copy ကူးမည်'),
              ),
              const SizedBox(height: 14),
              const Text('Backup JSON ပြန်သွင်းရန်:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextField(
                controller: importCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Backup JSON ကို ဒီမှာ Paste လုပ်ပါ...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ပိတ်မည်'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = importCtrl.text.trim();
              if (raw.isEmpty) return;
              try {
                final count =
                    await DatabaseHelper.instance.importBackupJson(raw);
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('စာအုပ် $count အုပ် ပြန်သွင်းပြီးပါပြီ')),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('JSON ပုံစံ မမှန်ကန်ပါ')),
                  );
                }
              }
            },
            child: const Text('ပြန်သွင်းမည်'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ဒေတာအားလုံး ဖျက်မှာ သေချာပါသလား?'),
        content: const Text(
            'သိမ်းထားသော စာအုပ်စာရင်း၊ ဝယ်ယူမှုနှင့် စာသားမှတ်စုအားလုံး ပျက်သွားပါမည်။ Backup အရင်ယူထားရန် အကြံပြုပါသည်။'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('မဖျက်တော့ပါ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('အားလုံးဖျက်မည်'),
          ),
        ],
      ),
    );
    if (ok == true) {
      for (final b in _books) {
        if (b.id != null) await DatabaseHelper.instance.deleteBook(b.id!);
      }
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ဒေတာအားလုံး ရှင်းလင်းပြီးပါပြီ')),
        );
      }
    }
  }

  Widget _buildSettingsDrawer(int ownedCount, int completedCount) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF92400E), Color(0xFFB45309)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.menu_book_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'စာအုပ်စင် — Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ပိုင်ဆိုင် $ownedCount အုပ် • ဖတ်ပြီး $completedCount အုပ် • စာသား ${_quotes.length} ခု',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Reading Goal
            ListTile(
              leading: const Icon(Icons.flag_rounded, color: Color(0xFFB45309)),
              title: const Text('နှစ်စဉ်စာဖတ်ရည်မှန်းချက်'),
              subtitle: Text('$completedCount / ${widget.yearlyGoal} အုပ်'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                _showGoalDialog();
              },
            ),

            // Dark Mode
            SwitchListTile(
              secondary: Icon(
                widget.darkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: const Color(0xFFB45309),
              ),
              title: const Text('ညဘက်ဖတ်မုဒ် (Dark Mode)'),
              subtitle: Text(widget.darkMode ? 'ဖွင့်ထားသည်' : 'ပိတ်ထားသည်'),
              value: widget.darkMode,
              onChanged: widget.onToggleDarkMode,
            ),

            // Text Size
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.text_fields_rounded,
                          size: 22, color: Color(0xFFB45309)),
                      const SizedBox(width: 14),
                      Text(
                        'စာလုံးအရွယ်အစား',
                        style: TextStyle(
                          fontSize: 15,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 0.95, label: Text('သေး')),
                      ButtonSegment(value: 1.0, label: Text('ပုံမှန်')),
                      ButtonSegment(value: 1.15, label: Text('ကြီး')),
                    ],
                    selected: {widget.textScale},
                    onSelectionChanged: (s) => widget.onChangeTextScale(s.first),
                  ),
                ],
              ),
            ),

            const Divider(height: 24),

            // Backup & Restore
            ListTile(
              leading: const Icon(Icons.backup_rounded, color: Color(0xFF059669)),
              title: const Text('Backup & Restore (JSON)'),
              subtitle: const Text('စာအုပ်နှင့် စာသားများ သိမ်းရန် / ပြန်သွင်းရန်'),
              onTap: () {
                Navigator.pop(context);
                _showBackupDialog();
              },
            ),

            // Clear Data
            ListTile(
              leading: const Icon(Icons.delete_sweep_rounded, color: Colors.red),
              title: const Text('ဒေတာအားလုံး ရှင်းလင်းမည်',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmClearAll();
              },
            ),

            const Divider(height: 24),
            const ListTile(
              leading: Icon(Icons.info_outline_rounded),
              title: Text('စာအုပ်စင် App'),
              subtitle: Text('Version 1.0.0 • Offline SQLite'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ownedCount = _books.where((b) => b.ownership == 'owned').length;
    final readingCount = _books.where((b) => b.status == 'reading').length;
    final completedCount = _books.where((b) => b.status == 'completed').length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      drawer: _buildSettingsDrawer(ownedCount, completedCount),
      appBar: AppBar(
        backgroundColor: isDark ? null : const Color(0xFFFAF8F5),
        surfaceTintColor: Colors.transparent,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('စာအုပ်စင်',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('စာအုပ်စာရင်း၊ ဝယ်ယူမှုနှင့် စာသားမှတ်စု',
                style: TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6D28D9),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _openQuickQuote,
              icon: const Icon(Icons.format_quote_rounded, size: 18),
              label: const Text('စာသားမှတ်', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _navIndex,
              children: [
                _buildLibraryTab(ownedCount, readingCount, completedCount),
                _buildQuotesTab(),
                _buildPurchasesTab(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFB45309),
        foregroundColor: Colors.white,
        onPressed: _navIndex == 1 ? _openQuickQuote : _openAddBook,
        icon: Icon(_navIndex == 1 ? Icons.format_quote_rounded : Icons.add),
        label: Text(_navIndex == 1 ? 'စာသားမှတ်မည်' : 'စာအုပ်ထည့်မည်'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.library_books_outlined),
            selectedIcon: const Icon(Icons.library_books),
            label: 'စာအုပ်စင် (${_books.length})',
          ),
          NavigationDestination(
            icon: const Icon(Icons.format_quote_outlined),
            selectedIcon: const Icon(Icons.format_quote),
            label: 'စာသား (${_quotes.length})',
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            selectedIcon: const Icon(Icons.shopping_bag),
            label: 'ဝယ်ယူမှု ($ownedCount)',
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryTab(int owned, int reading, int completed) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor =
        isDark ? Colors.white12 : const Color(0xFFE8E2D9);

    final q = _search.trim().toLowerCase();
    final filtered = _books.where((b) {
      if (_statusFilter == 'owned' && b.ownership != 'owned') return false;
      if (_statusFilter != 'all' &&
          _statusFilter != 'owned' &&
          b.status != _statusFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${b.title} ${b.author} ${b.category} ${b.shop} ${b.purchaseDate} ${b.summary}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // Stats Row
        Row(
          children: [
            _statCard('ပိုင်ဆိုင်', '$owned အုပ်', const Color(0xFFB45309),
                cardColor, borderColor),
            const SizedBox(width: 8),
            _statCard('ဖတ်နေဆဲ', '$reading အုပ်', const Color(0xFF2563EB),
                cardColor, borderColor),
            const SizedBox(width: 8),
            _statCard('ဖတ်ပြီး', '$completed / ${widget.yearlyGoal}',
                const Color(0xFF059669), cardColor, borderColor),
          ],
        ),
        const SizedBox(height: 12),

        // Search
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: InputDecoration(
            hintText: 'စာအုပ်အမည်၊ စာရေးဆရာ၊ ဆိုင် ရှာရန်...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: cardColor,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('all', 'အားလုံး'),
              _filterChip('owned', 'ဝယ်ထားပြီး'),
              _filterChip('reading', 'ဖတ်နေဆဲ'),
              _filterChip('completed', 'ဖတ်ပြီး'),
              _filterChip('want', 'ဖတ်ရန်စာရင်း'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text('စာအုပ်မတွေ့သေးပါ',
                  style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ...filtered.map((b) => _buildBookCard(b, cardColor, borderColor)),
      ],
    );
  }

  Widget _statCard(String label, String value, Color accent, Color cardColor,
      Color borderColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold, color: accent)),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final selected = _statusFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: const Color(0xFFB45309),
        labelStyle: TextStyle(
          color: selected ? Colors.white : null,
          fontSize: 12,
        ),
        onSelected: (_) => setState(() => _statusFilter = key),
      ),
    );
  }

  Widget _buildBookCard(BookItem book, Color cardColor, Color borderColor) {
    final quoteCount = _quotes.where((q) => q.bookId == book.id).length;
    return GestureDetector(
      onTap: () async {
        final changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)),
        );
        if (changed == true) await _refresh();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: Color(book.colorValue),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(book.title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(book.author,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(45),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      AppConstants.statusLabel(book.status),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (book.purchaseDate.isNotEmpty || book.shop.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'ဝယ်ရက်: ${book.purchaseDate.isEmpty ? "—" : book.purchaseDate}${book.shop.isNotEmpty ? " • ${book.shop}" : ""}',
                        style:
                            const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${book.currentPage} / ${book.totalPages} စာမျက်နှာ',
                          style: const TextStyle(fontSize: 12)),
                      Text('${book.progressPercent}%',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  LinearProgressIndicator(
                    value: book.progress,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: Colors.grey.withAlpha(40),
                    color: book.status == 'completed'
                        ? const Color(0xFF059669)
                        : const Color(0xFFD97706),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6D28D9).withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'စာသား $quoteCount',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF7C3AED),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Spacer(),
                      if (book.status == 'reading')
                        TextButton(
                          onPressed: () => _quickAdd10(book),
                          child: const Text('+10 မျက်နှာ',
                              style: TextStyle(fontSize: 12)),
                        ),
                      if (book.status != 'completed')
                        TextButton.icon(
                          onPressed: () => _quickMarkFinished(book),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('ဖတ်ပြီး',
                              style: TextStyle(fontSize: 12)),
                        )
                      else if (book.finishDate.isNotEmpty)
                        Text('ပြီး: ${book.finishDate}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF059669),
                                fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuotesTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor =
        isDark ? Colors.white12 : const Color(0xFFE8E2D9);

    final bookMap = {for (final b in _books) b.id: b};
    final q = _quoteSearch.trim().toLowerCase();
    final filtered = _quotes.where((item) {
      if (q.isEmpty) return true;
      final b = bookMap[item.bookId];
      final hay =
          '${item.text} ${item.note} ${item.page} ${b?.title ?? ""} ${b?.author ?? ""}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        TextField(
          onChanged: (v) => setState(() => _quoteSearch = v),
          decoration: InputDecoration(
            hintText: 'မှတ်ထားသော စာသား သို့မဟုတ် စာအုပ်အမည် ရှာရန်...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: cardColor,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text('မှတ်ထားသည့် စာသား မရှိသေးပါ',
                  style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ...filtered.map((item) {
            final b = bookMap[item.bookId];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Color(b?.colorValue ?? 0xFF92400E),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          b?.title ?? 'စာအုပ်',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Spacer(),
                      if (item.page.isNotEmpty)
                        Text(item.page,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('“${item.text}”',
                      style: const TextStyle(fontSize: 15, height: 1.5)),
                  if (item.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('မှတ်ချက်: ${item.note}',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('— ${b?.author ?? ""}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: item.text));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('စာသားကို Copy ကူးပြီးပါပြီ')),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 18, color: Colors.red),
                        onPressed: () async {
                          if (item.id != null) {
                            await DatabaseHelper.instance.deleteQuote(item.id!);
                            await _refresh();
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPurchasesTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor =
        isDark ? Colors.white12 : const Color(0xFFE8E2D9);

    final owned = _books.where((b) => b.ownership == 'owned').toList()
      ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
    final totalSpent = owned.fold<int>(0, (sum, b) => sum + b.price);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          children: [
            _statCard('ဝယ်ထားသည့်စာအုပ်', '${owned.length} အုပ်',
                const Color(0xFFB45309), cardColor, borderColor),
            const SizedBox(width: 8),
            _statCard('စုစုပေါင်းကုန်ကျ', AppConstants.formatMmk(totalSpent),
                const Color(0xFF065F46), cardColor, borderColor),
          ],
        ),
        const SizedBox(height: 12),
        if (owned.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text('ဝယ်ယူထားသည့် စာအုပ်မှတ်တမ်း မရှိသေးပါ',
                  style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ...owned.map((b) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: ListTile(
                  onTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => BookDetailScreen(book: b)),
                    );
                    if (changed == true) await _refresh();
                  },
                  title: Text(b.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${b.author}\nဝယ်ရက်: ${b.purchaseDate.isEmpty ? "—" : b.purchaseDate}${b.shop.isNotEmpty ? " • ${b.shop}" : ""}',
                  ),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(AppConstants.formatMmk(b.price),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(AppConstants.statusLabel(b.status),
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF059669))),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}
