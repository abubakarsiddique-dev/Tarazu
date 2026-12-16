import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/responsive_size.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/sync_status_chip.dart';
import '../domain/digital_models.dart';
import '../domain/digital_strings.dart';

/// Dialog to record a customer Send or Receive on a digital bank / easyload
/// account, updating both that account and the Shop Drawer Cash atomically.
Future<({int amount, String note})?> showClientTransferDialog(
  BuildContext context, {
  required DigitalAccount account,
  required int drawerBalance,
  required DigitalEntryType type,
}) {
  return showDialog<({int amount, String note})>(
    context: context,
    builder: (_) => _ClientTransferDialog(
      account: account,
      drawerBalance: drawerBalance,
      type: type,
    ),
  );
}

class _ClientTransferDialog extends StatefulWidget {
  const _ClientTransferDialog({
    required this.account,
    required this.drawerBalance,
    required this.type,
  });

  final DigitalAccount account;
  final int drawerBalance;
  final DigitalEntryType type;

  @override
  State<_ClientTransferDialog> createState() => _ClientTransferDialogState();
}

class _ClientTransferDialogState extends State<_ClientTransferDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _parsedAmount => parsePositiveInt(_amount.text);

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amt = _parsedAmount;
    if (amt == null) return;
    Navigator.of(context).pop((amount: amt, note: _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSend = widget.type == DigitalEntryType.sendToClient;
    final amt = _parsedAmount;
    final plan = amt == null
        ? null
        : planClientTransfer(
            type: widget.type,
            amount: amt,
            accountBalance: widget.account.balance,
            drawerBalance: widget.drawerBalance,
          );
    final hasBalanceError = plan?.error != null;
    final newAccount = amt == null
        ? null
        : widget.account.balance + (isSend ? -amt : amt);
    final newDrawer = amt == null
        ? null
        : widget.drawerBalance + (isSend ? amt : -amt);

    return AlertDialog(
      title: Text(
        isSend
            ? '${DigitalStrings.sendToClient} (${widget.account.name})'
            : '${DigitalStrings.receiveFromClient} (${widget.account.name})',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isSend ? DigitalStrings.sendHint : DigitalStrings.receiveHint,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: hasBalanceError
                      ? AppColors.errorContainer
                      : AppColors.secondaryContainer,
                  borderRadius: AppRadius.brSm,
                  border: Border.all(
                    color: hasBalanceError
                        ? AppColors.error
                        : AppColors.secondary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    _PreviewRow(
                      label: widget.account.name,
                      current: widget.account.balance,
                      next: newAccount,
                      isError: isSend && hasBalanceError,
                    ),
                    const Divider(height: AppSpacing.md),
                    _PreviewRow(
                      label: DigitalStrings.drawerShort,
                      current: widget.drawerBalance,
                      next: newDrawer,
                      isError: !isSend && hasBalanceError,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _amount,
                autofocus: true,
                keyboardType: TextInputType.number,
                style: AppTextStyles.statNumber,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: DigitalStrings.amountRs,
                  prefixText: 'Rs ',
                ),
                validator: (v) {
                  final n = parsePositiveInt(v);
                  if (n == null || n <= 0 || n > 100000000) {
                    return DigitalStrings.invalidAmount;
                  }
                  return planClientTransfer(
                    type: widget.type,
                    amount: n,
                    accountBalance: widget.account.balance,
                    drawerBalance: widget.drawerBalance,
                  ).error;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _note,
                maxLength: 200,
                textCapitalization: TextCapitalization.words,
                onSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: DigitalStrings.noteOptional,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(DigitalStrings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: (amt == null || hasBalanceError) ? null : _save,
          child: const Text(DigitalStrings.save),
        ),
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.current,
    required this.next,
    required this.isError,
  });

  final String label;
  final int current;
  final int? next;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: isError
                  ? AppColors.onErrorContainer
                  : AppColors.onSecondaryContainer,
            ),
          ),
        ),
        Text(
          next == null
              ? formatRs(current)
              : '${formatRs(current)} → ${formatRs(next!)}',
          style: AppTextStyles.cardAmount.copyWith(
            fontSize: 15,
            color: isError || (next != null && next! < 0)
                ? AppColors.error
                : AppColors.onSecondaryContainer,
          ),
        ),
      ],
    );
  }
}

