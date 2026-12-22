import 'package:flutter_test/flutter_test.dart';
import 'package:hisobly/models/ledger_models.dart';
import 'package:hisobly/state/ledger_store.dart';

void main() {
  group('LedgerStore core flows', () {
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
      expect(summary.entriesNewestFirst.length, equals(2));
      expect(summary.entriesNewestFirst.first.balanceBefore, equals(500));
      expect(summary.entriesNewestFirst.first.balanceAfter, equals(850));
    });

    test('allows creating debt with only mandatory name and amount', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);

      final c = await store.addDebt(name: 'Мадина', amount: 120);
      expect(c.phone, isNull);
      expect(c.address, isNull);
      expect(store.summaryForCustomer(c.id)!.balance, equals(120));
    });

    test('keeps closed debt in archive and merges future debts into same history', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      final c = await store.addDebt(
        name: 'Бахтиёр',
        amount: 400,
        date: DateTime(2026, 12, 1),
      );
      await store.addPayment(
        customerId: c.id,
        amount: 400,
        date: DateTime(2026, 12, 5),
      );

      final closed = store.summaryForCustomer(c.id)!;
      expect(closed.isClosed, isTrue);
      expect(closed.balance, equals(0));
      expect(closed.lastPaymentAt, equals(DateTime(2026, 12, 5)));
      expect(store.closedCustomersCount, equals(1));

      // Borrows again later -> stays in the SAME archive
      await store.addDebt(
        name: 'Бахтиёр',
        amount: 250,
        date: DateTime(2026, 12, 20),
      );
      final reopened = store.summaryForCustomer(c.id)!;
      expect(store.customers.length, equals(1));
      expect(reopened.isClosed, isFalse);
      expect(reopened.isActiveDebtor, isTrue);
      expect(reopened.totalDebt, equals(650));
      expect(reopened.totalPaid, equals(400));
      expect(reopened.balance, equals(250));
      expect(reopened.totalOperations, equals(3));
    });

    test('filters and sorts correctly including highest debtor and search', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: [], largeDebtThreshold: 1000);
      await store.addDebt(name: 'Али', amount: 300, phone: '900111222', date: DateTime(2026, 12, 10));
      await store.addDebt(name: 'Вали', amount: 1800, address: 'мкр. 63', date: DateTime(2026, 12, 11));
      final z = await store.addDebt(name: 'Замира', amount: 600, date: DateTime(2026, 12, 12));
      await store.addPayment(customerId: z.id, amount: 600, date: DateTime(2026, 12, 13));

      expect(store.topDebtor?.customer.name, equals('Вали'));
      expect(store.filteredSummaries.first.customer.name, equals('Вали'));

      store.setCustomerFilter(CustomerFilter.large);
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Вали']));

      store.setCustomerFilter(CustomerFilter.closed);
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Замира']));

      store.setCustomerFilter(CustomerFilter.all);
      store.setCustomerSort(CustomerSort.lowestDebt);
      expect(store.filteredSummaries.first.customer.name, equals('Али'));

      store.setSearchQuery('мкр. 63');
      expect(store.filteredSummaries.map((e) => e.customer.name).toList(), equals(['Вали']));
    });

    test('recalculates running balances after editing or deleting a transaction', () async {
      final store = LedgerStore()..loadInMemory(customers: [], transactions: []);
      final c = await store.addDebt(name: 'Рустам', amount: 1000, date: DateTime(2026, 12, 1));
      await store.addPayment(customerId: c.id, amount: 300, date: DateTime(2026, 12, 2));

      final firstTx = store.summaryForCustomer(c.id)!.entriesNewestFirst.last.transaction;
      await store.updateTransaction(txId: firstTx.id, amount: 1200);
      expect(store.summaryForCustomer(c.id)!.balance, equals(900));

      final paymentTx = store.summaryForCustomer(c.id)!.entriesNewestFirst.first.transaction;
      await store.deleteTransaction(paymentTx.id);
      expect(store.summaryForCustomer(c.id)!.balance, equals(1200));
    });
  });
}
