import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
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

/// Shows centered Dialog on PC (>= 700px) and bottom sheet on phones.
Future<T?> _showAdaptiveForm<T>(BuildContext context, Widget child) {
  final isWide = MediaQuery.of(context).size.width >= 700;
  if (isWide) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: ctx.palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: ctx.palette.hairline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: child,
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: ctx.palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(top: BorderSide(color: ctx.palette.hairline)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
      child: child,
    ),
  );
}

Future<Customer?> showAddDebtSheet(
  BuildContext context,
  LedgerStore store, {
  Customer? preselectedCustomer,
  String? initialAddress,
}) {
  return _showAdaptiveForm<Customer>(
    context,
    _AddDebtForm(
      store: store,
      preselectedCustomer: preselectedCustomer,
      initialAddress: initialAddress,
    ),
  );
}

class _AddDebtForm extends StatefulWidget {
  final LedgerStore store;
  final Customer? preselectedCustomer;
  final String? initialAddress;

  const _AddDebtForm({
    required this.store,
    this.preselectedCustomer,
    this.initialAddress,
  });

  @override
  State<_AddDebtForm> createState() => _AddDebtFormState();
}

class _AddDebtFormState extends State<_AddDebtForm> {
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
    _addressCtrl = TextEditingController(text: c?.address ?? widget.initialAddress ?? '');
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Invalid argument(s): ', ''))),
        );
      }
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

    return SingleChildScrollView(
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
                const SizedBox(width: 8),
                const HelpHintButton(
                  size: 19,
                  title: 'Как записать долг',
                  tips: [
                    'Имя и сумма — обязательные поля.',
                    'Телефон, адрес и заметку можно оставить пустыми.',
                    'Если клиент уже был в базе (даже в архиве), новая запись добавится в его единую историю.',
                  ],
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                    label: Text(
                      c.name,
                      style: TextStyle(color: p.brand, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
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
                      ? 'В общий архив · сейчас долг ${MoneyFmt.format(existingBal, currency)}'
                      : 'В общий архив · клиент из закрытого архива',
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
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Район / адрес',
                        hintText: 'Напр.: Бустон, д. 5',
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.store.existingDistrictNames.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: widget.store.existingDistrictNames.take(5).map((dName) {
                    return ActionChip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: p.surfaceMuted,
                      side: BorderSide(color: p.hairline),
                      avatar: Icon(Icons.location_on_outlined, size: 13, color: p.brand),
                      label: Text(
                        dName,
                        style: TextStyle(color: p.ink, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        setState(() {
                          _addressCtrl.text = dName;
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
              if (_addressCtrl.text.contains(','))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Район: ${DistrictFmt.extractDisplay(_addressCtrl.text)}',
                    style: TextStyle(color: p.brand, fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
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
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Сохранение...' : 'Сохранить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Returns `true` if repayment closed the debt completely, `false` if partial, `null` if cancelled.
Future<bool?> showAddPaymentSheet(
  BuildContext context,
  LedgerStore store,
  CustomerSummary summary,
) {
  if (!summary.isActiveDebtor) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Долг уже полностью погашен и находится в архиве')),
    );
    return Future.value(null);
  }
  return _showAdaptiveForm<bool>(
    context,
    _AddPaymentForm(store: store, summary: summary),
  );
}

class _AddPaymentForm extends StatefulWidget {
  final LedgerStore store;
  final CustomerSummary summary;

  const _AddPaymentForm({required this.store, required this.summary});

  @override
  State<_AddPaymentForm> createState() => _AddPaymentFormState();
}

class _AddPaymentFormState extends State<_AddPaymentForm> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;
  String? _errorText;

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
    setState(() => _errorText = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = _parseAmount(_amountCtrl.text)!;
    setState(() => _saving = true);
    try {
      final closed = await widget.store.addPayment(
        customerId: widget.summary.customer.id,
        amount: amount,
        note: _noteCtrl.text,
        date: _selectedDate,
      );
      if (mounted) Navigator.of(context).pop(closed);
    } on ArgumentError catch (e) {
      setState(() => _errorText = e.message?.toString() ?? 'Сумма превышает остаток');
    } on StateError catch (e) {
      setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currency = widget.store.currency;
    final latest = widget.store.summaryForCustomer(widget.summary.customer.id) ?? widget.summary;
    final balance = latest.balance;

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Погашение · ${latest.customer.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const HelpHintButton(
                        size: 19,
                        title: 'Ограничение суммы',
                        tips: [
                          'Нельзя погасить больше текущего остатка долга.',
                          'Например, если долг 500 — максимум можно записать 500.',
                          'После полного погашения карточка автоматически переходит в «Архив → Закрытые».',
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(null),
                  icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Остаток к погашению: ${MoneyFmt.format(balance, currency)}',
              style: TextStyle(
                color: p.inkSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontFeatures: HisoblyTheme.tabular,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: p.paidSoft,
                  side: BorderSide.none,
                  label: Text(
                    'Всё: ${MoneyFmt.format(balance, currency)}',
                    style: TextStyle(
                      color: p.paid,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: HisoblyTheme.tabular,
                    ),
                  ),
                  onPressed: () {
                    _amountCtrl.text = MoneyFmt.inputNumber(balance);
                    setState(() => _errorText = null);
                  },
                ),
                if (balance >= 2)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: p.surfaceMuted,
                    side: BorderSide.none,
                    label: Text(
                      '1/2: ${MoneyFmt.format(balance / 2, currency)}',
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: HisoblyTheme.tabular,
                      ),
                    ),
                    onPressed: () {
                      _amountCtrl.text = MoneyFmt.inputNumber(balance / 2);
                      setState(() => _errorText = null);
                    },
                  ),
              ],
            ),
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
                labelText: 'Сумма (макс. ${MoneyFmt.shortNumber(balance)}) *',
                suffixText: currency.symbol,
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              validator: (v) {
                final val = _parseAmount(v ?? '');
                if (val == null) return 'Введите сумму больше 0';
                if (val > balance + 0.009) {
                  return 'Максимум: ${MoneyFmt.format(balance, currency)}';
                }
                return null;
              },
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
                ),
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Сохранение...' : 'Записать погашение'),
              ),
            ),
          ],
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

  await _showAdaptiveForm<void>(
    context,
    Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Клиент', style: TextStyle(color: context.palette.ink, fontSize: 16, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: context.palette.inkSecondary, size: 20),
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
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                await store.updateCustomer(
                  customerId: customer.id,
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  address: addressCtrl.text,
                );
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Сохранить'),
            ),
          ),
        ],
      ),
    ),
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
  await _showAdaptiveForm<void>(
    context,
    _EditTransactionForm(store: store, tx: tx),
  );
}

class _EditTransactionForm extends StatefulWidget {
  final LedgerStore store;
  final LedgerTransaction tx;

  const _EditTransactionForm({required this.store, required this.tx});

  @override
  State<_EditTransactionForm> createState() => _EditTransactionFormState();
}

class _EditTransactionFormState extends State<_EditTransactionForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late DateTime _selectedDate;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(text: MoneyFmt.inputNumber(widget.tx.amount));
    _noteCtrl = TextEditingController(text: widget.tx.note ?? '');
    _selectedDate = widget.tx.createdAt;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDebt = widget.tx.type == TransactionType.debt;

    return Form(
      key: _formKey,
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
                  try {
                    await widget.store.deleteTransaction(widget.tx.id);
                    if (context.mounted) Navigator.of(context).pop();
                  } on StateError catch (e) {
                    setState(() => _errorText = e.message);
                  }
                },
                icon: Icon(Icons.delete_outline_rounded, color: p.debt, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9., ]'))],
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDebt ? p.debt : p.paid,
              fontFeatures: HisoblyTheme.tabular,
            ),
            decoration: InputDecoration(
              labelText: 'Сумма (${widget.store.currency.symbol})',
              suffixText: widget.store.currency.symbol,
              errorText: _errorText,
            ),
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            validator: (v) => _parseAmount(v ?? '') == null ? 'Сумма > 0' : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedDate = DateTime(
                        picked.year,
                        picked.month,
                        picked.day,
                        _selectedDate.hour,
                        _selectedDate.minute,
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
                    MoneyFmt.dateRu(_selectedDate),
                    style: TextStyle(color: p.ink, fontSize: 12.5, fontWeight: FontWeight.w600),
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
              onPressed: () async {
                setState(() => _errorText = null);
                if (!(_formKey.currentState?.validate() ?? false)) return;
                try {
                  await widget.store.updateTransaction(
                    txId: widget.tx.id,
                    amount: _parseAmount(_amountCtrl.text)!,
                    note: _noteCtrl.text,
                    createdAt: _selectedDate,
                  );
                  if (context.mounted) Navigator.of(context).pop();
                } on ArgumentError catch (e) {
                  setState(() => _errorText = e.message?.toString() ?? 'Недопустимая сумма');
                }
              },
              child: const Text('Сохранить'),
            ),
          ),
        ],
      ),
    );
  }
}