/// Dialog to add or withdraw cash in the Shop Drawer or in a Digital Account
/// directly (for opening balance, bank deposit, or personal withdrawal).
Future<({int delta, String note})?> showAdjustBalanceDialog(
  BuildContext context, {
  required String title,
  required int currentBalance,
  required String addLabel,
  required String removeLabel,
  required String notEnoughError,
}) {
  return showDialog<({int delta, String note})>(
    context: context,
    builder: (_) => _AdjustBalanceDialog(
      title: title,
      currentBalance: currentBalance,
      addLabel: addLabel,
      removeLabel: removeLabel,
      notEnoughError: notEnoughError,
    ),
  );
}

class _AdjustBalanceDialog extends StatefulWidget {
  const _AdjustBalanceDialog({
    required this.title,
    required this.currentBalance,
    required this.addLabel,
    required this.removeLabel,
    required this.notEnoughError,
  });

  final String title;
  final int currentBalance;
  final String addLabel;
  final String removeLabel;
  final String notEnoughError;

  @override
  State<_AdjustBalanceDialog> createState() => _AdjustBalanceDialogState();
}

class _AdjustBalanceDialogState extends State<_AdjustBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _add = true;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _parsedAmount => parsePositiveInt(_amount.text);

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amt = _parsedAmount;
    if (amt == null) return;
    Navigator.of(context).pop((
      delta: _add ? amt : -amt,
      note: _note.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final amt = _parsedAmount;
    final notEnough = !_add && amt != null && amt > widget.currentBalance;
    final nextBalance = amt == null
        ? null
        : widget.currentBalance + (_add ? amt : -amt);

    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: notEnough
                      ? AppColors.errorContainer
                      : AppColors.secondaryContainer,
                  borderRadius: AppRadius.brSm,
                  border: Border.all(
                    color: notEnough
                        ? AppColors.error
                        : AppColors.secondary.withValues(alpha: 0.3),
                  ),
                ),
                child: _PreviewRow(
                  label: widget.title,
                  current: widget.currentBalance,
                  next: nextBalance,
                  isError: notEnough,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(widget.addLabel)),
                  ButtonSegment(value: false, label: Text(widget.removeLabel)),
                ],
                selected: {_add},
                onSelectionChanged: (s) {
                  setState(() => _add = s.first);
                  _formKey.currentState?.validate();
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _amount,
                autofocus: true,
                keyboardType: TextInputType.number,
                style: AppTextStyles.statNumber,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: DigitalStrings.amountRs,
                  prefixText: 'Rs ',
                ),
                validator: (v) {
                  final n = parsePositiveInt(v);
                  if (n == null || n <= 0 || n > 100000000) {
                    return DigitalStrings.invalidAmount;
                  }
                  if (!_add && n > widget.currentBalance) {
                    return widget.notEnoughError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _note,
                maxLength: 200,
                onSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: DigitalStrings.noteOptional,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(DigitalStrings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: (amt == null || notEnough) ? null : _save,
          child: const Text(DigitalStrings.save),
        ),
      ],
    );
  }
}

/// Dialog to add a custom Digital Bank or Easyload account.
Future<({String name, int initialBalance})?> showAddCustomAccountDialog(
  BuildContext context, {
  required DigitalCategory category,
  required List<DigitalAccount> existingAccounts,
}) {
  return showDialog<({String name, int initialBalance})>(
    context: context,
    builder: (_) => _AddCustomAccountDialog(
      category: category,
      existingAccounts: existingAccounts,
    ),
  );
}

class _AddCustomAccountDialog extends StatefulWidget {
  const _AddCustomAccountDialog({
    required this.category,
    required this.existingAccounts,
  });

  final DigitalCategory category;
  final List<DigitalAccount> existingAccounts;

  @override
  State<_AddCustomAccountDialog> createState() =>
      _AddCustomAccountDialogState();
}

