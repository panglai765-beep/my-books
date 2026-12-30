import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/book_models.dart';

class BookFormSheet extends StatefulWidget {
  final BookItem? existingBook;

  const BookFormSheet({super.key, this.existingBook});

  @override
  State<BookFormSheet> createState() => _BookFormSheetState();
}

class _BookFormSheetState extends State<BookFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _authorCtrl;
  late final TextEditingController _purchaseDateCtrl;
  late final TextEditingController _shopCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _currentPageCtrl;
  late final TextEditingController _totalPagesCtrl;
  late final TextEditingController _summaryCtrl;

  late String _category;
  late String _ownership;
  late String _status;
  late int _rating;
  late int _colorValue;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final b = widget.existingBook;
    _titleCtrl = TextEditingController(text: b?.title ?? '');
    _authorCtrl = TextEditingController(text: b?.author ?? '');
    _purchaseDateCtrl = TextEditingController(
      text: b?.purchaseDate ?? AppConstants.todayIso(),
    );
    _shopCtrl = TextEditingController(text: b?.shop ?? '');
    _priceCtrl = TextEditingController(
      text: (b != null && b.price > 0) ? b.price.toString() : '',
    );
    _currentPageCtrl = TextEditingController(
      text: (b?.currentPage ?? 0).toString(),
    );
    _totalPagesCtrl = TextEditingController(
      text: (b?.totalPages ?? 250).toString(),
    );
    _summaryCtrl = TextEditingController(text: b?.summary ?? '');

    _category = b?.category ?? AppConstants.categories.first;
    _ownership = b?.ownership ?? 'owned';
    _status = b?.status ?? 'reading';
    _rating = b?.rating ?? 0;
    _colorValue = b?.colorValue ?? AppConstants.coverColors.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _purchaseDateCtrl.dispose();
    _shopCtrl.dispose();
    _priceCtrl.dispose();
    _currentPageCtrl.dispose();
    _totalPagesCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      ctrl.text = '$y-$m-$d';
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final totalPages = int.tryParse(_totalPagesCtrl.text.trim()) ?? 250;
    int currentPage = int.tryParse(_currentPageCtrl.text.trim()) ?? 0;
    if (_status == 'completed') currentPage = totalPages;
    if (currentPage > totalPages) currentPage = totalPages;
    if (currentPage < 0) currentPage = 0;

    final item = BookItem(
      id: widget.existingBook?.id,
      title: _titleCtrl.text.trim(),
      author: _authorCtrl.text.trim(),
      category: _category,
      ownership: _ownership,
      purchaseDate: _purchaseDateCtrl.text.trim(),
      shop: _shopCtrl.text.trim(),
      price: int.tryParse(_priceCtrl.text.trim()) ?? 0,
      status: _status,
      currentPage: currentPage,
      totalPages: totalPages > 0 ? totalPages : 1,
      startDate: widget.existingBook?.startDate.isNotEmpty == true
          ? widget.existingBook!.startDate
          : AppConstants.todayIso(),
      finishDate: _status == 'completed'
          ? (widget.existingBook?.finishDate.isNotEmpty == true
              ? widget.existingBook!.finishDate
              : AppConstants.todayIso())
          : (widget.existingBook?.finishDate ?? ''),
      rating: _rating,
      colorValue: _colorValue,
      summary: _summaryCtrl.text.trim(),
      createdAt: widget.existingBook?.createdAt,
    );

    if (widget.existingBook == null) {
      await DatabaseHelper.instance.insertBook(item);
    } else {
      await DatabaseHelper.instance.updateBook(item);
    }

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
                  Expanded(
                    child: Text(
                      widget.existingBook == null
                          ? 'စာအုပ်အသစ်ထည့်ရန်'
                          : 'စာအုပ်အချက်အလက် ပြင်ဆင်ရန်',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'စာအုပ်အမည် *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'စာအုပ်အမည် ထည့်ပါ' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _authorCtrl,
                decoration: const InputDecoration(
                  labelText: 'စာရေးဆရာ *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'စာရေးဆရာ ထည့်ပါ' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'အမျိုးအစား',
                        border: OutlineInputBorder(),
                      ),
                      items: AppConstants.categories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _ownership,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'ပိုင်ဆိုင်မှု',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'owned', child: Text('ဝယ်ထားပြီး')),
                        DropdownMenuItem(value: 'wishlist', child: Text('ဝယ်ရန်စာရင်း')),
                        DropdownMenuItem(value: 'borrowed', child: Text('ငှားဖတ်/E-book')),
                      ],
                      onChanged: (v) => setState(() => _ownership = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _purchaseDateCtrl,
                      readOnly: true,
                      onTap: () => _pickDate(_purchaseDateCtrl),
                      decoration: const InputDecoration(
                        labelText: 'ဝယ်ယူသည့်ရက်',
                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'စျေးနှုန်း (ကျပ်)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _shopCtrl,
                decoration: const InputDecoration(
                  labelText: 'ဝယ်ယူသည့်ဆိုင် / နေရာ',
                  hintText: 'ဥပမာ - စာပေလောက၊ Online',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _status,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'အခြေအနေ',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'reading', child: Text('ဖတ်နေဆဲ')),
                        DropdownMenuItem(value: 'completed', child: Text('ဖတ်ပြီး')),
                        DropdownMenuItem(value: 'want', child: Text('ဖတ်ရန်စာရင်း')),
                        DropdownMenuItem(value: 'paused', child: Text('ခဏရပ်ထား')),
                      ],
                      onChanged: (v) => setState(() => _status = v!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _currentPageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'ဖတ်ပြီးမျက်နှာ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _totalPagesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'စုစုပေါင်း',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('အဆင့်သတ်မှတ်ချက် (Rating)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Row(
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () =>
                        setState(() => _rating = _rating == star ? 0 : star),
                    icon: Icon(
                      star <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: const Color(0xFFD97706),
                      size: 30,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              const Text('မျက်နှာဖုံးအရောင်',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                children: AppConstants.coverColors.map((c) {
                  final selected = c == _colorValue;
                  return GestureDetector(
                    onTap: () => setState(() => _colorValue = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: Colors.black, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _summaryCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'အနှစ်ချုပ် / ကိုယ်ပိုင်မှတ်ချက်',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB45309),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'သိမ်းနေပါသည်...' : 'သိမ်းဆည်းမည်'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
