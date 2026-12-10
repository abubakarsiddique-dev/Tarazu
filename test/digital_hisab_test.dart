import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarazu/core/theme/app_theme.dart';
import 'package:tarazu/features/digital/application/digital_providers.dart';
import 'package:tarazu/features/digital/data/digital_repository.dart';
import 'package:tarazu/features/digital/domain/digital_models.dart';
import 'package:tarazu/features/digital/domain/digital_strings.dart';
import 'package:tarazu/features/digital/presentation/digital_account_screen.dart';
import 'package:tarazu/features/digital/presentation/online_hisab_screen.dart';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('planClientTransfer & computeDigitalTotals', () {
    test('sendToClient decreases account and increases drawer', () {
      final res = planClientTransfer(
        type: DigitalEntryType.sendToClient,
        amount: 2500,
        accountBalance: 10000,
        drawerBalance: 4000,
      );
      expect(res.error, isNull);
      expect(res.accountDelta, -2500);
      expect(res.drawerDelta, 2500);
    });

    test('receiveFromClient increases account and decreases drawer', () {
      final res = planClientTransfer(
        type: DigitalEntryType.receiveFromClient,
        amount: 1500,
        accountBalance: 1000,
        drawerBalance: 4000,
      );
      expect(res.error, isNull);
      expect(res.accountDelta, 1500);
      expect(res.drawerDelta, -1500);
    });

    test('blocks send when account balance is insufficient', () {
      final res = planClientTransfer(
        type: DigitalEntryType.sendToClient,
        amount: 5000,
        accountBalance: 2000,
        drawerBalance: 10000,
      );
      expect(res.error, DigitalStrings.notEnoughInAccount);
    });

    test('blocks receive when drawer cash is insufficient', () {
      final res = planClientTransfer(
        type: DigitalEntryType.receiveFromClient,
        amount: 5000,
        accountBalance: 10000,
        drawerBalance: 1000,
      );
      expect(res.error, DigitalStrings.notEnoughInDrawer);
    });

    test('computeDigitalTotals sums banks, easyload, drawer, and grandTotal', () {
      const accounts = [
        DigitalAccount(
          id: 'bank_easypaisa',
          name: 'Easypaisa',
          category: DigitalCategory.digitalBank,
          balance: 12000,
        ),
        DigitalAccount(
          id: 'bank_jazzcash',
          name: 'JazzCash',
          category: DigitalCategory.digitalBank,
          balance: 8000,
        ),
        DigitalAccount(
          id: 'load_ufone',
          name: 'Ufone',
          category: DigitalCategory.easyLoad,
          balance: 3500,
        ),
      ];
      final totals = computeDigitalTotals(15000, accounts);
      expect(totals.drawerBalance, 15000);
      expect(totals.digitalBanksTotal, 20000);
      expect(totals.easyLoadTotal, 3500);
      expect(totals.allAccountsTotal, 23500);
      expect(totals.grandTotal, 38500);
    });
  });

  group('DigitalRepository', () {
    late FakeFirebaseFirestore db;
    late DigitalRepository repo;

    setUp(() {
      db = FakeFirebaseFirestore();
      repo = DigitalRepository(db);
    });

    test('seedDefaultAccounts creates 4 banks and 4 easyload accounts once', () async {
      repo.seedDefaultAccounts('s1');
      await _settle();

      final accounts = await repo.watchAccounts('s1').first;
      expect(accounts.length, 8);
      expect(
        accounts.where((a) => a.category == DigitalCategory.digitalBank).length,
        4,
      );
      expect(
        accounts.where((a) => a.category == DigitalCategory.easyLoad).length,
        4,
      );

      // Modify balance and re-seed with existingIds -> must preserve balance.
      final ep = accounts.firstWhere((a) => a.id == 'bank_easypaisa');
      repo.adjustAccount(shopId: 's1', uid: 'u1', account: ep, delta: 5000);
      await _settle();

      repo.seedDefaultAccounts(
        's1',
        existingIds: {for (final a in accounts) a.id},
      );
      await _settle();

      final refreshed = await repo.watchAccounts('s1').first;
      expect(
        refreshed.firstWhere((a) => a.id == 'bank_easypaisa').balance,
        5000,
      );
    });

    test('send and receive conserve total money and void reverses both sides', () async {
      repo.seedDefaultAccounts('s1');
      await _settle();

      repo.adjustDrawer(shopId: 's1', uid: 'u1', delta: 20000, note: 'Opening');
      final accounts = await repo.watchAccounts('s1').first;
      final ep = accounts.firstWhere((a) => a.id == 'bank_easypaisa');
      final ufone = accounts.firstWhere((a) => a.id == 'load_ufone');
      repo.adjustAccount(shopId: 's1', uid: 'u1', account: ep, delta: 10000);
      repo.adjustAccount(shopId: 's1', uid: 'u1', account: ufone, delta: 5000);
      await _settle();

      // Send Rs 3000 from Ufone easyload -> Ufone 2000, Drawer 23000
      repo.recordClientTransfer(
        shopId: 's1',
        uid: 'u1',
        account: ufone,
        type: DigitalEntryType.sendToClient,
        amount: 3000,
        note: 'Ali load',
      );
      await _settle();

      expect(await repo.watchDrawerBalance('s1').first, 23000);
      var list = await repo.watchAccounts('s1').first;
      expect(list.firstWhere((a) => a.id == 'load_ufone').balance, 2000);

      // Receive Rs 4000 into Easypaisa -> Easypaisa 14000, Drawer 19000
      repo.recordClientTransfer(
        shopId: 's1',
        uid: 'u1',
        account: ep,
        type: DigitalEntryType.receiveFromClient,
        amount: 4000,
        note: 'Bilal cash out',
      );
      await _settle();

      expect(await repo.watchDrawerBalance('s1').first, 19000);
      list = await repo.watchAccounts('s1').first;
      expect(list.firstWhere((a) => a.id == 'bank_easypaisa').balance, 14000);

      // Total money remains 20000 + 10000 + 5000 = 35000
      final totals = computeDigitalTotals(
        await repo.watchDrawerBalance('s1').first,
        list,
      );
      expect(totals.grandTotal, 35000);

      // Void the Easypaisa receive -> reverses back to Drawer 23000 & Easypaisa 10000
      final epTxs = await repo
          .watchTransactions('s1', accountId: 'bank_easypaisa')
          .first;
      final receiveTx = epTxs.firstWhere(
        (t) => t.type == DigitalEntryType.receiveFromClient,
      );
      repo.voidTransaction('s1', receiveTx);
      await _settle();

      expect(await repo.watchDrawerBalance('s1').first, 23000);
      list = await repo.watchAccounts('s1').first;
      expect(list.firstWhere((a) => a.id == 'bank_easypaisa').balance, 10000);
    });

    test('addCustomAccount creates custom account with optional initial balance', () async {
      repo.addCustomAccount(
        shopId: 's1',
        uid: 'u1',
        name: 'Meezan Bank',
        category: DigitalCategory.digitalBank,
        initialBalance: 15000,
      );
      await _settle();

      final list = await repo.watchAccounts('s1').first;
      expect(list.length, 1);
      expect(list.single.name, 'Meezan Bank');
      expect(list.single.balance, 15000);
      expect(list.single.isDefault, isFalse);

      final txs = await repo.watchTransactions('s1').first;
      expect(txs.length, 1);
      expect(txs.single.type, DigitalEntryType.adjustAccount);
      expect(txs.single.accountDelta, 15000);
    });
  });

  group('Online Hisab widget layout', () {
    const sampleAccounts = [
      DigitalAccount(
        id: 'bank_easypaisa',
        name: 'Easypaisa',
        category: DigitalCategory.digitalBank,
        balance: 12000,
        isDefault: true,
      ),
      DigitalAccount(
        id: 'load_ufone',
        name: 'Ufone',
        category: DigitalCategory.easyLoad,
        balance: 3500,
        isDefault: true,
      ),
    ];

    testWidgets('OnlineHisabScreen renders cleanly at 360dp with AppTheme.light', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            digitalDrawerProvider.overrideWith((ref) => Stream.value(25000)),
            digitalAccountsProvider.overrideWith(
              (ref) => Stream.value(sampleAccounts),
            ),
            digitalTransactionsProvider.overrideWith(
              (ref) => Stream.value(const <DigitalTransaction>[]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OnlineHisabScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(DigitalStrings.cashInDrawer), findsOneWidget);
      expect(find.text('Easypaisa'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Ufone'), 200);
      expect(find.text('Ufone'), findsOneWidget);
    });

    testWidgets(
      'DigitalAccountScreen renders cleanly at 360dp with AppTheme.light',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              digitalDrawerProvider.overrideWith((ref) => Stream.value(25000)),
              digitalAccountsProvider.overrideWith(
                (ref) => Stream.value(sampleAccounts),
              ),
              digitalAccountTransactionsProvider('bank_easypaisa').overrideWith(
                (ref) => Stream.value(const <DigitalTransaction>[]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const DigitalAccountScreen(accountId: 'bank_easypaisa'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Easypaisa'), findsWidgets);
        expect(find.text(DigitalStrings.drawerShort), findsOneWidget);
      },
    );
  });
}
