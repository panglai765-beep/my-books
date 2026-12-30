import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/book_models.dart';
import '../widgets/book_form_sheet.dart';
import '../widgets/quick_quote_sheet.dart';

class BookDetailScreen extends StatefulWidget {
  final BookItem book;

  const BookDetailScreen({super.key, required this.book});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen>
    with SingleTickerProviderStateMixin {
  late BookItem _book;
  late TabController _tabController;
  List<BookQuote> _quotes = [];
  List<ChapterNote> _notes = [];
  late TextEditingController _summaryCtrl;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    _summaryCtrl = TextEditingController(text: _book.summary);
    _tabController = TabController(length: 3, vsync: this);
    _loadDetails();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetails() async {
    if (_book.id == null) return;
    final allBooks = await DatabaseHelper.instance.getAllBooks();
    final match = allBooks.where((b) => b.id == _book.id).toList();
    final quotes = await DatabaseHelper.instance.getQuotesForBook(_book.id!);
    final notes = await DatabaseHelper.instance.getNotesForBook(_book.id!);
    if (mounted) {
      setState(() {
        if (match.isNotEmpty) {
          _book = match.first;
          _summaryCtrl.text = _book.summary;
        }
        _quotes = quotes;
        _notes = notes;
      });
    }
  }

  Future<void> _updatePage(int newPage) async {
    final total = _book.totalPages > 0 ? _book.totalPages : 1;
    final clamped = newPage.clamp(0, total);
    String newStatus = _book.status;
    String finishDate = _book.finishDate;

    if (clamped >= total) {
      newStatus = 'completed';
      if (finishDate.isEmpty) finishDate = AppConstants.todayIso();
    } else if (clamped > 0 && newStatus == 'want') {
      newStatus = 'reading';
    }

    final updated = _book.copyWith(
      currentPage: clamped,
      status: newStatus,
      finishDate: finishDate,
    );
    await DatabaseHelper.instance.updateBook(updated);
    _changed = true;
    setState(() => _book = updated);
  }

  Future<void> _saveSummary() async {
    final updated = _book.copyWith(summary: _summaryCtrl.text.trim());
    await DatabaseHelper.instance.updateBook(updated);
    _changed = true;
    setState(() => _book = updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('စာအုပ်အနှစ်ချုပ် သိမ်းဆည်းပြီးပါပြီ')),
      );
    }
  }

  Future<void> _addChapterNoteDialog() async {
    final titleCtrl = TextEditingController();
    final pageCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('အခန်းမှတ်စု အသစ်ထည့်ရန်'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'အခန်း / ခေါင်းစဉ်',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pageCtrl,
                decoration: const InputDecoration(
                  labelText: 'စာမျက်နှာ (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'အကြောင်းအရာ မှတ်စု',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('မလုပ်တော့ပါ'),
          ),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty || bodyCtrl.text.trim().isEmpty) {
                return;
              }
              await DatabaseHelper.instance.insertChapterNote(
                ChapterNote(
                  bookId: _book.id!,
                  title: titleCtrl.text.trim(),
                  page: pageCtrl.text.trim(),
                  body: bodyCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('သိမ်းမည်'),
          ),
        ],
      ),
    );

    if (added == true) {
      _changed = true;
      await _loadDetails();
    }
  }

  Future<void> _deleteBook() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('စာအုပ်ကို ဖျက်မှာ သေချာပါသလား?'),
        content: Text('“${_book.title}” နှင့် မှတ်စုအားလုံးကို ဖျက်ပါမည်။'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('မဖျက်တော့ပါ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ဖျက်မည်'),
          ),
        ],
      ),
    );
    if (ok == true && _book.id != null) {
      await DatabaseHelper.instance.deleteBook(_book.id!);
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final headerColor = Color(_book.colorValue);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          backgroundColor: headerColor,
          foregroundColor: Colors.white,
          title: Text(_book.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: 'ပြင်ဆင်မည်',
              onPressed: () async {
                final updated = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => BookFormSheet(existingBook: _book),
                );
                if (updated == true) {
                  _changed = true;
                  await _loadDetails();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'ဖျက်မည်',
              onPressed: _deleteBook,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'စာသား (${_quotes.length})'),
              Tab(text: 'မှတ်စု (${_notes.length})'),
              const Tab(text: 'တိုးတက်မှု/ဝယ်ယူမှု'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildQuotesTab(),
            _buildNotesTab(),
            _buildProgressTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF6D28D9),
          foregroundColor: Colors.white,
          onPressed: () async {
            final saved = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              builder: (_) => QuickQuoteSheet(
                books: [_book],
                initialBookId: _book.id,
              ),
            );
            if (saved == true) {
              _changed = true;
              await _loadDetails();
            }
          },
          icon: const Icon(Icons.format_quote_rounded),
          label: const Text('စာသားမှတ်မည်'),
        ),
      ),
    );
  }

  Widget _buildQuotesTab() {
    if (_quotes.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
                        'ဒီစာအုပ်ထဲမှ စာသား မမှတ်ရသေးပါ။\nအောက်ဘက်ရှိ "စာသားမှတ်မည်" ခလုတ်ကိုနှိပ်ပြီး မှတ်ထားနိုင်ပါသည်။',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: _quotes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final q = _quotes[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E2D9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '“${q.text}”',
                style: const TextStyle(fontSize: 15, height: 1.5),
              ),
              if (q.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'မှတ်ချက်: ${q.note}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  if (q.page.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF8F5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE8E2D9)),
                      ),
                      child: Text(q.page, style: const TextStyle(fontSize: 12)),
                    ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: q.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('စာသားကို Copy ကူးပြီးပါပြီ')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    onPressed: () async {
                      if (q.id != null) {
                        await DatabaseHelper.instance.deleteQuote(q.id!);
                        _changed = true;
                        await _loadDetails();
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotesTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E2D9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'စာအုပ်အနှစ်ချုပ်',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                  TextButton(
                    onPressed: _saveSummary,
                    child: const Text('သိမ်းမည်'),
                  ),
                ],
              ),
              TextField(
                controller: _summaryCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'စာအုပ်အကြောင်း အနှစ်ချုပ်ရေးမှတ်ရန်...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'အခန်း / ခေါင်းစဉ်အလိုက် မှတ်စုများ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _addChapterNoteDialog,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('မှတ်စုထည့်'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_notes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'အခန်းမှတ်စု မရှိသေးပါ။',
              style: TextStyle(color: Colors.black54),
              textAlign: TextAlign.center,
            ),
          )
        else
          ..._notes.map((n) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE8E2D9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (n.page.isNotEmpty)
                          Text(n.page,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: Colors.red),
                          onPressed: () async {
                            if (n.id != null) {
                              await DatabaseHelper.instance
                                  .deleteChapterNote(n.id!);
                              _changed = true;
                              await _loadDetails();
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(n.body, style: const TextStyle(height: 1.5)),
                  ],
                ),
              )),
      ],
    );
  }

  Widget _buildProgressTab() {
    final maxPages = (_book.totalPages > 0 ? _book.totalPages : 1).toDouble();
    final curPage = _book.currentPage.toDouble().clamp(0.0, maxPages);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E2D9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('စာဖတ်တိုးတက်မှု',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    '${_book.currentPage} / ${_book.totalPages} (${_book.progressPercent}%)',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                  ),
                ],
              ),
              Slider(
                value: curPage,
                min: 0,
                max: maxPages,
                activeColor: const Color(0xFFB45309),
                onChanged: (val) => _updatePage(val.round()),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => _updatePage(_book.currentPage + 5),
                    child: const Text('+5 မျက်နှာ'),
                  ),
                  OutlinedButton(
                    onPressed: () => _updatePage(_book.currentPage + 10),
                    child: const Text('+10 မျက်နှာ'),
                  ),
                  OutlinedButton(
                    onPressed: () => _updatePage(_book.currentPage + 25),
                    child: const Text('+25 မျက်နှာ'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                    ),
                    onPressed: () => _updatePage(_book.totalPages),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('ဖတ်ပြီးပြီဟု မှတ်မည်'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E2D9)),
          ),
          child: Column(
            children: [
              _infoRow('စာရေးဆရာ', _book.author),
              _infoRow('အမျိုးအစား', _book.category),
              _infoRow('ပိုင်ဆိုင်မှု', AppConstants.ownershipLabel(_book.ownership)),
              _infoRow('ဝယ်ယူသည့်ရက်',
                  _book.purchaseDate.isEmpty ? '—' : _book.purchaseDate),
              _infoRow('ဆိုင် / နေရာ', _book.shop.isEmpty ? '—' : _book.shop),
              _infoRow('စျေးနှုန်း', AppConstants.formatMmk(_book.price)),
              _infoRow('အခြေအနေ', AppConstants.statusLabel(_book.status)),
              _infoRow('ဖတ်ပြီးသည့်ရက်',
                  _book.finishDate.isEmpty ? '—' : _book.finishDate),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
