import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/l10n/error_localizer.dart';
import 'package:frontend/core/l10n/generated/app_localizations.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/chart/application/stats_controller.dart';
import 'package:frontend/features/chart/data/models/stats_models.dart';
import 'package:frontend/features/children/application/children_controller.dart';
import 'package:frontend/shared/widgets/async_state_view.dart';
import 'package:frontend/shared/widgets/pin_keypad.dart';
import 'package:frontend/shared/widgets/space_background.dart';

/// Matches `docs/design/Chart(parentPin).png` + PIN verification gate.
class ChartScreen extends ConsumerStatefulWidget {
  const ChartScreen({super.key});

  @override
  ConsumerState<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends ConsumerState<ChartScreen> {
  String _pin = '';

  void _onDigit(String digit, StatsState statsState) {
    if (statsState.isVerifyingPin || statsState.isLockedOut) return;
    if (_pin.length >= AppConfig.pinLength) return;

    setState(() => _pin += digit);
    if (_pin.length == AppConfig.pinLength) {
      final submitted = _pin;
      setState(() => _pin = '');
      ref.read(statsControllerProvider.notifier).verifyPin(submitted);
    }
  }

  void _onDelete(StatsState statsState) {
    if (statsState.isVerifyingPin || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;
    final statsState = ref.watch(statsControllerProvider);
    final activeChild = ref.watch(
      childrenControllerProvider.select((s) => s.activeChild),
    );

    ref.listen<Object?>(
      statsControllerProvider.select((s) => s.error),
      (prev, next) {
        if (next != null && next != prev && statsState.data != null) {
          showRefreshErrorSnackBar(
            context,
            next,
            onRetry: () =>
                ref.read(statsControllerProvider.notifier).loadStats(),
          );
        }
      },
    );

    if (statsState.needsPin) {
      String? pinErrorText;
      if (statsState.isLockedOut) {
        pinErrorText = l10n.pinLockedOut;
      } else if (statsState.pinError != null) {
        final msg = localizeApiError(
          l10n,
          statsState.pinError!,
          preferServerMessage: true,
        );
        pinErrorText =
            '$msg (${l10n.pinAttemptsRemaining(statsState.attemptsRemaining)})';
      }

      return Scaffold(
        body: SpaceBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/images/cadenas.png', width: 56),
                    const SizedBox(height: 16),
                    Text(
                      l10n.enterParentPinTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.enterParentPinSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.mutedText, fontSize: 15),
                    ),
                    const SizedBox(height: 24),
                    if (statsState.isVerifyingPin) ...[
                      CircularProgressIndicator(color: colors.primary),
                      const SizedBox(height: 16),
                    ],
                    PinKeypad(
                      pinLength: _pin.length,
                      enabled:
                          !statsState.isVerifyingPin && !statsState.isLockedOut,
                      errorText: pinErrorText,
                      onDigitPressed: (d) => _onDigit(d, statsState),
                      onDeletePressed: () => _onDelete(statsState),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final childName = statsState.data?.childName ?? activeChild?.name ?? '';

    return Scaffold(
      body: SpaceBackground(
        child: SafeArea(
          child: AsyncStateView(
            isLoading: statsState.isLoading && statsState.data == null,
            error: statsState.data == null ? statsState.error : null,
            onRetry: () =>
                ref.read(statsControllerProvider.notifier).loadStats(),
            child: statsState.data == null
                ? const SizedBox.shrink()
                : RefreshIndicator(
                    color: colors.primary,
                    onRefresh: () =>
                        ref.read(statsControllerProvider.notifier).loadStats(),
                    child: _StatsDashboardBody(
                      title: l10n.parentProgressTitle(childName),
                      stats: statsState.data!,
                      onLock: () => ref
                          .read(statsControllerProvider.notifier)
                          .lockParentArea(),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _StatsDashboardBody extends StatelessWidget {
  const _StatsDashboardBody({
    required this.title,
    required this.stats,
    required this.onLock,
  });

  final String title;
  final StatsResponseDto stats;
  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;

    final totalStagesAllLevels = stats.levelProgress.fold<int>(
      0,
      (sum, l) => sum + l.totalStages,
    );
    final completedAllLevels = stats.levelProgress.fold<int>(
      0,
      (sum, l) => sum + l.completedStages,
    );
    final overallPercent = totalStagesAllLevels == 0
        ? 0.0
        : (completedAllLevels / totalStagesAllLevels).clamp(0.0, 1.0);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontSize: 22),
              ),
            ),
            IconButton(
              tooltip: 'Lock',
              onPressed: onLock,
              icon: Image.asset(
                'assets/images/cadenas_ouvert.png',
                width: 28,
                height: 28,
                errorBuilder: (_, _, _) => Icon(
                  Icons.lock_open_rounded,
                  color: colors.success,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Only the 7-day range supported by GET /children/{id}/stats
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7B5CFF), Color(0xFF5D35EE)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              l10n.rangeSevenDays,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        // Circular completion ring matching Chart(parentPin).png
        Center(
          child: SizedBox(
            width: 164,
            height: 164,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 152,
                  height: 152,
                  child: CircularProgressIndicator(
                    value: overallPercent,
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    backgroundColor: colors.card,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.success),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(overallPercent * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.completedLabel,
                      style: TextStyle(
                        color: colors.mutedText,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        // 3 metric columns matching Chart(parentPin).png
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _MetricColumn(
              value: '${stats.levelProgress.length}',
              label: l10n.levelsLabel,
            ),
            _MetricColumn(
              value: '${stats.totalCompletedStages}',
              label: l10n.stagesLabel,
            ),
            _MetricColumn(
              value: '${stats.totalFlames}',
              label: l10n.flamesLabel,
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          l10n.flamesPerDayTitle,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          height: 185,
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.border),
          ),
          child: _FlamesBarChart(days: stats.flamesPerDay),
        ),
        if (stats.levelProgress.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            l10n.levelProgressTitle,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final level in stats.levelProgress) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${level.levelOrder}. ${level.levelTitle ?? ''}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        '${level.completedStages}/${level.totalStages}',
                        style: TextStyle(
                          color: colors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: (level.completionPercentage / 100).clamp(0.0, 1.0),
                      backgroundColor: colors.cardElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.success),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: context.ckColors.mutedText,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _FlamesBarChart extends StatelessWidget {
  const _FlamesBarChart({required this.days});

  final List<DailyFlamesDto> days;

  @override
  Widget build(BuildContext context) {
    final colors = context.ckColors;
    if (days.isEmpty) {
      return Center(
        child: Text('-', style: TextStyle(color: colors.mutedText)),
      );
    }

    final maxVal = days.fold<int>(
      10,
      (max, d) => d.flames > max ? d.flames : max,
    );

    return BarChart(
      BarChartData(
        maxY: maxVal * 1.2,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= days.length) {
                  return const SizedBox.shrink();
                }
                final raw = days[idx].date ?? '';
                final label = raw.length >= 10 ? raw.substring(8, 10) : raw;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: TextStyle(color: colors.mutedText, fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < days.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: days[i].flames.toDouble(),
                  width: 18,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  gradient: const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xFF5B4BD6), Color(0xFF8B6EFF)],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
