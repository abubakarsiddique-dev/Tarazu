import 'package:cloud_firestore/cloud_firestore.dart';

import 'digital_strings.dart';

enum DigitalCategory {
  digitalBank,
  easyLoad;

  String get label => switch (this) {
        DigitalCategory.digitalBank => DigitalStrings.digitalBanks,
        DigitalCategory.easyLoad => DigitalStrings.easyLoad,
      };

  static DigitalCategory fromString(String? value) =>
      value == 'easyLoad' ? DigitalCategory.easyLoad : DigitalCategory.digitalBank;
}

enum DigitalEntryType {
  /// Shopkeeper sends digital money / easyload to a client ->
  /// Account decreases (-amount), Shop Drawer cash increases (+amount).
  sendToClient,

  /// Client sends digital money to shopkeeper's account ->
  /// Account increases (+amount), Shop Drawer cash decreases (-amount).
  receiveFromClient,

  /// Manual adjustment to the physical Shop Drawer alone (opening cash, deposit, expense).
  adjustDrawer,

  /// Manual adjustment to a specific digital account alone (opening balance, bank deposit).
  adjustAccount;

  static DigitalEntryType fromString(String? value) =>
      DigitalEntryType.values.firstWhere(
        (e) => e.name == value,
        orElse: () => DigitalEntryType.sendToClient,
      );
}

class DigitalAccount {
  const DigitalAccount({
    required this.id,
    required this.name,
    required this.category,
    required this.balance,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final DigitalCategory category;
  final int balance;
  final bool isDefault;

  factory DigitalAccount.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final m = doc.data();
    return DigitalAccount(
      id: doc.id,
      name: m['name'] as String? ?? '',
      category: DigitalCategory.fromString(m['category'] as String?),
      balance: (m['balance'] as num?)?.toInt() ?? 0,
      isDefault: m['isDefault'] as bool? ?? false,
    );
  }
}

class DigitalTransaction {
  const DigitalTransaction({
    required this.id,
    required this.type,
    required this.accountId,
    required this.accountName,
    required this.category,
    required this.amount,
    required this.drawerDelta,
    required this.accountDelta,
    required this.note,
    required this.dayKey,
    required this.createdAt,
    required this.createdBy,
    this.pendingSync = false,
  });

  final String id;
  final DigitalEntryType type;
  final String accountId;
  final String accountName;
  final DigitalCategory? category;
  final int amount;
  final int drawerDelta;
  final int accountDelta;
  final String note;
  final String dayKey;
  final DateTime createdAt;
  final String createdBy;
  final bool pendingSync;

  factory DigitalTransaction.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final m = doc.data();
    final catStr = m['category'] as String?;
    return DigitalTransaction(
      id: doc.id,
      type: DigitalEntryType.fromString(m['type'] as String?),
      accountId: m['accountId'] as String? ?? '',
      accountName: m['accountName'] as String? ?? '',
      category: (catStr == null || catStr.isEmpty)
          ? null
          : DigitalCategory.fromString(catStr),
      amount: (m['amount'] as num?)?.toInt() ?? 0,
      drawerDelta: (m['drawerDelta'] as num?)?.toInt() ?? 0,
      accountDelta: (m['accountDelta'] as num?)?.toInt() ?? 0,
      note: m['note'] as String? ?? '',
      dayKey: m['dayKey'] as String? ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: m['createdBy'] as String? ?? '',
      pendingSync: doc.metadata.hasPendingWrites,
    );
  }
}

typedef DefaultAccountSpec = ({
  String id,
  String name,
  DigitalCategory category,
});

const List<DefaultAccountSpec> defaultDigitalAccounts = [
  (id: 'bank_easypaisa', name: 'Easypaisa', category: DigitalCategory.digitalBank),
  (id: 'bank_jazzcash', name: 'JazzCash', category: DigitalCategory.digitalBank),
  (id: 'bank_nayapay', name: 'NayaPay', category: DigitalCategory.digitalBank),
  (id: 'bank_sadapay', name: 'SadaPay', category: DigitalCategory.digitalBank),
  (id: 'load_ufone', name: 'Ufone', category: DigitalCategory.easyLoad),
  (id: 'load_zong', name: 'Zong', category: DigitalCategory.easyLoad),
  (id: 'load_telenor', name: 'Telenor', category: DigitalCategory.easyLoad),
  (id: 'load_jazz', name: 'Jazz', category: DigitalCategory.easyLoad),
];

class DigitalTotals {
  const DigitalTotals({
    required this.drawerBalance,
    required this.digitalBanksTotal,
    required this.easyLoadTotal,
  });

  final int drawerBalance;
  final int digitalBanksTotal;
  final int easyLoadTotal;

  int get allAccountsTotal => digitalBanksTotal + easyLoadTotal;
  int get grandTotal => drawerBalance + allAccountsTotal;
}

DigitalTotals computeDigitalTotals(
  int drawerBalance,
  List<DigitalAccount> accounts,
) {
  var banks = 0;
  var loads = 0;
  for (final a in accounts) {
    if (a.category == DigitalCategory.digitalBank) {
      banks += a.balance;
    } else {
      loads += a.balance;
    }
  }
  return DigitalTotals(
    drawerBalance: drawerBalance,
    digitalBanksTotal: banks,
    easyLoadTotal: loads,
  );
}

/// Computes the exact (drawerDelta, accountDelta) for a customer Send/Receive.
/// Returns an error string if the entry would make either balance negative.
({int drawerDelta, int accountDelta, String? error}) planClientTransfer({
  required DigitalEntryType type,
  required int amount,
  required int accountBalance,
  required int drawerBalance,
}) {
  if (amount <= 0) {
    return (drawerDelta: 0, accountDelta: 0, error: DigitalStrings.invalidAmount);
  }
  if (type == DigitalEntryType.sendToClient) {
    if (amount > accountBalance) {
      return (
        drawerDelta: 0,
        accountDelta: 0,
        error: DigitalStrings.notEnoughInAccount,
      );
    }
    return (drawerDelta: amount, accountDelta: -amount, error: null);
  }
  if (type == DigitalEntryType.receiveFromClient) {
    if (amount > drawerBalance) {
      return (
        drawerDelta: 0,
        accountDelta: 0,
        error: DigitalStrings.notEnoughInDrawer,
      );
    }
    return (drawerDelta: -amount, accountDelta: amount, error: null);
  }
  return (drawerDelta: 0, accountDelta: 0, error: DigitalStrings.invalidAmount);
}
