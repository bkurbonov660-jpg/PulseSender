import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/ledger_models.dart';

class LedgerStore extends ChangeNotifier {
  static const String _customersKey = 'hisobly_customers_v1';
  static const String _transactionsKey = 'hisobly_transactions_v1';
  static const String _shopNameKey = 'hisobly_shop_name_v1';
  static const String _currencyKey = 'hisobly_currency_v1';
  static const String _largeThresholdKey = 'hisobly_large_threshold_v1';
  static const String _darkModeKey = 'hisobly_dark_mode_v1';
  static const String _initializedKey = 'hisobly_initialized_v1';
  static const String _isDemoKey = 'hisobly_is_demo_v1';

  final Uuid _uuid = const Uuid();
  SharedPreferences? _prefs;

  List<Customer> _customers = [];
  List<LedgerTransaction> _transactions = [];

  String _shopName = 'Мой магазин';
  CurrencyOption _currency = CurrencyOption.tjs;
  double _largeDebtThreshold = 1000;
  bool _darkMode = false;
  bool _isDemoData = false;
  bool _loaded = false;

  // View filters / search state
  String _searchQuery = '';
  CustomerFilter _customerFilter = CustomerFilter.all;
  CustomerSort _customerSort = CustomerSort.highestDebt;
  ArchiveFilter _archiveFilter = ArchiveFilter.all;
  String _archiveSearch = '';

  bool get loaded => _loaded;
  String get shopName => _shopName;
  CurrencyOption get currency => _currency;
  double get largeDebtThreshold => _largeDebtThreshold;
  bool get darkMode => _darkMode;
  bool get isDemoData => _isDemoData;

  String get searchQuery => _searchQuery;
  CustomerFilter get customerFilter => _customerFilter;
  CustomerSort get customerSort => _customerSort;
  ArchiveFilter get archiveFilter => _archiveFilter;
  String get archiveSearch => _archiveSearch;

  List<Customer> get customers => List.unmodifiable(_customers);
  List<LedgerTransaction> get transactions => List.unmodifiable(_transactions);

  Future<void> init({bool seedDemoOnFirstLaunch = true}) async {
    _prefs = await SharedPreferences.getInstance();
    final initialized = _prefs!.getBool(_initializedKey) ?? false;

    _shopName = _prefs!.getString(_shopNameKey) ?? 'Мой магазин';
    _currency = CurrencyOption.fromCode(_prefs!.getString(_currencyKey));
    _largeDebtThreshold = _prefs!.getDouble(_largeThresholdKey) ?? 1000;
    _darkMode = _prefs!.getBool(_darkModeKey) ?? false;
    _isDemoData = _prefs!.getBool(_isDemoKey) ?? false;

    if (!initialized && seedDemoOnFirstLaunch) {
      _seedDemoData();
      _isDemoData = true;
      await _persistAll();
      await _prefs!.setBool(_initializedKey, true);
    } else {
      _loadFromPrefs();
      if (!initialized) {
        await _prefs!.setBool(_initializedKey, true);
      }
    }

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
      _customers = list
          .map((e) => Customer.fromJson(e as Map<String, dynamic>))
          .toList();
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
    await p.setBool(_isDemoKey, _isDemoData);
  }

  // ---- Computed Summaries ----

