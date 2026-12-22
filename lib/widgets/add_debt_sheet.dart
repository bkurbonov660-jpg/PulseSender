import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import 'hisobly_widgets.dart';

double? _parseAmount(String raw) {
  final normalized = raw.replaceAll(' ', '').replaceAll('\u00A0', '').replaceAll(',', '.');
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}

Future<Customer?> showAddDebtSheet(
  BuildContext context,
  LedgerStore store, {
  Customer? preselectedCustomer,
}) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddDebtSheet(
      store: store,
      preselectedCustomer: preselectedCustomer,
    ),
  );
}

class _AddDebtSheet extends StatefulWidget {
  final LedgerStore store;
  final Customer? preselectedCustomer;

  const _AddDebtSheet({
    required this.store,
    this.preselectedCustomer,
  });

  @override
  State<_AddDebtSheet> createState() => _AddDebtSheetState();
}

class _AddDebtSheetState extends State<_AddDebtSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _noteCtrl;

  Customer? _matchedExisting;
  bool _saving = false;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    final c = widget.preselectedCustomer;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _amountCtrl = TextEditingController();
    _phoneCtrl = TextEditingController(text: c?.phone ?? '');
    _addressCtrl = TextEditingController(text: c?.address ?? '');
    _noteCtrl = TextEditingController();
    _matchedExisting = c;

    _nameCtrl.addListener(_syncExistingMatch);
  }

  void _syncExistingMatch() {
    if (widget.preselectedCustomer != null) return;
    final found = widget.store.findCustomerByExactName(_nameCtrl.text);
    if (found?.id != _matchedExisting?.id) {
      setState(() {
        _matchedExisting = found;
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_syncExistingMatch);
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute);
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = _parseAmount(_amountCtrl.text)!;
    setState(() => _saving = true);
    try {
      final customer = await widget.store.addDebt(
        existingCustomerId: widget.preselectedCustomer?.id ?? _matchedExisting?.id,
        name: _nameCtrl.text,
        amount: amount,
        phone: _phoneCtrl.text,
        address: _addressCtrl.text,
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      if (mounted) {
        Navigator.of(context).pop(customer);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final currency = widget.store.currency;
    final isLockedCustomer = widget.preselectedCustomer != null;
    final suggestions = (!isLockedCustomer && _matchedExisting == null && _nameCtrl.text.trim().isNotEmpty)
        ? widget.store.suggestCustomers(_nameCtrl.text)
        : const <Customer>[];

    final existingBalance = _matchedExisting != null
        ? (widget.store.summaryForCustomer(_matchedExisting!.id)?.balance ?? 0)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.debtSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.south_west_rounded, color: p.debt, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isLockedCustomer ? 'Новый долг' : 'Записать долг',
                          style: TextStyle(
                            color: p.ink,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Имя и сумма обязательны, остальное — по желанию',
                          style: TextStyle(color: p.inkSecondary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: p.inkSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Имя (ОБЯЗАТЕЛЬНО)
              Text(
                'Имя клиента *',
                style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameCtrl,
                enabled: !isLockedCustomer,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: 'Например: Фаррух Каримов',
                  prefixIcon: Icon(Icons.person_outline_rounded, color: p.inkSecondary, size: 20),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Введите имя клиента';
                  }
                  return null;
                },
              ),

              // Подсказка существующих клиентов — чтобы всё хранилось в одном архиве
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: suggestions.map((c) {
                    final bal = widget.store.summaryForCustomer(c.id)?.balance ?? 0;
                    return ActionChip(
                      avatar: Icon(Icons.history_rounded, size: 15, color: p.brand),
                      backgroundColor: p.brandSoft,
                      side: BorderSide(color: p.brand.withValues(alpha: 0.2)),
                      label: Text(
                        bal > 0.009
                            ? '${c.name} · ${MoneyFmt.format(bal, currency)}'
                            : c.name,
                        style: TextStyle(color: p.brand, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        setState(() {
                          _nameCtrl.text = c.name;
                          _phoneCtrl.text = c.phone ?? _phoneCtrl.text;
                          _addressCtrl.text = c.address ?? _addressCtrl.text;
                          _matchedExisting = c;
                        });
                      },
                    );
                  }).toList(),
                ),
              ],

              // Информативная плашка если клиент уже есть в архиве
              if (_matchedExisting != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: p.brandSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.brand.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.folder_shared_outlined, size: 17, color: p.brand),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          existingBalance > 0.009
                              ? 'Добавится в единый архив клиента. Сейчас долг: ${MoneyFmt.format(existingBalance, currency)}'
                              : 'Клиент уже есть в архиве — запись сохранится в его истории',
                          style: TextStyle(
                            color: p.brand,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: HisoblyTheme.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Сумма (ОБЯЗАТЕЛЬНО)
              Text(
                'Сумма долга (${currency.symbol}) *',
                style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _amountCtrl,
                autofocus: isLockedCustomer,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9., ]')),
                ],
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: p.debt,
                  fontFeatures: HisoblyTheme.tabular,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  prefixIcon: Icon(Icons.payments_outlined, color: p.debt, size: 22),
                  suffixText: currency.symbol,
                  suffixStyle: TextStyle(
                    color: p.inkSecondary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                validator: (val) {
                  if (_parseAmount(val ?? '') == null) {
                    return 'Введите корректную сумму больше 0';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 14),

              // Телефон & Адрес (НЕОБЯЗАТЕЛЬНО)
              if (!isLockedCustomer) ...[
                Row(
                  children: [
                    Text(
                      'Номер телефона',
                      style: TextStyle(color: p.inkSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'необязательно',
                      style: TextStyle(color: p.inkTertiary, fontSize: 11.5),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: '+992 __ ___ __ __',
                    prefixIcon: Icon(Icons.phone_outlined, color: p.inkSecondary, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Адрес',
                      style: TextStyle(color: p.inkSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'необязательно',
                      style: TextStyle(color: p.inkTertiary, fontSize: 11.5),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _addressCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'Улица, дом, ориентир',
                    prefixIcon: Icon(Icons.location_on_outlined, color: p.inkSecondary, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Дата и короткая заметка (необязательно)
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: p.surfaceMuted,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.hairline),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 17, color: p.inkSecondary),
                            const SizedBox(width: 8),
                            Text(
                              MoneyFmt.dateRu(_selectedDate),
                              style: TextStyle(
                                color: p.ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _noteCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: 'Комментарий (необязат.)',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brand,
                    foregroundColor: p.brandOn,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Сохранение...' : 'Сохранить долг'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> showAddPaymentSheet(
  BuildContext context,
  LedgerStore store,
  CustomerSummary summary,
) async {
  final res = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddPaymentSheet(store: store, summary: summary),
  );
  return res == true;
}

class _AddPaymentSheet extends StatefulWidget {
  final LedgerStore store;
  final CustomerSummary summary;

  const _AddPaymentSheet({
    required this.store,
    required this.summary,
  });

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute);
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = _parseAmount(_amountCtrl.text)!;
    setState(() => _saving = true);
    try {
      await widget.store.addPayment(
        customerId: widget.summary.customer.id,
        amount: amount,
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currency = widget.store.currency;
    final balance = widget.summary.balance;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.hairline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.paidSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.north_east_rounded, color: p.paid, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Погашение долга',
                          style: TextStyle(color: p.ink, fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${widget.summary.customer.name} · остаток ${MoneyFmt.format(balance, currency)}',
                          style: TextStyle(
                            color: p.inkSecondary,
                            fontSize: 12.5,
                            fontFeatures: HisoblyTheme.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(Icons.close_rounded, color: p.inkSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (balance > 0.009) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      backgroundColor: p.paidSoft,
                      side: BorderSide(color: p.paid.withValues(alpha: 0.28)),
                      label: Text(
                        'Погасить всё (${MoneyFmt.format(balance, currency)})',
                        style: TextStyle(
                          color: p.paid,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                      onPressed: () {
                        final raw = (balance - balance.roundToDouble()).abs() > 0.009
                            ? balance.toStringAsFixed(2)
                            : balance.round().toString();
                        _amountCtrl.text = raw;
                      },
                    ),
                    if (balance >= 100)
                      ActionChip(
                        backgroundColor: p.surfaceMuted,
                        side: BorderSide(color: p.hairline),
                        label: Text(
                          'Половина (${MoneyFmt.format(balance / 2, currency)})',
                          style: TextStyle(
                            color: p.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: HisoblyTheme.tabular,
                          ),
                        ),
                        onPressed: () {
                          final half = balance / 2;
                          final raw = (half - half.roundToDouble()).abs() > 0.009
                              ? half.toStringAsFixed(2)
                              : half.round().toString();
                          _amountCtrl.text = raw;
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              Text(
                'Сумма возврата (${currency.symbol}) *',
                style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9., ]'))],
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: p.paid,
                  fontFeatures: HisoblyTheme.tabular,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  prefixIcon: Icon(Icons.check_circle_outline_rounded, color: p.paid, size: 22),
                  suffixText: currency.symbol,
                  suffixStyle: TextStyle(color: p.inkSecondary, fontWeight: FontWeight.w700),
                ),
                validator: (val) =>
                    _parseAmount(val ?? '') == null ? 'Введите сумму больше 0' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: p.surfaceMuted,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.hairline),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 17, color: p.inkSecondary),
                            const SizedBox(width: 8),
                            Text(
                              MoneyFmt.dateRu(_selectedDate),
                              style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _noteCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Комментарий (необязат.)',
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.paid,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Сохранение...' : 'Записать погашение'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showEditCustomerSheet(
  BuildContext context,
  LedgerStore store,
  Customer customer,
) async {
  final nameCtrl = TextEditingController(text: customer.name);
  final phoneCtrl = TextEditingController(text: customer.phone ?? '');
  final addressCtrl = TextEditingController(text: customer.address ?? '');
  final formKey = GlobalKey<FormState>();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = ctx.palette;
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(color: p.hairline, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CustomerMonogram(name: customer.name, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Данные клиента',
                        style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: Icon(Icons.close_rounded, color: p.inkSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Имя клиента *',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите имя' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Телефон (необязательно)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Адрес (необязательно)',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brand,
                      foregroundColor: p.brandOn,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      await store.updateCustomer(
                        customerId: customer.id,
                        name: nameCtrl.text,
                        phone: phoneCtrl.text,
                        address: addressCtrl.text,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('Сохранить изменения', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  nameCtrl.dispose();
  phoneCtrl.dispose();
  addressCtrl.dispose();
}

Future<void> showEditTransactionSheet(
  BuildContext context,
  LedgerStore store,
  LedgerTransaction tx,
) async {
  final amountCtrl = TextEditingController(
    text: (tx.amount - tx.amount.roundToDouble()).abs() > 0.009
        ? tx.amount.toStringAsFixed(2)
        : tx.amount.round().toString(),
  );
  final noteCtrl = TextEditingController(text: tx.note ?? '');
  final formKey = GlobalKey<FormState>();
  DateTime selectedDate = tx.createdAt;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final p = ctx.palette;
        final isDebt = tx.type == TransactionType.debt;
        final accent = isDebt ? p.debt : p.paid;
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.hairline)),
          ),
          padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(color: p.hairline, borderRadius: BorderRadius.circular(99)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isDebt ? 'Изменить запись долга' : 'Изменить погашение',
                          style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Удалить запись',
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: ctx,
                            builder: (d) => AlertDialog(
                              title: const Text('Удалить запись?'),
                              content: const Text('Остаток клиента пересчитается автоматически.'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(d).pop(false),
                                  child: const Text('Отмена'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: p.debt),
                                  onPressed: () => Navigator.of(d).pop(true),
                                  child: const Text('Удалить'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await store.deleteTransaction(tx.id);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          }
                        },
                        icon: Icon(Icons.delete_outline_rounded, color: p.debt),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontFeatures: HisoblyTheme.tabular,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Сумма (${store.currency.symbol})',
                      suffixText: store.currency.symbol,
                    ),
                    validator: (v) => _parseAmount(v ?? '') == null ? 'Сумма должна быть > 0' : null,
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 1)),
                      );
                      if (picked != null) {
                        setSheetState(() {
                          selectedDate = DateTime(
                            picked.year,
                            picked.month,
                            picked.day,
                            selectedDate.hour,
                            selectedDate.minute,
                          );
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.hairline),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 17, color: p.inkSecondary),
                          const SizedBox(width: 8),
                          Text(
                            MoneyFmt.fullDateTimeRu(selectedDate),
                            style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Комментарий (необязательно)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brand,
                        foregroundColor: p.brandOn,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        await store.updateTransaction(
                          txId: tx.id,
                          amount: _parseAmount(amountCtrl.text)!,
                          note: noteCtrl.text,
                          createdAt: selectedDate,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('Обновить запись', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  amountCtrl.dispose();
  noteCtrl.dispose();
}
