import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/ledger_models.dart';

class LedgerStore extends ChangeNotifier {
  static const String _customersKey = 'hisobly_customers_v2';
  static const String _transactionsKey = 'hisobly_transactions_v2';
  static const String _shopNameKey = 'hisobly_shop_name_v2';
  static const String _currencyKey = 'hisobly_currency_v2';
  static const String _largeThresholdKey = 'hisobly_large_threshold_v2';
  static const String _darkModeKey = 'hisobly_dark_mode_v2';

  static const double _eps = 0.009;

  final Uuid _uuid = const Uuid();
  SharedPreferences? _prefs;

  List<Customer> _customers = [];
  List<LedgerTransaction> _transactions = [];

  String _shopName = 'Мой магазин';
  CurrencyOption _currency = CurrencyOption.tjs;
  double _largeDebtThreshold = 1000;
  bool _darkMode = false;
  bool _loaded = false;

  // View filters / search state
  String _searchQuery = '';
  CustomerFilter _customerFilter = CustomerFilter.active;
  CustomerSort _customerSort = CustomerSort.highestDebt;
  ArchiveFilter _archiveFilter = ArchiveFilter.closedClients;
  String _archiveSearch = '';
  ReportPeriod _reportPeriod = ReportPeriod.month;
  DistrictSort _districtSort = DistrictSort.highestDebt;

  bool get loaded => _loaded;
  String get shopName => _shopName;
  CurrencyOption get currency => _currency;
  double get largeDebtThreshold => _largeDebtThreshold;
  bool get darkMode => _darkMode;

  String get searchQuery => _searchQuery;
  CustomerFilter get customerFilter => _customerFilter;
  CustomerSort get customerSort => _customerSort;
  ArchiveFilter get archiveFilter => _archiveFilter;
  String get archiveSearch => _archiveSearch;
  ReportPeriod get reportPeriod => _reportPeriod;
  DistrictSort get districtSort => _districtSort;

  List<Customer> get customers => List.unmodifiable(_customers);
  List<LedgerTransaction> get transactions => List.unmodifiable(_transactions);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    _shopName = _prefs!.getString(_shopNameKey) ?? 'Мой магазин';
    _currency = CurrencyOption.fromCode(_prefs!.getString(_currencyKey));
    _largeDebtThreshold = _prefs!.getDouble(_largeThresholdKey) ?? 1000;
    _darkMode = _prefs!.getBool(_darkModeKey) ?? false;

