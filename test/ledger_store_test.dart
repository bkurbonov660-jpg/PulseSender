import 'package:flutter_test/flutter_test.dart';
import 'package:hisobly/models/ledger_models.dart';
import 'package:hisobly/state/ledger_store.dart';

void main() {
  group('LedgerStore v1.1 core & invariants', () {
    test('starts cleanly with zero demo data and active filter default', () {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      expect(store.customers, isEmpty);
      expect(store.transactions, isEmpty);
      expect(store.customerFilter, equals(CustomerFilter.active));
      expect(store.archiveFilter, equals(ArchiveFilter.closedClients));
    });

    test('merges repeated debts for the same person into one unified archive', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);

      final c1 = await store.addDebt(
        name: 'Фаррух Каримов',
        amount: 500,
        phone: '+992 90 111 22 33',
        date: DateTime(2026, 12, 10, 10, 0),
      );
      final c2 = await store.addDebt(
        name: '  фаррух   каримов ',
        amount: 350,
        address: 'ул. Рудаки, 12',
        date: DateTime(2026, 12, 12, 14, 30),
      );

      expect(c1.id, equals(c2.id));
      expect(store.customers.length, equals(1));
      final summary = store.summaryForCustomer(c1.id)!;
      expect(summary.totalDebt, equals(850));
      expect(summary.balance, equals(850));
      expect(summary.customer.phone, equals('+992 90 111 22 33'));
      expect(summary.customer.address, equals('ул. Рудаки, 12'));
      expect(summary.entriesNewestFirst.first.balanceBefore, equals(500));
      expect(summary.entriesNewestFirst.first.balanceAfter, equals(850));
    });

    test('strictly forbids paying more than remaining debt and auto-archives on full pay', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      final c = await store.addDebt(name: 'Али', amount: 500, date: DateTime(2026, 12, 10));

      // Cannot pay 600 on a 500 debt
      await expectLater(
        store.addPayment(customerId: c.id, amount: 600),
        throwsA(isA<ArgumentError>()),
      );
      expect(store.summaryForCustomer(c.id)!.totalPaid, equals(0));
      expect(store.summaryForCustomer(c.id)!.balance, equals(500));

      // Partial payment of 200 succeeds, leaving 300
      final closedPartial = await store.addPayment(customerId: c.id, amount: 200);
      expect(closedPartial, isFalse);
      expect(store.summaryForCustomer(c.id)!.balance, equals(300));

      // Cannot pay 400 when only 300 remains
      await expectLater(
        store.addPayment(customerId: c.id, amount: 400),
        throwsA(isA<ArgumentError>()),
      );

      // Exact remaining payment of 300 closes debt and moves to archive
      final closedNow = await store.addPayment(customerId: c.id, amount: 300);
      expect(closedNow, isTrue);
      final closed = store.summaryForCustomer(c.id)!;
      expect(closed.isClosed, isTrue);
      expect(closed.balance, equals(0));
      expect(closed.totalPaid, equals(500));

      // Disappears from default active list, present in closed archive
      expect(store.filteredSummaries, isEmpty);
      expect(store.filteredClosedClients.map((e) => e.customer.name).toList(), equals(['Али']));

      // Trying to pay 100 MORE after full settlement is strictly blocked!
      await expectLater(
        store.addPayment(customerId: c.id, amount: 100),
        throwsA(isA<StateError>()),
      );
      expect(store.summaryForCustomer(c.id)!.totalPaid, equals(500));
    });

    test('prevents editing or deleting transactions in a way that causes overpayment', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      final c = await store.addDebt(name: 'Рустам', amount: 500, date: DateTime(2026, 12, 1));
      await store.addPayment(customerId: c.id, amount: 400, date: DateTime(2026, 12, 2));

      final summary = store.summaryForCustomer(c.id)!;
      final paymentTx = summary.entriesNewestFirst.first.transaction;
      final debtTx = summary.entriesNewestFirst.last.transaction;

      // Cannot increase payment to 600 when debt is 500
      await expectLater(
        store.updateTransaction(txId: paymentTx.id, amount: 600),
        throwsA(isA<ArgumentError>()),
      );
      // Cannot lower debt to 300 when 400 is already repaid
      await expectLater(
        store.updateTransaction(txId: debtTx.id, amount: 300),
        throwsA(isA<ArgumentError>()),
      );
      // Cannot delete debt while repayment exists
      await expectLater(
        store.deleteTransaction(debtTx.id),
        throwsA(isA<StateError>()),
      );
    });

    test('reopens client from archive when they borrow again, keeping full history', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      final c = await store.addDebt(name: 'Бахтиёр', amount: 400, date: DateTime(2026, 12, 1));
      await store.addPayment(customerId: c.id, amount: 400, date: DateTime(2026, 12, 5));
      expect(store.closedCustomersCount, equals(1));

      await store.addDebt(name: 'Бахтиёр', amount: 250, date: DateTime(2026, 12, 20));
      final reopened = store.summaryForCustomer(c.id)!;
      expect(store.customers.length, equals(1));
      expect(reopened.isActiveDebtor, isTrue);
      expect(reopened.totalDebt, equals(650));
      expect(reopened.totalPaid, equals(400));
      expect(reopened.balance, equals(250));
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Бахтиёр']));
    });

    test('aggregates week, month, and year period reports accurately', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      final ref = DateTime(2026, 12, 22); // Tuesday

      final c1 = await store.addDebt(name: 'Али', amount: 500, date: DateTime(2026, 12, 21, 10)); // Mon this week
      await store.addPayment(customerId: c1.id, amount: 200, date: DateTime(2026, 12, 22, 12)); // Tue this week
      await store.addDebt(name: 'Вали', amount: 800, date: DateTime(2026, 12, 5, 11)); // earlier this month
      await store.addDebt(name: 'Собир', amount: 1200, date: DateTime(2026, 3, 14, 15)); // earlier this year
      await store.addDebt(name: 'Прошлый', amount: 900, date: DateTime(2025, 12, 10, 9)); // last year

      final week = store.buildPeriodReport(ReportPeriod.week, reference: ref);
      expect(week.buckets.length, equals(7));
      expect(week.totalIssued, equals(500));
      expect(week.totalRepaid, equals(200));
      expect(week.net, equals(300));

      final month = store.buildPeriodReport(ReportPeriod.month, reference: ref);
      expect(month.totalIssued, equals(1300));
      expect(month.totalRepaid, equals(200));

      final year = store.buildPeriodReport(ReportPeriod.year, reference: ref);
      expect(year.buckets.length, equals(12));
      expect(year.totalIssued, equals(2500));
      expect(year.totalRepaid, equals(200));
      expect(year.buckets[2].issued, equals(1200)); // March
      expect(year.buckets[11].issued, equals(1300)); // December
    });

    test('filters and sorts correctly including largest debtor and search', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: [], largeDebtThreshold: 1000);
      await store.addDebt(name: 'Али', amount: 300, phone: '900111222', date: DateTime(2026, 12, 10));
      await store.addDebt(name: 'Вали', amount: 1800, address: 'мкр. 63', date: DateTime(2026, 12, 11));
      final z = await store.addDebt(name: 'Замира', amount: 600, date: DateTime(2026, 12, 12));
      await store.addPayment(customerId: z.id, amount: 600, date: DateTime(2026, 12, 13));

      expect(store.topDebtor?.customer.name, equals('Вали'));
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Вали', 'Али']));

      store.setCustomerFilter(CustomerFilter.large);
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Вали']));

      store.setCustomerFilter(CustomerFilter.closed);
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Замира']));

      store.setCustomerFilter(CustomerFilter.active);
      store.setCustomerSort(CustomerSort.lowestDebt);
      expect(store.filteredSummaries.first.customer.name, equals('Али'));

      store.setSearchQuery('мкр. 63');
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Вали']));
    });

    test('formats decimals with dot separator and space thousands cleanly', () {
      expect(MoneyFmt.format(7.81, CurrencyOption.tjs), equals('7.81 сом.'));
      expect(MoneyFmt.format(492.19, CurrencyOption.tjs), equals('492.19 сом.'));
      expect(MoneyFmt.format(62.5, CurrencyOption.tjs), equals('62.50 сом.'));
      expect(MoneyFmt.format(500, CurrencyOption.tjs), equals('500 сом.'));
      expect(MoneyFmt.format(50000000000, CurrencyOption.tjs), equals('50 000 000 000 сом.'));
      expect(MoneyFmt.shortNumber(15.62), equals('15.62'));
      expect(MoneyFmt.format(1250.5, CurrencyOption.usd), equals('\$1 250.50'));
    });

    test('groups clients from the same address or settlement into one district', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);

      await store.addDebt(name: 'Али', amount: 300, address: 'Адрес Б');
      await store.addDebt(name: 'Вали', amount: 700, address: '  адрес   б ');
      await store.addDebt(name: 'Дилором', amount: 450, address: 'Бустон, ул. Навои 5');
      await store.addDebt(name: 'Собир', amount: 550, address: 'бустон, дом 12');
      await store.addDebt(name: 'Без адреса', amount: 200);

      final districts = store.districtSummaries;
      expect(districts.length, equals(3));

      // Highest debt first: "Адрес Б" (1000) == "Бустон" (1000), unassigned ("Без района") last
      final b = store.districtByKey('адрес б')!;
      expect(b.name, equals('Адрес Б'));
      expect(b.outstandingDebt, equals(1000));
      expect(b.activeDebtorsCount, equals(2));
      expect(b.topDebtor?.customer.name, equals('Вали'));

      final buston = store.districtByKey('бустон')!;
      expect(buston.name, equals('Бустон'));
      expect(buston.outstandingDebt, equals(1000));
      expect(buston.activeDebtorsCount, equals(2));

      expect(districts.last.isUnassigned, isTrue);
      expect(districts.last.outstandingDebt, equals(200));

      expect(store.existingDistrictNames.length, equals(2));
    });
  });
}
