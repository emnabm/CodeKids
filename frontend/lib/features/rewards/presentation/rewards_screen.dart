import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/badges/badge_mapper.dart';
import 'package:frontend/core/l10n/error_localizer.dart';
import 'package:frontend/core/l10n/generated/app_localizations.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/rewards/application/rewards_controller.dart';
import 'package:frontend/features/rewards/data/models/reward_models.dart';
import 'package:frontend/shared/widgets/async_state_view.dart';
import 'package:frontend/shared/widgets/primary_button.dart';
import 'package:frontend/shared/widgets/space_background.dart';
import 'package:intl/intl.dart';

/// Matches `docs/design/Rewards.png`.
class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  void _openHistorySheet(
    BuildContext context,
    List<TransactionDto> transactions,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.transactionHistoryTitle,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: transactions.isEmpty
                        ? Center(
                            child: Text(
                              l10n.noTransactionsYet,
                              style: TextStyle(color: colors.mutedText),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: transactions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final tx = transactions[index];
                              final positive = tx.amount >= 0;
                              final formattedDate = DateFormat.yMMMd()
                                  .add_Hm()
                                  .format(tx.createdAt.toLocal());
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: colors.cardElevated,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.local_fire_department_rounded,
                                      color: positive
                                          ? colors.flame
                                          : colors.error,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            tx.reason ?? '',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            formattedDate,
                                            style: TextStyle(
                                              color: colors.mutedText,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${positive ? '+' : ''}${tx.amount}',
                                      style: TextStyle(
                                        color: positive
                                            ? colors.success
                                            : colors.error,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;
    final state = ref.watch(rewardsControllerProvider);

    ref.listen<Object?>(
      rewardsControllerProvider.select((s) => s.error),
      (prev, next) {
        if (next != null && next != prev && state.data != null) {
          showRefreshErrorSnackBar(
            context,
            next,
            onRetry: () =>
                ref.read(rewardsControllerProvider.notifier).loadRewards(),
          );
        }
      },
    );

    return Scaffold(
      body: SpaceBackground(
        child: SafeArea(
          child: AsyncStateView(
            isLoading: state.isLoading && state.data == null,
            error: state.data == null ? state.error : null,
            onRetry: () =>
                ref.read(rewardsControllerProvider.notifier).loadRewards(),
            child: state.data == null
                ? const SizedBox.shrink()
                : RefreshIndicator(
                    color: colors.primary,
                    onRefresh: () => ref
                        .read(rewardsControllerProvider.notifier)
                        .loadRewards(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                      children: [
                        Text(
                          l10n.myRewardsTitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontSize: 24),
                        ),
                        const SizedBox(height: 18),
                        // Flames summary card
                        _StatHeroCard(
                          leading: Icon(
                            Icons.local_fire_department_rounded,
                            size: 56,
                            color: colors.flame,
                          ),
                          value: '${state.data!.flames}',
                          label: l10n.flamesLabel,
                          valueColor: const Color(0xFF9E8CFF),
                        ),
                        const SizedBox(height: 14),
                        // Streak summary card
                        _StatHeroCard(
                          leading: Image.asset(
                            'assets/images/calendrier.png',
                            width: 52,
                            height: 52,
                          ),
                          value: '${state.data!.streakDays}',
                          label: l10n.consecutiveDaysLabel,
                          valueColor: const Color(0xFF9E8CFF),
                        ),
                        if (state.data!.sevenDayActivity.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            l10n.sevenDayActivityTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: colors.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: state.data!.sevenDayActivity.map((day) {
                                final label = (day.date ?? '').length >= 10
                                    ? day.date!.substring(8, 10)
                                    : '';
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: day.isActive
                                            ? colors.flame
                                                .withValues(alpha: 0.25)
                                            : colors.cardElevated,
                                        border: Border.all(
                                          color: day.isActive
                                              ? colors.flame
                                              : colors.border,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.local_fire_department_rounded,
                                        size: 18,
                                        color: day.isActive
                                            ? colors.flame
                                            : colors.mutedText
                                                .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        color: colors.mutedText,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Text(
                          l10n.earnedBadgesTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.card,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: colors.border),
                          ),
                          child: state.data!.badges.isEmpty
                              ? Text(
                                  l10n.noBadgesYet,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: colors.mutedText),
                                )
                              : Wrap(
                                  spacing: 16,
                                  runSpacing: 12,
                                  alignment: WrapAlignment.center,
                                  children: state.data!.badges.map((badge) {
                                    final visual = BadgeMapper.resolve(
                                      iconUrl: badge.iconUrl,
                                      condition: badge.condition,
                                      name: badge.name,
                                    );
                                    return Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          visual.assetPath,
                                          width: 56,
                                          height: 56,
                                          errorBuilder: (_, _, _) => Icon(
                                            visual.fallbackIcon,
                                            size: 46,
                                            color: visual.accentColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          badge.name ?? '',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                        ),
                        const SizedBox(height: 20),
                        PrimaryButton(
                          label: l10n.viewHistory,
                          onPressed: () => _openHistorySheet(
                            context,
                            state.data!.transactions,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _StatHeroCard extends StatelessWidget {
  const _StatHeroCard({
    required this.leading,
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final Widget leading;
  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.ckColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