    _loadFromPrefs();
    _loaded = true;
    notifyListeners();
  }

  /// For deterministic unit testing without SharedPreferences plugins.
  void loadInMemory({
    required List<Customer> customers,
    required List<LedgerTransaction> transactions,
    CurrencyOption currency = CurrencyOption.tjs,
    double largeDebtThreshold = 1000,
  }) {
    _customers = List.of(customers);
    _transactions = List.of(transactions);
    _currency = currency;
    _largeDebtThreshold = largeDebtThreshold;
    _loaded = true;
    notifyListeners();
  }

  void _loadFromPrefs() {
    final rawCustomers = _prefs!.getString(_customersKey);
    if (rawCustomers != null && rawCustomers.isNotEmpty) {
      final list = jsonDecode(rawCustomers) as List<dynamic>;
      _customers = list.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      _customers = [];
    }

    final rawTx = _prefs!.getString(_transactionsKey);
    if (rawTx != null && rawTx.isNotEmpty) {
      final list = jsonDecode(rawTx) as List<dynamic>;
      _transactions = list
          .map((e) => LedgerTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _transactions = [];
    }
  }

  Future<void> _persistAll() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString(_customersKey, jsonEncode(_customers.map((e) => e.toJson()).toList()));
    await p.setString(_transactionsKey, jsonEncode(_transactions.map((e) => e.toJson()).toList()));
    await p.setString(_shopNameKey, _shopName);
    await p.setString(_currencyKey, _currency.code);
    await p.setDouble(_largeThresholdKey, _largeDebtThreshold);
    await p.setBool(_darkModeKey, _darkMode);
  }

  // ---- Computed Summaries ----

  CustomerSummary? summaryForCustomer(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return null;
    final customer = _customers[idx];
    return _buildSummary(
      customer,
      _transactions.where((t) => t.customerId == customerId).toList(),
    );
  }

  List<CustomerSummary> get allSummaries {
    final grouped = <String, List<LedgerTransaction>>{};
    for (final tx in _transactions) {
      grouped.putIfAbsent(tx.customerId, () => []).add(tx);
    }
    return _customers.map((c) => _buildSummary(c, grouped[c.id] ?? const [])).toList();
  }

  CustomerSummary _buildSummary(Customer customer, List<LedgerTransaction> rawList) {
    final sortedAsc = List<LedgerTransaction>.from(rawList)
      ..sort((a, b) {
        final cmp = a.createdAt.compareTo(b.createdAt);
        if (cmp != 0) return cmp;
        return a.id.compareTo(b.id);
      });

    double running = 0;
    double totalDebt = 0;
    double totalPaid = 0;
    int debtCount = 0;
    int paymentCount = 0;
    DateTime? lastDebtAt;
    DateTime? lastPaymentAt;
    final snapshots = <LedgerEntrySnapshot>[];

    for (final tx in sortedAsc) {
      final before = running;
      if (tx.type == TransactionType.debt) {
        running += tx.amount;
        totalDebt += tx.amount;
        debtCount++;
        lastDebtAt = tx.createdAt;
      } else {
        running -= tx.amount;
        if (running.abs() <= _eps) running = 0;
        totalPaid += tx.amount;
        paymentCount++;
        lastPaymentAt = tx.createdAt;
      }
      snapshots.add(
        LedgerEntrySnapshot(
          transaction: tx,
          balanceBefore: before < 0 ? 0 : before,
          balanceAfter: running < 0 ? 0 : running,
        ),
      );
    }

    final safeBalance = running <= _eps ? 0.0 : running;
    final lastActivity = sortedAsc.isNotEmpty ? sortedAsc.last.createdAt : customer.createdAt;

    return CustomerSummary(
      customer: customer,
      totalDebt: totalDebt,
      totalPaid: totalPaid,
      balance: safeBalance,
      debtCount: debtCount,
      paymentCount: paymentCount,
      lastActivityAt: lastActivity,
      lastDebtAt: lastDebtAt,
      lastPaymentAt: lastPaymentAt,
      entriesNewestFirst: snapshots.reversed.toList(),
    );
  }

  double get totalOutstandingDebt {
    double sum = 0;
    for (final s in allSummaries) {
      if (s.balance > _eps) sum += s.balance;
    }
    return sum;
  }

  double get totalIssuedEver {
    double sum = 0;
    for (final t in _transactions) {
      if (t.type == TransactionType.debt) sum += t.amount;
    }
    return sum;
  }

  double get totalRepaidEver {
    double sum = 0;
    for (final t in _transactions) {
      if (t.type == TransactionType.payment) sum += t.amount;
    }
    return sum;
  }

  double get globalRepaidRatio =>
      totalIssuedEver > 0 ? (totalRepaidEver / totalIssuedEver).clamp(0.0, 1.0) : 0.0;

  int get activeDebtorsCount => allSummaries.where((s) => s.isActiveDebtor).length;
  int get closedCustomersCount => allSummaries.where((s) => s.isClosed).length;
  int get largeDebtorsCount =>
      allSummaries.where((s) => s.balance >= _largeDebtThreshold).length;

  double get averageActiveDebt {
    final active = allSummaries.where((s) => s.isActiveDebtor).toList();
    if (active.isEmpty) return 0;
    return active.fold<double>(0, (a, b) => a + b.balance) / active.length;
  }

  CustomerSummary? get topDebtor {
    final active = allSummaries.where((s) => s.isActiveDebtor).toList();
    if (active.isEmpty) return null;
    active.sort((a, b) => b.balance.compareTo(a.balance));
    return active.first;
  }

  List<CustomerSummary> get topDebtorsList {
    final active = allSummaries.where((s) => s.isActiveDebtor).toList();
    active.sort((a, b) => b.balance.compareTo(a.balance));
    return active.take(8).toList();
  }

  List<CustomerSummary> get filteredSummaries {
    final now = DateTime.now();
    final q = _searchQuery.trim().toLowerCase();

    final list = allSummaries.where((s) {
      if (q.isNotEmpty) {
        final nameMatch = s.customer.name.toLowerCase().contains(q);
        final phoneMatch = (s.customer.phone ?? '').toLowerCase().contains(q);
        final addrMatch = (s.customer.address ?? '').toLowerCase().contains(q);
        if (!nameMatch && !phoneMatch && !addrMatch) return false;
      }

      switch (_customerFilter) {
        case CustomerFilter.active:
          return s.isActiveDebtor;
        case CustomerFilter.all:
          return true;
        case CustomerFilter.large:
          return s.balance >= _largeDebtThreshold;
        case CustomerFilter.closed:
          return s.isClosed;
        case CustomerFilter.recent7d:
          return now.difference(s.lastActivityAt).inDays <= 7;
      }
    }).toList();

    list.sort((a, b) {
      switch (_customerSort) {
        case CustomerSort.highestDebt:
          final cmp = b.balance.compareTo(a.balance);
          if (cmp != 0) return cmp;
          return b.lastActivityAt.compareTo(a.lastActivityAt);
        case CustomerSort.lowestDebt:
          if (a.isActiveDebtor != b.isActiveDebtor) {
            return a.isActiveDebtor ? -1 : 1;
          }
          final cmp = a.balance.compareTo(b.balance);
          if (cmp != 0) return cmp;
          return b.lastActivityAt.compareTo(a.lastActivityAt);
        case CustomerSort.newestActivity:
          return b.lastActivityAt.compareTo(a.lastActivityAt);
        case CustomerSort.oldestActivity:
          return a.lastActivityAt.compareTo(b.lastActivityAt);
        case CustomerSort.nameAsc:
          return a.customer.name.toLowerCase().compareTo(b.customer.name.toLowerCase());
        case CustomerSort.mostOperations:
          final cmp = b.totalOperations.compareTo(a.totalOperations);
          if (cmp != 0) return cmp;
          return b.balance.compareTo(a.balance);
      }
    });

    return list;
  }

  List<LedgerTransaction> get filteredArchiveTransactions {
    final q = _archiveSearch.trim().toLowerCase();
    final customerById = {for (final c in _customers) c.id: c};

    final list = _transactions.where((tx) {
      if (_archiveFilter == ArchiveFilter.debt && tx.type != TransactionType.debt) {
        return false;
      }
      if (_archiveFilter == ArchiveFilter.payment && tx.type != TransactionType.payment) {
        return false;
      }
      if (q.isNotEmpty) {
        final c = customerById[tx.customerId];
        final nameMatch = (c?.name ?? '').toLowerCase().contains(q);
        final phoneMatch = (c?.phone ?? '').toLowerCase().contains(q);
        final addrMatch = (c?.address ?? '').toLowerCase().contains(q);
        final noteMatch = (tx.note ?? '').toLowerCase().contains(q);
        if (!nameMatch && !phoneMatch && !addrMatch && !noteMatch) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<CustomerSummary> get filteredClosedClients {
    final q = _archiveSearch.trim().toLowerCase();
    final list = allSummaries.where((s) {
      if (!s.isClosed) return false;
      if (q.isNotEmpty) {
        final nameMatch = s.customer.name.toLowerCase().contains(q);
        final phoneMatch = (s.customer.phone ?? '').toLowerCase().contains(q);
        final addrMatch = (s.customer.address ?? '').toLowerCase().contains(q);
        if (!nameMatch && !phoneMatch && !addrMatch) return false;
      }
      return true;
    }).toList();
    list.sort((a, b) => (b.lastPaymentAt ?? b.lastActivityAt)
        .compareTo(a.lastPaymentAt ?? a.lastActivityAt));
    return list;
  }

  // ---- Districts / Settlements Grouping ----

  List<DistrictSummary> get districtSummaries {
    final grouped = <String, List<CustomerSummary>>{};
    final displayByKey = <String, String>{};

    for (final s in allSummaries) {
      final key = s.customer.districtKey;
      grouped.putIfAbsent(key, () => []).add(s);
      // Preserve first clean human-readable casing (prefer non-all-lowercase if seen)
      final candidate = s.customer.districtName;
      if (!displayByKey.containsKey(key)) {
        displayByKey[key] = candidate;
      }
    }

    final list = grouped.entries.map((entry) {
      final clients = List<CustomerSummary>.from(entry.value)
        ..sort((a, b) {
          final cmp = b.balance.compareTo(a.balance);
          if (cmp != 0) return cmp;
          return b.lastActivityAt.compareTo(a.lastActivityAt);
        });

      double outstanding = 0;
      double issued = 0;
      double paid = 0;
      int activeCount = 0;
      int closedCount = 0;
      CustomerSummary? top;

      for (final c in clients) {
        issued += c.totalDebt;
        paid += c.totalPaid;
        if (c.isActiveDebtor) {
          outstanding += c.balance;
          activeCount++;
          top ??= c;
        } else if (c.isClosed) {
          closedCount++;
        }
      }

      return DistrictSummary(
        key: entry.key,
        name: displayByKey[entry.key] ?? DistrictFmt.unassignedLabel,
        isUnassigned: entry.key == DistrictFmt.unassignedKey,
        outstandingDebt: outstanding,
        totalIssued: issued,
        totalPaid: paid,
        activeDebtorsCount: activeCount,
        closedCustomersCount: closedCount,
        clients: clients,
        topDebtor: top,
      );
    }).toList();

    list.sort((a, b) {
      // Keep "Без района" neatly at the end when sorting by debt or debtors
      if (a.isUnassigned != b.isUnassigned && _districtSort != DistrictSort.nameAsc) {
        return a.isUnassigned ? 1 : -1;
      }
      switch (_districtSort) {
        case DistrictSort.highestDebt:
          final cmp = b.outstandingDebt.compareTo(a.outstandingDebt);
          if (cmp != 0) return cmp;
          return b.activeDebtorsCount.compareTo(a.activeDebtorsCount);
        case DistrictSort.mostDebtors:
          final cmp = b.activeDebtorsCount.compareTo(a.activeDebtorsCount);
          if (cmp != 0) return cmp;
          return b.outstandingDebt.compareTo(a.outstandingDebt);
        case DistrictSort.nameAsc:
          if (a.isUnassigned != b.isUnassigned) return a.isUnassigned ? 1 : -1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });

    return list;
  }

  DistrictSummary? districtByKey(String key) {
    for (final d in districtSummaries) {
      if (d.key == key) return d;
    }
    return null;
  }

  List<String> get existingDistrictNames => districtSummaries
      .where((d) => !d.isUnassigned)
      .map((d) => d.name)
      .toList();

  // ---- Period Reports (Week / Month / Year) ----

  PeriodReport buildPeriodReport(ReportPeriod period, {DateTime? reference}) {
    final now = reference ?? DateTime.now();
    final buckets = <PeriodBucket>[];
    double totalIssued = 0;
    double totalRepaid = 0;
    int totalDebtCount = 0;
    int totalPaymentCount = 0;

    if (period == ReportPeriod.week) {
      const weekdaysShort = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
      const weekdaysFull = [
        'Понедельник',
        'Вторник',
        'Среда',
        'Четверг',
        'Пятница',
        'Суббота',
        'Воскресенье',
      ];
      final today = DateTime(now.year, now.month, now.day);
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));

      for (var i = 0; i < 7; i++) {
        final start = monday.add(Duration(days: i));
        final end = start.add(const Duration(days: 1));
        final stats = _sumRange(start, end);
        totalIssued += stats.issued;
        totalRepaid += stats.repaid;
        totalDebtCount += stats.debtCount;
        totalPaymentCount += stats.paymentCount;
        buckets.add(
          PeriodBucket(
            shortLabel: weekdaysShort[i],
            fullLabel: '${weekdaysFull[i]}, ${start.day}.${start.month.toString().padLeft(2, '0')}',
            issued: stats.issued,
            repaid: stats.repaid,
            debtCount: stats.debtCount,
            paymentCount: stats.paymentCount,
          ),
        );
      }

      return PeriodReport(
        period: period,
        title:
            '${monday.day}.${monday.month.toString().padLeft(2, '0')} — ${sunday.day}.${sunday.month.toString().padLeft(2, '0')}.${sunday.year}',
        totalIssued: totalIssued,
        totalRepaid: totalRepaid,
        debtCount: totalDebtCount,
        paymentCount: totalPaymentCount,
        buckets: buckets,
      );
    }

    if (period == ReportPeriod.month) {
      const monthsNom = [
        'Январь',
        'Февраль',
        'Март',
        'Апрель',
        'Май',
        'Июнь',
        'Июль',
        'Август',
        'Сентябрь',
        'Октябрь',
        'Ноябрь',
        'Декабрь',
      ];
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      final ranges = <(int, int, String)>[
        (1, 7, '1–7'),
        (8, 14, '8–14'),
        (15, 21, '15–21'),
        (22, 28, '22–28'),
        if (daysInMonth > 28) (29, daysInMonth, '29–$daysInMonth'),
      ];

      for (final (d1, d2, label) in ranges) {
        final start = DateTime(now.year, now.month, d1);
        final end = DateTime(now.year, now.month, d2 + 1);
        final stats = _sumRange(start, end);
        totalIssued += stats.issued;
        totalRepaid += stats.repaid;
        totalDebtCount += stats.debtCount;
        totalPaymentCount += stats.paymentCount;
        buckets.add(
          PeriodBucket(
            shortLabel: label,
            fullLabel: '$label ${monthsNom[now.month - 1].toLowerCase()}',
            issued: stats.issued,
            repaid: stats.repaid,
            debtCount: stats.debtCount,
            paymentCount: stats.paymentCount,
          ),
        );
      }

      return PeriodReport(
        period: period,
        title: '${monthsNom[now.month - 1]} ${now.year}',
        totalIssued: totalIssued,
        totalRepaid: totalRepaid,
        debtCount: totalDebtCount,
        paymentCount: totalPaymentCount,
        buckets: buckets,
      );
    }

    // ReportPeriod.year
    const monthsShort = [
      'Янв',
      'Фев',
      'Мар',
      'Апр',
      'Май',
      'Июн',
      'Июл',
      'Авг',
      'Сен',
      'Окт',
      'Ноя',
      'Дек',
    ];
    const monthsFull = [
      'Январь',
      'Февраль',
      'Март',
      'Апрель',
      'Май',
      'Июнь',
      'Июль',
      'Август',
      'Сентябрь',
      'Октябрь',
      'Ноябрь',
      'Декабрь',
    ];

    for (var m = 1; m <= 12; m++) {
      final start = DateTime(now.year, m, 1);
      final end = DateTime(now.year, m + 1, 1);
      final stats = _sumRange(start, end);
      totalIssued += stats.issued;
      totalRepaid += stats.repaid;
      totalDebtCount += stats.debtCount;
      totalPaymentCount += stats.paymentCount;
      buckets.add(
        PeriodBucket(
          shortLabel: monthsShort[m - 1],
          fullLabel: '${monthsFull[m - 1]} ${now.year}',
          issued: stats.issued,
          repaid: stats.repaid,
          debtCount: stats.debtCount,
          paymentCount: stats.paymentCount,
        ),
      );
    }

    return PeriodReport(
      period: period,
      title: '${now.year} год',
      totalIssued: totalIssued,
      totalRepaid: totalRepaid,
      debtCount: totalDebtCount,
      paymentCount: totalPaymentCount,
      buckets: buckets,
    );
  }

  ({double issued, double repaid, int debtCount, int paymentCount}) _sumRange(
    DateTime start,
    DateTime end,
  ) {
    double issued = 0;
    double repaid = 0;
    int debtCount = 0;
    int paymentCount = 0;
    for (final tx in _transactions) {
      if (!tx.createdAt.isBefore(start) && tx.createdAt.isBefore(end)) {
        if (tx.type == TransactionType.debt) {
          issued += tx.amount;
          debtCount++;
        } else {
          repaid += tx.amount;
          paymentCount++;
        }
      }
    }
    return (issued: issued, repaid: repaid, debtCount: debtCount, paymentCount: paymentCount);
  }

  // ---- Customer Lookup ----

  Customer? findCustomerById(String id) {
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Customer? findCustomerByExactName(String name) {
    final norm = _normalizeName(name);
    if (norm.isEmpty) return null;
    for (final c in _customers) {
      if (_normalizeName(c.name) == norm) return c;
    }
    return null;
  }

  List<Customer> suggestCustomers(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _customers.take(5).toList();
    return _customers
        .where((c) =>
            c.name.toLowerCase().contains(q) ||
            (c.phone ?? '').toLowerCase().contains(q) ||
            (c.address ?? '').toLowerCase().contains(q))
        .take(5)
        .toList();
  }

  static String _normalizeName(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  // ---- Filter & Search Mutators ----

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCustomerFilter(CustomerFilter filter) {
    _customerFilter = filter;
    notifyListeners();
  }

  void setCustomerSort(CustomerSort sort) {
    _customerSort = sort;
    notifyListeners();
  }

  void setArchiveFilter(ArchiveFilter filter) {
    _archiveFilter = filter;
    notifyListeners();
  }

  void setArchiveSearch(String query) {
    _archiveSearch = query;
    notifyListeners();
  }

  void setReportPeriod(ReportPeriod period) {
    _reportPeriod = period;
    notifyListeners();
  }

  void setDistrictSort(DistrictSort sort) {
    _districtSort = sort;
    notifyListeners();
  }

  // ---- Mutations ----

  Future<Customer> addDebt({
    String? existingCustomerId,
    required String name,
    required double amount,
    String? phone,
    String? address,
    String? note,
    DateTime? date,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Введите имя клиента');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Сумма должна быть больше нуля');
    }

    final cleanPhone = _cleanOptional(phone);
    final cleanAddress = _cleanOptional(address);
    final cleanNote = _cleanOptional(note);
    final ts = date ?? DateTime.now();

    Customer? target;
    if (existingCustomerId != null) {
      target = findCustomerById(existingCustomerId);
    }
    target ??= findCustomerByExactName(trimmedName);

    if (target == null) {
      target = Customer(
        id: _uuid.v4(),
        name: trimmedName,
        phone: cleanPhone,
        address: cleanAddress,
        createdAt: ts,
      );
      _customers.add(target);
    } else {
      final idx = _customers.indexWhere((c) => c.id == target!.id);
      if (idx != -1) {
        final updated = target.copyWith(
          phone: cleanPhone ?? target.phone,
          address: cleanAddress ?? target.address,
        );
        _customers[idx] = updated;
        target = updated;
      }
    }

    _transactions.add(
      LedgerTransaction(
        id: _uuid.v4(),
        customerId: target.id,
        type: TransactionType.debt,
        amount: amount,
        createdAt: ts,
        note: cleanNote,
      ),
    );

    await _persistAll();
    notifyListeners();
    return target;
  }

  /// Adds a repayment strictly bounded by the customer's remaining debt balance.
  /// Returns `true` if this payment fully closed the debt (moved client to archive).
  Future<bool> addPayment({
    required String customerId,
    required double amount,
    String? note,
    DateTime? date,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Сумма должна быть больше нуля');
    }
    final summary = summaryForCustomer(customerId);
    if (summary == null) {
      throw StateError('Клиент не найден');
    }
    if (summary.balance <= _eps) {
      throw StateError('Долг уже полностью погашен и находится в архиве');
    }
    if (amount > summary.balance + _eps) {
      throw ArgumentError(
        'Нельзя погасить больше остатка долга (${MoneyFmt.format(summary.balance, _currency)})',
      );
    }

    // Snap tiny rounding differences cleanly to the exact remaining balance
    final appliedAmount = (summary.balance - amount).abs() <= _eps ? summary.balance : amount;

    _transactions.add(
      LedgerTransaction(
        id: _uuid.v4(),
        customerId: customerId,
        type: TransactionType.payment,
        amount: appliedAmount,
        createdAt: date ?? DateTime.now(),
        note: _cleanOptional(note),
      ),
    );

    await _persistAll();
    notifyListeners();

    final after = summaryForCustomer(customerId);
    return after != null && after.isClosed;
  }

  Future<void> updateCustomer({
    required String customerId,
    required String name,
    String? phone,
    String? address,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return;
    final cleanPhone = _cleanOptional(phone);
    final cleanAddress = _cleanOptional(address);
    _customers[idx] = _customers[idx].copyWith(
      name: trimmedName,
      phone: cleanPhone,
      address: cleanAddress,
      clearPhone: cleanPhone == null,
      clearAddress: cleanAddress == null,
    );
    await _persistAll();
    notifyListeners();
  }

  /// Updates a transaction while preserving the invariant: totalPaid <= totalDebt.
  Future<void> updateTransaction({
    required String txId,
    required double amount,
    String? note,
    DateTime? createdAt,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Сумма должна быть больше нуля');
    }
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;

    final existing = _transactions[idx];
    final candidate = existing.copyWith(
      amount: amount,
      note: _cleanOptional(note),
      clearNote: _cleanOptional(note) == null,
      createdAt: createdAt,
    );

    final simulated = List<LedgerTransaction>.from(_transactions)..[idx] = candidate;
    final clientTxs = simulated.where((t) => t.customerId == existing.customerId).toList();
    double debtSum = 0;
    double paidSum = 0;
    for (final t in clientTxs) {
      if (t.type == TransactionType.debt) {
        debtSum += t.amount;
      } else {
        paidSum += t.amount;
      }
    }

    if (paidSum > debtSum + _eps) {
      throw ArgumentError(
        existing.type == TransactionType.payment
            ? 'Погашено не может превышать сумму долга (${MoneyFmt.format(debtSum, _currency)})'
            : 'Сумма долга не может быть меньше уже погашенного (${MoneyFmt.format(paidSum, _currency)})',
      );
    }

    _transactions[idx] = candidate;
    await _persistAll();
    notifyListeners();
  }

  /// Deletes a transaction while ensuring already-recorded repayments never exceed debt.
  Future<void> deleteTransaction(String txId) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;

    final target = _transactions[idx];
    if (target.type == TransactionType.debt) {
      double debtSum = 0;
      double paidSum = 0;
      for (final t in _transactions) {
        if (t.customerId != target.customerId || t.id == txId) continue;
        if (t.type == TransactionType.debt) {
          debtSum += t.amount;
        } else {
          paidSum += t.amount;
        }
      }
      if (paidSum > debtSum + _eps) {
        throw StateError(
          'Сначала удалите или уменьшите погашения — иначе оплата превысит долг',
        );
      }
    }

    _transactions.removeAt(idx);
    await _persistAll();
    notifyListeners();
  }

  Future<void> deleteCustomer(String customerId) async {
    _customers.removeWhere((c) => c.id == customerId);
    _transactions.removeWhere((t) => t.customerId == customerId);
    await _persistAll();
    notifyListeners();
  }

  // ---- Settings ----

  Future<void> setShopName(String name) async {
    final trimmed = name.trim();
    _shopName = trimmed.isEmpty ? 'Мой магазин' : trimmed;
    await _persistAll();
    notifyListeners();
  }

  Future<void> setCurrency(CurrencyOption option) async {
    _currency = option;
    await _persistAll();
    notifyListeners();
  }

  Future<void> setLargeDebtThreshold(double value) async {
    if (value <= 0) return;
    _largeDebtThreshold = value;
    await _persistAll();
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    await _persistAll();
    notifyListeners();
  }

  Future<void> clearAllData() async {
    _customers = [];
    _transactions = [];
    await _persistAll();
    notifyListeners();
  }

  String? _cleanOptional(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
