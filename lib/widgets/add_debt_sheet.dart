import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';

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
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddDebtSheet(store: store, preselectedCustomer: preselectedCustomer),
  );
}

class _AddDebtSheet extends StatefulWidget {
  final LedgerStore store;
  final Customer? preselectedCustomer;

  const _AddDebtSheet({required this.store, this.preselectedCustomer});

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
    _nameCtrl.addListener(_syncMatch);
  }

  void _syncMatch() {
    if (widget.preselectedCustomer != null) return;
    final found = widget.store.findCustomerByExactName(_nameCtrl.text);
    if (found?.id != _matchedExisting?.id) {
      setState(() => _matchedExisting = found);
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_syncMatch);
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
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final customer = await widget.store.addDebt(
        existingCustomerId: widget.preselectedCustomer?.id ?? _matchedExisting?.id,
        name: _nameCtrl.text,
        amount: _parseAmount(_amountCtrl.text)!,
        phone: _phoneCtrl.text,
        address: _addressCtrl.text,
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      if (mounted) Navigator.of(context).pop(customer);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currency = widget.store.currency;
    final locked = widget.preselectedCustomer != null;
    final suggestions = (!locked && _matchedExisting == null && _nameCtrl.text.trim().isNotEmpty)
        ? widget.store.suggestCustomers(_nameCtrl.text)
        : const <Customer>[];
    final existingBal = _matchedExisting != null
        ? (widget.store.summaryForCustomer(_matchedExisting!.id)?.balance ?? 0)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    locked ? 'Новый долг' : 'Добавить долг',
                    style: TextStyle(color: p.ink, fontSize: 16.5, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameCtrl,
                enabled: !locked,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Имя *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите имя' : null,
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: suggestions.map((c) {
                    return ActionChip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: p.brandSoft,
                      side: BorderSide.none,
                      label: Text(c.name, style: TextStyle(color: p.brand, fontSize: 12, fontWeight: FontWeight.w600)),
                      onPressed: () => setState(() {
                        _nameCtrl.text = c.name;
                        _phoneCtrl.text = c.phone ?? _phoneCtrl.text;
                        _addressCtrl.text = c.address ?? _addressCtrl.text;
                        _matchedExisting = c;
                      }),
                    );
                  }).toList(),
                ),
              ],
              if (_matchedExisting != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    existingBal > 0.009
                        ? 'В архив клиента · сейчас долг ${MoneyFmt.format(existingBal, currency)}'
                        : 'В архив существующего клиента',
                    style: TextStyle(
                      color: p.brand,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: HisoblyTheme.tabular,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountCtrl,
                autofocus: locked,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9., ]'))],
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.debt,
                  fontFeatures: HisoblyTheme.tabular,
                ),
                decoration: InputDecoration(
                  labelText: 'Сумма (${currency.symbol}) *',
                  suffixText: currency.symbol,
                ),
                validator: (v) => _parseAmount(v ?? '') == null ? 'Сумма > 0' : null,
              ),
              if (!locked) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Телефон'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _addressCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Адрес'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.hairline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 15, color: p.inkSecondary),
                          const SizedBox(width: 6),
                          Text(
                            MoneyFmt.dateRu(_selectedDate),
                            style: TextStyle(color: p.ink, fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _noteCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Заметка'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brand,
                    foregroundColor: p.brandOn,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Сохранение...' : 'Сохранить'),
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
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddPaymentSheet(store: store, summary: summary),
  );
  return res == true;
}

class _AddPaymentSheet extends StatefulWidget {
  final LedgerStore store;
  final CustomerSummary summary;

  const _AddPaymentSheet({required this.store, required this.summary});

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
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await widget.store.addPayment(
        customerId: widget.summary.customer.id,
        amount: _parseAmount(_amountCtrl.text)!,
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

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Погашение · ${widget.summary.customer.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 20),
                  ),
                ],
              ),
              if (balance > 0.009) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: p.paidSoft,
                      side: BorderSide.none,
                      label: Text(
                        'Всё: ${MoneyFmt.format(balance, currency)}',
                        style: TextStyle(color: p.paid, fontSize: 12, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular),
                      ),
                      onPressed: () {
                        _amountCtrl.text = (balance - balance.roundToDouble()).abs() > 0.009
                            ? balance.toStringAsFixed(2)
                            : balance.round().toString();
                      },
                    ),
                    if (balance >= 100)
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: p.surfaceMuted,
                        side: BorderSide.none,
                        label: Text(
                          '1/2: ${MoneyFmt.format(balance / 2, currency)}',
                          style: TextStyle(color: p.ink, fontSize: 12, fontWeight: FontWeight.w600, fontFeatures: HisoblyTheme.tabular),
                        ),
                        onPressed: () {
                          final h = balance / 2;
                          _amountCtrl.text = (h - h.roundToDouble()).abs() > 0.009
                              ? h.toStringAsFixed(2)
                              : h.round().toString();
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9., ]'))],
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.paid,
                  fontFeatures: HisoblyTheme.tabular,
                ),
                decoration: InputDecoration(
                  labelText: 'Сумма (${currency.symbol}) *',
                  suffixText: currency.symbol,
                ),
                validator: (v) => _parseAmount(v ?? '') == null ? 'Сумма > 0' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.hairline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 15, color: p.inkSecondary),
                          const SizedBox(width: 6),
                          Text(MoneyFmt.dateRu(_selectedDate), style: TextStyle(color: p.ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _noteCtrl,
                      decoration: const InputDecoration(labelText: 'Заметка'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.paid,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  onPressed: _saving ? null : _submit,
                  child: Text(_saving ? 'Сохранение...' : 'Записать'),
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
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final p = ctx.palette;
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('Клиент', style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Имя *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите имя' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Телефон'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: 'Адрес'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brand,
                    foregroundColor: p.brandOn,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                  child: const Text('Сохранить', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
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
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final p = ctx.palette;
        final isDebt = tx.type == TransactionType.debt;
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            border: Border(top: BorderSide(color: p.hairline)),
          ),
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      isDebt ? 'Изменить долг' : 'Изменить оплату',
                      style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Удалить',
                      onPressed: () async {
                        await store.deleteTransaction(tx.id);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      icon: Icon(Icons.delete_outline_rounded, color: p.debt, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDebt ? p.debt : p.paid,
                    fontFeatures: HisoblyTheme.tabular,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Сумма (${store.currency.symbol})',
                    suffixText: store.currency.symbol,
                  ),
                  validator: (v) => _parseAmount(v ?? '') == null ? 'Сумма > 0' : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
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
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                        decoration: BoxDecoration(
                          color: p.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.hairline),
                        ),
                        child: Text(
                          MoneyFmt.dateRu(selectedDate),
                          style: TextStyle(color: p.ink, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(labelText: 'Заметка'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brand,
                      foregroundColor: p.brandOn,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                    child: const Text('Сохранить', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  amountCtrl.dispose();
  noteCtrl.dispose();
}
