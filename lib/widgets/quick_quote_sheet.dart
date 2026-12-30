import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/book_models.dart';

class QuickQuoteSheet extends StatefulWidget {
  final List<BookItem> books;
  final int? initialBookId;

  const QuickQuoteSheet({
    super.key,
    required this.books,
    this.initialBookId,
  });

  @override
  State<QuickQuoteSheet> createState() => _QuickQuoteSheetState();
}

class _QuickQuoteSheetState extends State<QuickQuoteSheet> {
  final _formKey = GlobalKey<FormState>();
  final _textCtrl = TextEditingController();
  final _pageCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int? _selectedBookId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialBookId != null) {
      _selectedBookId = widget.initialBookId;
    } else {
      final reading = widget.books.where((b) => b.status == 'reading').toList();
      if (reading.isNotEmpty) {
        _selectedBookId = reading.first.id;
      } else if (widget.books.isNotEmpty) {
        _selectedBookId = widget.books.first.id;
      }
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _pageCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _selectedBookId == null) return;
    setState(() => _saving = true);
    await DatabaseHelper.instance.insertQuote(
      BookQuote(
        bookId: _selectedBookId!,
        text: _textCtrl.text.trim(),
        page: _pageCtrl.text.trim(),
        note: _noteCtrl.text.trim(),
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.format_quote_rounded, color: Color(0xFF6D28D9)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'စာအုပ်ထဲမှ စာသားအမြန်မှတ်ရန်',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: _selectedBookId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'ဘယ်စာအုပ်ထဲက စာသားလဲ?',
                  border: OutlineInputBorder(),
                ),
                items: widget.books.map((b) {
                  return DropdownMenuItem<int>(
                    value: b.id,
                    child: Text(
                      '${b.title} — ${b.author}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedBookId = val),
                validator: (val) => val == null ? 'စာအုပ်ရွေးပေးပါ' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _textCtrl,
                maxLines: 4,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'မှတ်ထားချင်သော စာသား *',
                  hintText: 'စာအုပ်ဖတ်ရင်း ကြိုက်မိတဲ့ စာသားကို ရေးထည့်ပါ...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'စာသားထည့်ပေးပါ' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _pageCtrl,
                      decoration: const InputDecoration(
                        labelText: 'စာမျက်နှာ',
                        hintText: 'p.45',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'မှတ်ချက်တို (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6D28D9),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.bookmark_add_rounded),
                  label: Text(_saving ? 'သိမ်းနေပါသည်...' : 'စာသားသိမ်းဆည်းမည်'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
