import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/responsive_size.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/stat_tile.dart';
import '../application/digital_providers.dart';
import '../domain/digital_models.dart';
import '../domain/digital_strings.dart';
import 'digital_dialogs.dart';

/// Main Online Hisab screen:
///  1. Grand Total (Cash in Drawer + Digital Banks + Easyload)
///  2. Physical Cash in Shop Drawer (Galla) with Adjust button
///  3. Digital Banks (Easypaisa, JazzCash, NayaPay, SadaPay + custom)
///  4. Easyload Networks (Ufone, Zong, Telenor, Jazz + custom)
///  5. Recent entries with Void/Cancel reversal
class OnlineHisabScreen extends ConsumerStatefulWidget {
  const OnlineHisabScreen({super.key});

  @override
  ConsumerState<OnlineHisabScreen> createState() => _OnlineHisabScreenState();
}

class _OnlineHisabScreenState extends ConsumerState<OnlineHisabScreen> {
  bool _seededOnce = false;

  Future<void> _adjustDrawer(int drawerBalance) async {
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

  Future<void> _addCustomAccount(
    DigitalCategory category,
    List<DigitalAccount> existing,
  ) async {
    final res = await showAddCustomAccountDialog(
      context,
      category: category,
      existingAccounts: existing,
    );
    if (res == null) return;
    ref.read(digitalActionsProvider).addCustomAccount(
          name: res.name,
          category: category,
          initialBalance: res.initialBalance,
        );
  }

  Future<void> _voidTx(DigitalTransaction tx) async {
    final ok = await showVoidDigitalTxDialog(context, tx);
    if (ok) ref.read(digitalActionsProvider).voidTransaction(tx);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final drawerAsync = ref.watch(digitalDrawerProvider);
    final accountsAsync = ref.watch(digitalAccountsProvider);
    final txAsync = ref.watch(digitalTransactionsProvider);

    // Seed default banks & easyload networks automatically on first visit.
    final accounts = accountsAsync.value ?? const <DigitalAccount>[];
    if (accountsAsync.hasValue && accounts.isEmpty && !_seededOnce) {
      _seededOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(digitalActionsProvider).seedDefaultAccounts(
              existingIds: {for (final a in accounts) a.id},
            );
      });
    }

    if ((accountsAsync.isLoading && !accountsAsync.hasValue) ||
        (drawerAsync.isLoading && !drawerAsync.hasValue)) {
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

    final drawerBalance = drawerAsync.value ?? 0;
    final totals = computeDigitalTotals(drawerBalance, accounts);
    final bankAccounts = accounts
        .where((a) => a.category == DigitalCategory.digitalBank)
        .toList();
    final loadAccounts = accounts
        .where((a) => a.category == DigitalCategory.easyLoad)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text(DigitalStrings.title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // 1. Grand Total (Drawer + All Digital Accounts)
          StatTile(
            label: DigitalStrings.grandTotal,
            icon: Icons.account_balance_outlined,
            value: formatRs(totals.grandTotal),
            subtitle:
                '${DigitalStrings.drawerShort}: ${formatRs(totals.drawerBalance)}  •  '
                'Online: ${formatRs(totals.allAccountsTotal)}',
          ),
          const SizedBox(height: AppSpacing.md),

          // 2. Physical Shop Cash in Drawer (Galla)
          AppCard(
            backgroundColor: AppColors.secondaryContainer,
            borderColor: AppColors.secondary.withValues(alpha: 0.35),
            onTap: () => _adjustDrawer(drawerBalance),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44.adaptSize,
                      height: 44.adaptSize,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(
                          AppRadius.sm.adaptSize,
                        ),
                      ),
                      child: Icon(
                        Icons.point_of_sale_outlined,
                        size: 22.adaptSize,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DigitalStrings.cashInDrawer,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: AppColors.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatRs(drawerBalance),
                              style: AppTextStyles.statNumber.copyWith(
                                color: AppColors.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryButton(
                  label: DigitalStrings.adjustCash,
                  icon: Icons.tune_rounded,
                  onPressed: () => _adjustDrawer(drawerBalance),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // 3. Digital Banks Section
          _SectionHeader(
            title: DigitalStrings.digitalBanks,
            total: totals.digitalBanksTotal,
            onAdd: () =>
                _addCustomAccount(DigitalCategory.digitalBank, accounts),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (bankAccounts.isEmpty)
            const EmptyState(
              icon: Icons.account_balance_outlined,
              message: DigitalStrings.setupDefaults,
              compact: true,
            )
          else
            _AccountGrid(
              accounts: bankAccounts,
              icon: Icons.account_balance_wallet_outlined,
              onTap: (a) => context.push(
                '${Routes.digitalAccount}?id=${Uri.encodeComponent(a.id)}',
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // 4. Easyload Section
          _SectionHeader(
            title: DigitalStrings.easyLoad,
            total: totals.easyLoadTotal,
            onAdd: () => _addCustomAccount(DigitalCategory.easyLoad, accounts),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (loadAccounts.isEmpty)
            const EmptyState(
              icon: Icons.sim_card_outlined,
              message: DigitalStrings.setupDefaults,
              compact: true,
            )
          else
            _AccountGrid(
              accounts: loadAccounts,
              icon: Icons.sim_card_outlined,
              onTap: (a) => context.push(
                '${Routes.digitalAccount}?id=${Uri.encodeComponent(a.id)}',
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // 5. Recent Entries Across All Accounts & Drawer
          Text(
            DigitalStrings.recentEntries,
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
                  for (final tx in list.take(25))
                    DigitalTransactionCard(
                      tx: tx,
                      onVoid: () => _voidTx(tx),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.total,
    required this.onAdd,
  });

  final String title;
  final int total;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              Text(
                formatRs(total),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text(DigitalStrings.addAccount),
        ),
      ],
    );
  }
}

class _AccountGrid extends StatelessWidget {
  const _AccountGrid({
    required this.accounts,
    required this.icon,
    required this.onTap,
  });

  final List<DigitalAccount> accounts;
  final IconData icon;
  final void Function(DigitalAccount account) onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (var i = 0; i < accounts.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _AccountTile(
                      account: accounts[i],
                      icon: icon,
                      theme: theme,
                      onTap: () => onTap(accounts[i]),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: i + 1 < accounts.length
                        ? _AccountTile(
                            account: accounts[i + 1],
                            icon: icon,
                            theme: theme,
                            onTap: () => onTap(accounts[i + 1]),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.account,
    required this.icon,
    required this.theme,
    required this.onTap,
  });

  final DigitalAccount account;
  final IconData icon;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(AppSpacing.md.w),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 20.adaptSize, color: AppColors.primary),
              SizedBox(width: (AppSpacing.xs + 2).w),
              Expanded(
                child: Text(
                  account.name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18.adaptSize,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRs(account.balance),
              style: AppTextStyles.cardAmount.copyWith(
                color: account.balance > 0
                    ? AppColors.primary
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