class _AddCustomAccountDialogState extends State<_AddCustomAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _balance = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final balText = _balance.text.trim();
    final initial = balText.isEmpty ? 0 : (parsePositiveInt(balText) ?? 0);
    Navigator.of(context).pop((name: _name.text.trim(), initialBalance: initial));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.category == DigitalCategory.digitalBank
            ? DigitalStrings.addBankAccount
            : DigitalStrings.addLoadAccount,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: DigitalStrings.accountName,
                ),
                validator: (v) {
                  final clean = (v ?? '').trim();
                  if (clean.isEmpty) return DigitalStrings.nameRequired;
                  final dup = widget.existingAccounts.any(
                    (a) =>
                        a.category == widget.category &&
                        a.name.toLowerCase() == clean.toLowerCase(),
                  );
                  if (dup) return DigitalStrings.duplicateAccount;
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _balance,
                keyboardType: TextInputType.number,
                onFieldSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: DigitalStrings.initialBalance,
                  prefixText: 'Rs ',
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return null;
                  if (s == '0') return null;
                  final n = parsePositiveInt(s);
                  if (n == null || n > 100000000) {
                    return DigitalStrings.invalidAmount;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(DigitalStrings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: _save,
          child: const Text(DigitalStrings.save),
        ),
      ],
    );
  }
}

Future<bool> showVoidDigitalTxDialog(
  BuildContext context,
  DigitalTransaction tx,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(DigitalStrings.voidEntryTitle),
      content: Text(
        '${DigitalStrings.voidEntryBody}\n\n${tx.accountName}: ${formatRs(tx.amount)}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text(DigitalStrings.keep),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.onError,
            minimumSize: const Size(96, 44),
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text(DigitalStrings.yesVoid),
        ),
      ],
    ),
  );
  return ok == true;
}

class DigitalTransactionCard extends StatelessWidget {
  const DigitalTransactionCard({
    super.key,
    required this.tx,
    required this.onVoid,
    this.showDayKey = true,
  });

  final DigitalTransaction tx;
  final VoidCallback onVoid;
  final bool showDayKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (IconData icon, Color accent, String titleText) = switch (tx.type) {
      DigitalEntryType.sendToClient => (
          Icons.arrow_upward_rounded,
          AppColors.primary,
          '${DigitalStrings.sendToClient} • ${tx.accountName}',
        ),
      DigitalEntryType.receiveFromClient => (
          Icons.arrow_downward_rounded,
          AppColors.munshiAccent,
          '${DigitalStrings.receiveFromClient} • ${tx.accountName}',
        ),
      DigitalEntryType.adjustDrawer => (
          Icons.point_of_sale_outlined,
          AppColors.secondary,
          tx.drawerDelta >= 0
              ? '${DigitalStrings.drawerShort} (+)'
              : '${DigitalStrings.drawerShort} (-)',
        ),
      DigitalEntryType.adjustAccount => (
          Icons.account_balance_wallet_outlined,
          AppColors.secondary,
          tx.accountDelta >= 0
              ? '${tx.accountName} (+)'
              : '${tx.accountName} (-)',
        ),
    };

    final timeStr = showDayKey
        ? '${tx.dayKey} ${formatTime(tx.createdAt)}'
        : formatTime(tx.createdAt);

    final effectParts = <String>[
      if (tx.drawerDelta != 0)
        'Drawer ${tx.drawerDelta > 0 ? '+' : '-'}${formatRs(tx.drawerDelta.abs())}',
      if (tx.accountDelta != 0)
        '${tx.accountName} ${tx.accountDelta > 0 ? '+' : '-'}${formatRs(tx.accountDelta.abs())}',
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Container(
          width: 40.adaptSize,
          height: 40.adaptSize,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.sm.adaptSize),
          ),
          child: Icon(icon, size: 22.adaptSize, color: accent),
        ),
        title: Text(titleText),
        subtitle: Text(
          [
            ...effectParts,
            timeStr,
            if (tx.note.trim().isNotEmpty) tx.note.trim(),
          ].join('  •  '),
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SyncStatusChip(pendingSync: tx.pendingSync, compact: true),
            const SizedBox(width: AppSpacing.xs),
            Text(
              formatRs(tx.amount),
              style: AppTextStyles.cardAmount,
            ),
            IconButton(
              tooltip: DigitalStrings.yesVoid,
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
              onPressed: onVoid,
            ),
          ],
        ),
      ),
    );
  }
}
