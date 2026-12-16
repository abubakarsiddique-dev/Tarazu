import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/sync/write_failures.dart';
import '../../inventory/domain/models.dart' show dayKey;
import '../domain/digital_models.dart';
import '../domain/digital_strings.dart';

/// Offline-first repository for Cash in Drawer, Digital Banks, and Easyload.
/// Every transfer or adjustment uses an atomic WriteBatch with FieldValue.increment.
class DigitalRepository {
  DigitalRepository(this._db, {this.onWriteError});

  final FirebaseFirestore _db;
  final WriteErrorHandler? onWriteError;

  DocumentReference<Map<String, dynamic>> _shop(String shopId) =>
      _db.collection('shops').doc(shopId);

  DocumentReference<Map<String, dynamic>> _drawerDoc(String shopId) =>
      _shop(shopId).collection('digitalMeta').doc('drawer');

  void _send(Future<void> write) =>
      sendWrite(write, WriteKind.other, onWriteError);

  // ---------- reads ----------

  Stream<int> watchDrawerBalance(String shopId) {
    return _drawerDoc(shopId).snapshots().map((snap) {
      return (snap.data()?['balance'] as num?)?.toInt() ?? 0;
    });
  }

  Stream<List<DigitalAccount>> watchAccounts(String shopId) {
    return _shop(shopId).collection('digitalAccounts').snapshots().map((snap) {
      final list = snap.docs.map(DigitalAccount.fromDoc).toList()
        ..sort((a, b) {
          if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      return list;
    });
  }

  Stream<List<DigitalTransaction>> watchTransactions(
    String shopId, {
    String? accountId,
  }) {
    Query<Map<String, dynamic>> q = _shop(
      shopId,
    ).collection('digitalTransactions');
    if (accountId != null) {
      q = q.where('accountId', isEqualTo: accountId);
    }
    return q.snapshots(includeMetadataChanges: true).map((snap) {
      final list = snap.docs
          .where((d) => (d.data()['isVoided'] as bool? ?? false) == false)
          .map(DigitalTransaction.fromDoc)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // ---------- setup & custom accounts ----------

  void seedDefaultAccounts(
    String shopId, {
    Set<String> existingIds = const {},
  }) {
    final toCreate = defaultDigitalAccounts
        .where((spec) => !existingIds.contains(spec.id))
        .toList();
    if (toCreate.isEmpty) return;

    final now = Timestamp.now();
    final batch = _db.batch();
    for (final spec in toCreate) {
      batch.set(
        _shop(shopId).collection('digitalAccounts').doc(spec.id),
        {
          'name': spec.name,
          'category': spec.category.name,
          'balance': 0,
          'isDefault': true,
          'createdAt': now,
        },
      );
    }
    _send(batch.commit());
  }

  void addCustomAccount({
    required String shopId,
    required String uid,
    required String name,
    required DigitalCategory category,
    int initialBalance = 0,
  }) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final now = DateTime.now();
    final shop = _shop(shopId);
    final accRef = shop.collection('digitalAccounts').doc();
    final batch = _db.batch()
      ..set(accRef, {
        'name': clean,
        'category': category.name,
        'balance': initialBalance,
        'isDefault': false,
        'createdAt': Timestamp.fromDate(now),
      });

    if (initialBalance > 0) {
      batch.set(shop.collection('digitalTransactions').doc(), {
        'type': DigitalEntryType.adjustAccount.name,
        'accountId': accRef.id,
        'accountName': clean,
        'category': category.name,
        'amount': initialBalance,
        'drawerDelta': 0,
        'accountDelta': initialBalance,
        'note': 'Opening balance',
        'dayKey': dayKey(now),
        'createdAt': Timestamp.fromDate(now),
        'createdBy': uid,
        'isVoided': false,
      });
    }

    _send(batch.commit());
  }

  // ---------- transactions & adjustments ----------

  void recordClientTransfer({
    required String shopId,
    required String uid,
    required DigitalAccount account,
    required DigitalEntryType type,
    required int amount,
    String note = '',
  }) {
    if (amount <= 0) return;
    if (type != DigitalEntryType.sendToClient &&
        type != DigitalEntryType.receiveFromClient) {
      return;
    }
    final drawerDelta =
        type == DigitalEntryType.sendToClient ? amount : -amount;
    final accountDelta =
        type == DigitalEntryType.sendToClient ? -amount : amount;

    final now = DateTime.now();
    final shop = _shop(shopId);

    final batch = _db.batch()
      ..set(shop.collection('digitalTransactions').doc(), {
        'type': type.name,
        'accountId': account.id,
        'accountName': account.name,
        'category': account.category.name,
        'amount': amount,
        'drawerDelta': drawerDelta,
        'accountDelta': accountDelta,
        'note': note.trim(),
        'dayKey': dayKey(now),
        'createdAt': Timestamp.fromDate(now),
        'createdBy': uid,
        'isVoided': false,
      })
      ..set(
        _drawerDoc(shopId),
        {'balance': FieldValue.increment(drawerDelta)},
        SetOptions(merge: true),
      )
      ..set(
        shop.collection('digitalAccounts').doc(account.id),
        {'balance': FieldValue.increment(accountDelta)},
        SetOptions(merge: true),
      );

    _send(batch.commit());
  }

  void adjustDrawer({
    required String shopId,
    required String uid,
    required int delta,
    String note = '',
  }) {
    if (delta == 0) return;
    final now = DateTime.now();
    final shop = _shop(shopId);

    final batch = _db.batch()
      ..set(shop.collection('digitalTransactions').doc(), {
        'type': DigitalEntryType.adjustDrawer.name,
        'accountId': '',
        'accountName': DigitalStrings.drawerShort,
        'category': '',
        'amount': delta.abs(),
        'drawerDelta': delta,
        'accountDelta': 0,
        'note': note.trim(),
        'dayKey': dayKey(now),
        'createdAt': Timestamp.fromDate(now),
        'createdBy': uid,
        'isVoided': false,
      })
      ..set(
        _drawerDoc(shopId),
        {'balance': FieldValue.increment(delta)},
        SetOptions(merge: true),
      );

    _send(batch.commit());
  }

  void adjustAccount({
    required String shopId,
    required String uid,
    required DigitalAccount account,
    required int delta,
    String note = '',
  }) {
    if (delta == 0) return;
    final now = DateTime.now();
    final shop = _shop(shopId);

    final batch = _db.batch()
      ..set(shop.collection('digitalTransactions').doc(), {
        'type': DigitalEntryType.adjustAccount.name,
        'accountId': account.id,
        'accountName': account.name,
        'category': account.category.name,
        'amount': delta.abs(),
        'drawerDelta': 0,
        'accountDelta': delta,
        'note': note.trim(),
        'dayKey': dayKey(now),
        'createdAt': Timestamp.fromDate(now),
        'createdBy': uid,
        'isVoided': false,
      })
      ..set(
        shop.collection('digitalAccounts').doc(account.id),
        {'balance': FieldValue.increment(delta)},
        SetOptions(merge: true),
      );

    _send(batch.commit());
  }

  /// Marks the transaction voided (audit trail kept) and reverses both
  /// Drawer cash and Account balance atomically.
  void voidTransaction(String shopId, DigitalTransaction tx) {
    final shop = _shop(shopId);
    final batch = _db.batch()
      ..update(shop.collection('digitalTransactions').doc(tx.id), {
        'isVoided': true,
        'voidedAt': Timestamp.now(),
      });

    if (tx.drawerDelta != 0) {
      batch.set(
        _drawerDoc(shopId),
        {'balance': FieldValue.increment(-tx.drawerDelta)},
        SetOptions(merge: true),
      );
    }
    if (tx.accountDelta != 0 && tx.accountId.isNotEmpty) {
      batch.set(
        shop.collection('digitalAccounts').doc(tx.accountId),
        {'balance': FieldValue.increment(-tx.accountDelta)},
        SetOptions(merge: true),
      );
    }

    _send(batch.commit());
  }
}