  CustomerSummary? summaryForCustomer(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return null;
    final customer = _customers[idx];
    return _buildSummary(customer, _transactions.where((t) => t.customerId == customerId).toList());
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
        totalPaid += tx.amount;
        paymentCount++;
        lastPaymentAt = tx.createdAt;
      }
      snapshots.add(
        LedgerEntrySnapshot(
          transaction: tx,
          balanceBefore: before,
          balanceAfter: running,
        ),
      );
    }

    final lastActivity = sortedAsc.isNotEmpty ? sortedAsc.last.createdAt : customer.createdAt;

    return CustomerSummary(
      customer: customer,
      totalDebt: totalDebt,
      totalPaid: totalPaid,
      balance: running,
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
      if (s.balance > 0.009) sum += s.balance;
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
    final sum = active.fold<double>(0, (a, b) => a + b.balance);
    return sum / active.length;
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
    return active.take(6).toList();
  }

  List<CustomerSummary> get filteredSummaries {
    final now = DateTime.now();
    final q = _searchQuery.trim().toLowerCase();

    var list = allSummaries.where((s) {
      if (q.isNotEmpty) {
        final nameMatch = s.customer.name.toLowerCase().contains(q);
        final phoneMatch = (s.customer.phone ?? '').toLowerCase().contains(q);
        final addrMatch = (s.customer.address ?? '').toLowerCase().contains(q);
        if (!nameMatch && !phoneMatch && !addrMatch) return false;
      }

      switch (_customerFilter) {
        case CustomerFilter.all:
          return true;
        case CustomerFilter.active:
          return s.isActiveDebtor;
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
          // Keep active debtors first when sorting smallest->largest, then closed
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
    list.sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    return list;
  }

  /// Last 7 days daily totals (oldest -> newest) for analytics chart.
  List<({DateTime day, double issued, double repaid})> get last7DaysActivity {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <({DateTime day, double issued, double repaid})>[];

    for (var i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final nextDay = day.add(const Duration(days: 1));
      double issued = 0;
      double repaid = 0;
      for (final tx in _transactions) {
        if (!tx.createdAt.isBefore(day) && tx.createdAt.isBefore(nextDay)) {
          if (tx.type == TransactionType.debt) {
            issued += tx.amount;
          } else {
            repaid += tx.amount;
          }
        }
      }
      result.add((day: day, issued: issued, repaid: repaid));
    }
    return result;
  }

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

  // ---- Mutations ----

  /// Adds a debt entry. If [existingCustomerId] is provided OR a customer with
  /// the exact same normalized name already exists, attaches the debt to that
  /// customer's unified archive (and enriches missing phone/address if provided).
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
      throw ArgumentError('Имя обязательно для заполнения');
    }
    if (amount <= 0) {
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

  Future<void> addPayment({
    required String customerId,
    required double amount,
    String? note,
    DateTime? date,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Сумма погашения должна быть больше нуля');
    }
    final customer = findCustomerById(customerId);
    if (customer == null) return;

    _transactions.add(
      LedgerTransaction(
        id: _uuid.v4(),
        customerId: customerId,
        type: TransactionType.payment,
        amount: amount,
        createdAt: date ?? DateTime.now(),
        note: _cleanOptional(note),
      ),
    );

    await _persistAll();
    notifyListeners();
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

  Future<void> updateTransaction({
    required String txId,
    required double amount,
    String? note,
    DateTime? createdAt,
  }) async {
    if (amount <= 0) return;
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx == -1) return;
    final cleanNote = _cleanOptional(note);
    _transactions[idx] = _transactions[idx].copyWith(
      amount: amount,
      note: cleanNote,
      clearNote: cleanNote == null,
      createdAt: createdAt,
    );
    await _persistAll();
    notifyListeners();
  }

  Future<void> deleteTransaction(String txId) async {
    _transactions.removeWhere((t) => t.id == txId);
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
    _isDemoData = false;
    await _persistAll();
    notifyListeners();
  }

  Future<void> restoreDemoData() async {
    _seedDemoData();
    _isDemoData = true;
    await _persistAll();
    notifyListeners();
  }

  String? _cleanOptional(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  void _seedDemoData() {
    final now = DateTime.now();
    DateTime ago({int days = 0, int hours = 0, int minutes = 0}) =>
        now.subtract(Duration(days: days, hours: hours, minutes: minutes));

    final c1 = Customer(
      id: 'demo-c1',
      name: 'Фаррух Каримов',
      phone: '+992 90 124 88 10',
      address: 'ул. Рудаки, 42',
      createdAt: ago(days: 22),
    );
    final c2 = Customer(
      id: 'demo-c2',
      name: 'Дилором Сафарова',
      phone: '+992 93 512 30 44',
      address: 'мкр. 63, дом 14',
      createdAt: ago(days: 18),
    );
    final c3 = Customer(
      id: 'demo-c3',
      name: 'Рустам Назаров',
      phone: '+992 91 800 45 12',
      address: null,
      createdAt: ago(days: 15),
    );
    final c4 = Customer(
      id: 'demo-c4',
      name: 'Замира Холикова',
      phone: null,
      address: 'пр. Сомони, 8',
      createdAt: ago(days: 12),
    );
    final c5 = Customer(
      id: 'demo-c5',
      name: 'Бахтиёр Юсупов',
      phone: '+992 98 711 22 09',
      address: 'ул. Айни, 19',
      createdAt: ago(days: 28),
    );
    final c6 = Customer(
      id: 'demo-c6',
      name: 'Собир Ахмедов',
      phone: '+992 92 405 17 61',
      address: null,
      createdAt: ago(days: 5),
    );

    _customers = [c1, c2, c3, c4, c5, c6];
    _transactions = [
      // Фаррух — самый крупный должник, несколько записей и частичное погашение в одном архиве
      LedgerTransaction(
        id: 'demo-t1',
        customerId: c1.id,
        type: TransactionType.debt,
        amount: 1450,
        createdAt: ago(days: 22, hours: 3),
        note: 'Первый долг',
      ),
      LedgerTransaction(
        id: 'demo-t2',
        customerId: c1.id,
        type: TransactionType.payment,
        amount: 600,
        createdAt: ago(days: 14, hours: 1),
        note: 'Частичное погашение',
      ),
      LedgerTransaction(
        id: 'demo-t3',
        customerId: c1.id,
        type: TransactionType.debt,
        amount: 980,
        createdAt: ago(days: 6, hours: 2),
      ),
      LedgerTransaction(
        id: 'demo-t4',
        customerId: c1.id,
        type: TransactionType.debt,
        amount: 620,
        createdAt: ago(days: 1, hours: 4),
        note: 'Взял дополнительно',
      ),
      // Дилором — средний/крупный долг, аккуратно возвращает
      LedgerTransaction(
        id: 'demo-t5',
        customerId: c2.id,
        type: TransactionType.debt,
        amount: 1120,
        createdAt: ago(days: 18),
      ),
      LedgerTransaction(
        id: 'demo-t6',
        customerId: c2.id,
        type: TransactionType.payment,
        amount: 420,
        createdAt: ago(days: 5, hours: 6),
        note: 'Оплата наличными',
      ),
      LedgerTransaction(
        id: 'demo-t7',
        customerId: c2.id,
        type: TransactionType.debt,
        amount: 540,
        createdAt: ago(days: 2, hours: 2),
      ),
      // Рустам — без адреса
      LedgerTransaction(
        id: 'demo-t8',
        customerId: c3.id,
        type: TransactionType.debt,
        amount: 850,
        createdAt: ago(days: 4, hours: 5),
      ),
      LedgerTransaction(
        id: 'demo-t9',
        customerId: c3.id,
        type: TransactionType.payment,
        amount: 200,
        createdAt: ago(days: 0, hours: 3, minutes: 20),
      ),
      // Замира — полностью погашенный долг (пример архива закрытых)
      LedgerTransaction(
        id: 'demo-t10',
        customerId: c4.id,
        type: TransactionType.debt,
        amount: 760,
        createdAt: ago(days: 12),
      ),
      LedgerTransaction(
        id: 'demo-t11',
        customerId: c4.id,
        type: TransactionType.payment,
        amount: 760,
        createdAt: ago(days: 3, hours: 1),
        note: 'Закрыто полностью',
      ),
      // Бахтиёр — закрыл первый долг, потом снова взял (всё в одном архиве!)
      LedgerTransaction(
        id: 'demo-t12',
        customerId: c5.id,
        type: TransactionType.debt,
        amount: 500,
        createdAt: ago(days: 28),
      ),
      LedgerTransaction(
        id: 'demo-t13',
        customerId: c5.id,
        type: TransactionType.payment,
        amount: 500,
        createdAt: ago(days: 19),
        note: 'Вернул всё',
      ),
      LedgerTransaction(
        id: 'demo-t14',
        customerId: c5.id,
        type: TransactionType.debt,
        amount: 340,
        createdAt: ago(days: 0, hours: 1, minutes: 45),
      ),
      // Собир — полностью погашенный
      LedgerTransaction(
        id: 'demo-t15',
        customerId: c6.id,
        type: TransactionType.debt,
        amount: 430,
        createdAt: ago(days: 5),
      ),
      LedgerTransaction(
        id: 'demo-t16',
        customerId: c6.id,
        type: TransactionType.payment,
        amount: 430,
        createdAt: ago(days: 0, hours: 6),
        note: 'Погасил целиком',
      ),
    ];
  }
}
