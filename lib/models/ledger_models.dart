import 'package:intl/intl.dart';

enum TransactionType { debt, payment }

enum CustomerFilter {
  active('Должны'),
  all('Все'),
  large('Крупные'),
  closed('Архив'),
  recent7d('За 7 дней');

  const CustomerFilter(this.label);
  final String label;
}

enum CustomerSort {
  highestDebt('Сначала больший долг'),
  lowestDebt('Сначала меньший долг'),
  newestActivity('Сначала недавние'),
  oldestActivity('Сначала давние'),
  nameAsc('По имени (А–Я)'),
  mostOperations('Больше операций');

  const CustomerSort(this.label);
  final String label;
}

enum DistrictSort {
  highestDebt('По сумме долга'),
  mostDebtors('По числу должников'),
  nameAsc('По алфавиту');

  const DistrictSort(this.label);
  final String label;
}

enum ArchiveFilter {
  closedClients('Закрытые'),
  all('Все операции'),
  debt('Выдано'),
  payment('Погашено');

  const ArchiveFilter(this.label);
  final String label;
}

enum ReportPeriod {
  week('Неделя'),
  month('Месяц'),
  year('Год');

  const ReportPeriod(this.label);
  final String label;
}

enum CurrencyOption {
  tjs('TJS', 'сом.', 'Таджикский сомони'),
  rub('RUB', '₽', 'Российский рубль'),
  usd('USD', '\$', 'Доллар США'),
  uzs('UZS', 'сум', 'Узбекский сум'),
  kzt('KZT', '₸', 'Казахстанский тенге');

  const CurrencyOption(this.code, this.symbol, this.fullName);
  final String code;
  final String symbol;
  final String fullName;

  static CurrencyOption fromCode(String? code) {
    for (final c in values) {
      if (c.code == code) return c;
    }
    return CurrencyOption.tjs;
  }
}

