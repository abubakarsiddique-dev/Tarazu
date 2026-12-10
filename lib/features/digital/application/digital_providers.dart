import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/write_failures.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/domain/app_user.dart';
import '../../inventory/application/inventory_providers.dart' show shopIdProvider;
import '../data/digital_repository.dart';
import '../domain/digital_models.dart';

final digitalRepositoryProvider = Provider<DigitalRepository>(
  (ref) => DigitalRepository(
    ref.watch(firestoreProvider),
    onWriteError: ref.read(writeFailureProvider.notifier).report,
  ),
);

bool _isOwner(Ref ref) =>
    ref.watch(userProfileProvider).value?.role == UserRole.owner;

final digitalDrawerProvider = StreamProvider<int>((ref) {
  final shopId = ref.watch(shopIdProvider);
  if (shopId == null || !_isOwner(ref)) return Stream.value(0);
  return ref.watch(digitalRepositoryProvider).watchDrawerBalance(shopId);
});

final digitalAccountsProvider = StreamProvider<List<DigitalAccount>>((ref) {
  final shopId = ref.watch(shopIdProvider);
  if (shopId == null || !_isOwner(ref)) {
    return Stream.value(const <DigitalAccount>[]);
  }
  return ref.watch(digitalRepositoryProvider).watchAccounts(shopId);
});

final digitalTransactionsProvider = StreamProvider<List<DigitalTransaction>>((
  ref,
) {
  final shopId = ref.watch(shopIdProvider);
  if (shopId == null || !_isOwner(ref)) {
    return Stream.value(const <DigitalTransaction>[]);
  }
  return ref.watch(digitalRepositoryProvider).watchTransactions(shopId);
});

final digitalAccountTransactionsProvider =
    StreamProvider.family<List<DigitalTransaction>, String>((ref, accountId) {
      final shopId = ref.watch(shopIdProvider);
      if (shopId == null || !_isOwner(ref)) {
        return Stream.value(const <DigitalTransaction>[]);
      }
      return ref
          .watch(digitalRepositoryProvider)
          .watchTransactions(shopId, accountId: accountId);
    });

class DigitalActions {
  DigitalActions(this._ref);

  final Ref _ref;

  DigitalRepository get _repo => _ref.read(digitalRepositoryProvider);

  String get _shopId {
    final id = _ref.read(shopIdProvider);
    if (id == null) throw StateError('No shop for the current user');
    return id;
  }

  String get _uid => _ref.read(firebaseAuthProvider).currentUser!.uid;

  void seedDefaultAccounts({Set<String> existingIds = const {}}) =>
      _repo.seedDefaultAccounts(_shopId, existingIds: existingIds);

  void addCustomAccount({
    required String name,
    required DigitalCategory category,
    int initialBalance = 0,
  }) => _repo.addCustomAccount(
    shopId: _shopId,
    uid: _uid,
    name: name,
    category: category,
    initialBalance: initialBalance,
  );

  void recordClientTransfer({
    required DigitalAccount account,
    required DigitalEntryType type,
    required int amount,
    String note = '',
  }) => _repo.recordClientTransfer(
    shopId: _shopId,
    uid: _uid,
    account: account,
    type: type,
    amount: amount,
    note: note,
  );

  void adjustDrawer({required int delta, String note = ''}) =>
      _repo.adjustDrawer(shopId: _shopId, uid: _uid, delta: delta, note: note);

  void adjustAccount({
    required DigitalAccount account,
    required int delta,
    String note = '',
  }) => _repo.adjustAccount(
    shopId: _shopId,
    uid: _uid,
    account: account,
    delta: delta,
    note: note,
  );

  void voidTransaction(DigitalTransaction tx) =>
      _repo.voidTransaction(_shopId, tx);
}

final digitalActionsProvider = Provider<DigitalActions>(
  (ref) => DigitalActions(ref),
);
