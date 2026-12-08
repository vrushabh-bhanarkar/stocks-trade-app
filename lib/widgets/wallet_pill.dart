import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../core/money/money.dart';
import '../core/theme/app_theme.dart';
import '../state/app_scope.dart';

/// Compact live wallet margin pill shown in primary screen AppBars.
class WalletBalancePill extends StatelessWidget {
  const WalletBalancePill({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioController;
    return ValueListenableBuilder<Decimal>(
      valueListenable: portfolio.walletBalanceListenable,
      builder: (context, balance, _) {
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderBright),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 13.5,
                  color: AppTheme.accent,
                ),
                const SizedBox(width: 5),
                Text(
                  MoneyMath.formatInr(balance),
                  style: AppTheme.tabular.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