class Customer {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final DateTime createdAt;

  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.createdAt,
  });

  /// Returns display name for this customer's district / settlement.
  /// Extracts the segment before the first comma (e.g. "Бустон, дом 5" -> "Бустон"),
  /// or returns the trimmed full address when no comma is present.
  String get districtName => DistrictFmt.extractDisplay(address);

  /// Normalized key for case/space-insensitive grouping (e.g. "Адрес Б" == " адрес   б ").
  String get districtKey => DistrictFmt.normalizeKey(address);

  bool get hasDistrict => districtKey != DistrictFmt.unassignedKey;

  Customer copyWith({
    String? name,
    String? phone,
    String? address,
    bool clearPhone = false,
    bool clearAddress = false,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phone: clearPhone ? null : (phone ?? this.phone),
      address: clearAddress ? null : (address ?? this.address),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: json['id'] as String,
        name: (json['name'] as String?)?.trim() ?? 'Без имени',
        phone: _emptyToNull(json['phone'] as String?),
        address: _emptyToNull(json['address'] as String?),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

  static String? _emptyToNull(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}

class DistrictFmt {
  static const String unassignedKey = '__unassigned__';
  static const String unassignedLabel = 'Без района';

  static String extractDisplay(String? address) {
    final clean = (address ?? '').trim();
    if (clean.isEmpty) return unassignedLabel;
    final commaIdx = clean.indexOf(',');
    final raw = (commaIdx > 0 ? clean.substring(0, commaIdx) : clean)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return raw.isEmpty ? unassignedLabel : raw;
  }

  static String normalizeKey(String? address) {
    final display = extractDisplay(address);
    if (display == unassignedLabel) return unassignedKey;
    return display.toLowerCase();
  }
}

class DistrictSummary {
  final String key;
  final String name;
  final bool isUnassigned;
  final double outstandingDebt;
  final double totalIssued;
  final double totalPaid;
  final int activeDebtorsCount;
  final int closedCustomersCount;
  final List<CustomerSummary> clients;
  final CustomerSummary? topDebtor;

  const DistrictSummary({
    required this.key,
    required this.name,
    required this.isUnassigned,
    required this.outstandingDebt,
    required this.totalIssued,
    required this.totalPaid,
    required this.activeDebtorsCount,
    required this.closedCustomersCount,
    required this.clients,
    required this.topDebtor,
  });

  int get totalClients => clients.length;
  double get repaidRatio =>
      totalIssued > 0 ? (totalPaid / totalIssued).clamp(0.0, 1.0) : 0.0;
}

class LedgerTransaction {
  final String id;
  final String customerId;
  final TransactionType type;
  final double amount;
  final DateTime createdAt;
  final String? note;

  const LedgerTransaction({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    required this.createdAt,
    this.note,
  });

  LedgerTransaction copyWith({
    TransactionType? type,
    double? amount,
    DateTime? createdAt,
    String? note,
    bool clearNote = false,
  }) {
    return LedgerTransaction(
      id: id,
      customerId: customerId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'type': type.name,
        'amount': amount,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  factory LedgerTransaction.fromJson(Map<String, dynamic> json) => LedgerTransaction(
        id: json['id'] as String,
        customerId: json['customerId'] as String,
        type: json['type'] == 'payment' ? TransactionType.payment : TransactionType.debt,
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        note: Customer._emptyToNull(json['note'] as String?),
      );
}

class LedgerEntrySnapshot {
  final LedgerTransaction transaction;
  final double balanceBefore;
  final double balanceAfter;

  const LedgerEntrySnapshot({
    required this.transaction,
    required this.balanceBefore,
    required this.balanceAfter,
  });
}

class CustomerSummary {
  final Customer customer;
  final double totalDebt;
  final double totalPaid;
  final double balance;
  final int debtCount;
  final int paymentCount;
  final DateTime lastActivityAt;
  final DateTime? lastDebtAt;
  final DateTime? lastPaymentAt;
  final List<LedgerEntrySnapshot> entriesNewestFirst;

  const CustomerSummary({
    required this.customer,
    required this.totalDebt,
    required this.totalPaid,
    required this.balance,
    required this.debtCount,
    required this.paymentCount,
    required this.lastActivityAt,
    required this.lastDebtAt,
    required this.lastPaymentAt,
    required this.entriesNewestFirst,
  });

  int get totalOperations => debtCount + paymentCount;
  bool get isActiveDebtor => balance > 0.009;
  bool get isClosed => balance <= 0.009 && debtCount > 0;
  double get repaidRatio => totalDebt > 0 ? (totalPaid / totalDebt).clamp(0.0, 1.0) : 0.0;
}

class PeriodBucket {
  final String shortLabel;
  final String fullLabel;
  final double issued;
  final double repaid;
  final int debtCount;
  final int paymentCount;

  const PeriodBucket({
    required this.shortLabel,
    required this.fullLabel,
    required this.issued,
    required this.repaid,
    required this.debtCount,
    required this.paymentCount,
  });

  double get net => issued - repaid;
  bool get hasActivity => issued > 0 || repaid > 0;
}

class PeriodReport {
  final ReportPeriod period;
  final String title;
  final double totalIssued;
  final double totalRepaid;
  final int debtCount;
  final int paymentCount;
  final List<PeriodBucket> buckets;

  const PeriodReport({
    required this.period,
    required this.title,
    required this.totalIssued,
    required this.totalRepaid,
    required this.debtCount,
    required this.paymentCount,
    required this.buckets,
  });

  double get net => totalIssued - totalRepaid;
  double get repaidRatio =>
      totalIssued > 0 ? (totalRepaid / totalIssued).clamp(0.0, 1.0) : 0.0;
  int get totalOperations => debtCount + paymentCount;
}

/// Deterministic money & date formatter.
/// Guarantees clean space-grouped integers and a crisp DOT decimal separator
/// (e.g. "7.81 сом.", "492.19 сом.", "50 000 000 000 сом.") across all locales.
class MoneyFmt {
  static String shortNumber(double amount) {
    final absVal = amount.abs();
    final hasDecimals = (absVal - absVal.roundToDouble()).abs() > 0.009;
    final fixed = hasDecimals ? absVal.toStringAsFixed(2) : absVal.round().toString();
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buf.write(' ');
      }
      buf.write(intPart[i]);
    }
    if (parts.length > 1) {
      var frac = parts[1];
      // Trim trailing zero only for clean .5 instead of .50? Keep 2 digits like 62.50 / 7.81
      // per Stripe & banking convention for consistent decimal alignment!
      if (frac != '00') {
        buf.write('.');
        buf.write(frac);
      }
    }
    return buf.toString();
  }

  static String format(double amount, CurrencyOption currency, {bool showSign = false}) {
    final numStr = shortNumber(amount);
    final sign = showSign
        ? (amount > 0.009 ? '+' : (amount < -0.009 ? '−' : ''))
        : (amount < -0.009 ? '−' : '');
    return currency == CurrencyOption.usd
        ? '$sign${currency.symbol}$numStr'
        : '$sign$numStr ${currency.symbol}';
  }

  static String inputNumber(double amount) {
    if ((amount - amount.roundToDouble()).abs() <= 0.009) {
      return amount.round().toString();
    }
    return amount.toStringAsFixed(2);
  }

  static String dateRu(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Сегодня';
    if (diff == 1) return 'Вчера';
    if (dt.year == now.year) {
      return DateFormat('d MMM', 'ru_RU').format(dt);
    }
    return DateFormat('d MMM yyyy', 'ru_RU').format(dt);
  }

  static String fullDateTimeRu(DateTime dt) {
    return DateFormat('d MMM yyyy, HH:mm', 'ru_RU').format(dt);
  }
}
