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

class MoneyFmt {
  static String format(double amount, CurrencyOption currency, {bool showSign = false}) {
    final absVal = amount.abs();
    final hasDecimals = (absVal - absVal.roundToDouble()).abs() > 0.009;
    final formatter = NumberFormat(hasDecimals ? '#,##0.00' : '#,##0', 'ru_RU');
    final numStr = formatter.format(absVal).replaceAll(',', ' ').replaceAll('\u00A0', ' ');
    final sign = showSign
        ? (amount > 0.009 ? '+' : (amount < -0.009 ? '−' : ''))
        : (amount < -0.009 ? '−' : '');
    return currency == CurrencyOption.usd ? '$sign${currency.symbol}$numStr' : '$sign$numStr ${currency.symbol}';
  }

  static String shortNumber(double amount) {
    final absVal = amount.abs();
    final hasDecimals = (absVal - absVal.roundToDouble()).abs() > 0.009;
    final formatter = NumberFormat(hasDecimals ? '#,##0.00' : '#,##0', 'ru_RU');
    return formatter.format(absVal).replaceAll(',', ' ').replaceAll('\u00A0', ' ');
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
      return DateFormat('d MMMM', 'ru_RU').format(dt);
    }
    return DateFormat('d MMM yyyy', 'ru_RU').format(dt);
  }

  static String fullDateTimeRu(DateTime dt) {
    return DateFormat('d MMM yyyy, HH:mm', 'ru_RU').format(dt);
  }
}
