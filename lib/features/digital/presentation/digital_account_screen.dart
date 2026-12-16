import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/stat_tile.dart';
import '../application/digital_providers.dart';
import '../domain/digital_models.dart';
import '../domain/digital_strings.dart';
import 'digital_dialogs.dart';

/// Account detail screen (e.g. Easypaisa, NayaPay, Ufone, Telenor, etc.):
/// Displays BOTH the shared Shop Cash in Drawer and this account's balance,
/// with Send to Client (Account -, Drawer +) and Receive from Client
/// (Account +, Drawer -) actions plus per-account transaction history.
class DigitalAccountScreen extends ConsumerWidget {
  const DigitalAccountScreen({super.key, required this.accountId});

  final String accountId;

  Future<void> _transfer(
    BuildContext context,
    WidgetRef ref, {
    required DigitalAccount account,
    required int drawerBalance,
    required DigitalEntryType type,
  }) async {
    final res = await showClientTransferDialog(
      context,
      account: account,
      drawerBalance: drawerBalance,
      type: type,
    );
    if (res == null) return;
    ref.read(digitalActionsProvider).recordClientTransfer(
          account: account,
          type: type,
          amount: res.amount,
          note: res.note,
        );
  }

  Future<void> _adjustAccount(
    BuildContext context,
    WidgetRef ref,
    DigitalAccount account,
  ) async {
    final res = await showAdjustBalanceDialog(
      context,
      title: '${DigitalStrings.adjustBalance}: ${account.name}',
      currentBalance: account.balance,
      addLabel: DigitalStrings.addMoney,
      removeLabel: DigitalStrings.removeMoney,
      notEnoughError: DigitalStrings.notEnoughInAccount,
    );
    if (res == null) return;
    ref.read(digitalActionsProvider).adjustAccount(
          account: account,
          delta: res.delta,
          note: res.note,
        );
  }

  Future<void> _adjustDrawer(
    BuildContext context,
    WidgetRef ref,
    int drawerBalance,
  ) async {
    final res = await showAdjustBalanceDialog(
      context,
      title: DigitalStrings.cashInDrawer,
      currentBalance: drawerBalance,
      addLabel: DigitalStrings.addCash,
      removeLabel: DigitalStrings.removeCash,
      notEnoughError: DigitalStrings.notEnoughInDrawer,
    );
    if (res == null) return;
    ref.read(digitalActionsProvider).adjustDrawer(
          delta: res.delta,
          note: res.note,
        );
  }

  Future<void> _voidTx(
    BuildContext context,
    WidgetRef ref,
    DigitalTransaction tx,
  ) async {
    final ok = await showVoidDigitalTxDialog(context, tx);
    if (ok) ref.read(digitalActionsProvider).voidTransaction(tx);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final accountsAsync = ref.watch(digitalAccountsProvider);
    final drawerAsync = ref.watch(digitalDrawerProvider);
    final txAsync = ref.watch(digitalAccountTransactionsProvider(accountId));

    if (accountsAsync.isLoading && !accountsAsync.hasValue) {
      return Scaffold(
        appBar: AppBar(title: const Text(DigitalStrings.title)),
        body: const LoadingState(),
      );
    }
    if (accountsAsync.hasError && !accountsAsync.hasValue) {
      return Scaffold(
        appBar: AppBar(title: const Text(DigitalStrings.title)),
        body: const ErrorState(),
      );
    }

    final account = (accountsAsync.value ?? const <DigitalAccount>[])
        .where((a) => a.id == accountId)
        .firstOrNull;
    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(DigitalStrings.title)),
        body: const EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          message: DigitalStrings.noEntriesYet,
        ),
      );
    }

    final drawerBalance = drawerAsync.value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          IconButton(
            tooltip: DigitalStrings.adjustBalance,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _adjustAccount(context, ref, account),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // 1. Two Side-by-Side Balance Cards: Account Balance + Shop Drawer Cash
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatTile(
                    label: account.name,
                    icon: account.category == DigitalCategory.digitalBank
                        ? Icons.account_balance_outlined
                        : Icons.sim_card_outlined,
                    value: formatRs(account.balance),
                    subtitle: DigitalStrings.adjustBalance,
                    variant: StatTileVariant.primary,
                    isHero: false,
                    onTap: () => _adjustAccount(context, ref, account),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatTile(
                    label: DigitalStrings.drawerShort,
                    icon: Icons.point_of_sale_outlined,
                    value: formatRs(drawerBalance),
                    subtitle: DigitalStrings.adjustCash,
                    variant: StatTileVariant.secondary,
                    isHero: false,
                    onTap: () => _adjustDrawer(context, ref, drawerBalance),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // 2. Primary Client Swap Actions
          PrimaryButton(
            label: '${DigitalStrings.sendToClient} (${account.name} −  |  Drawer +)',
            icon: Icons.arrow_upward_rounded,
            onPressed: () => _transfer(
              context,
              ref,
              account: account,
              drawerBalance: drawerBalance,
              type: DigitalEntryType.sendToClient,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label:
                '${DigitalStrings.receiveFromClient} (${account.name} +  |  Drawer −)',
            icon: Icons.arrow_downward_rounded,
            onPressed: () => _transfer(
              context,
              ref,
              account: account,
              drawerBalance: drawerBalance,
              type: DigitalEntryType.receiveFromClient,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // 3. Per-Account Transaction History
          Text(
            DigitalStrings.accountEntries,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          txAsync.when(
            loading: () => const LoadingState(compact: true),
            error: (_, _) => const ErrorState(compact: true),
            data: (list) {
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  message: DigitalStrings.noEntriesYet,
                  compact: true,
                );
              }
              return Column(
                children: [
                  for (final tx in list)
                    DigitalTransactionCard(
                      tx: tx,
                      onVoid: () => _voidTx(context, ref, tx),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
