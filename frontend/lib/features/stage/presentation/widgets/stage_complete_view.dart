import 'package:flutter/material.dart';
import 'package:frontend/core/badges/badge_mapper.dart';
import 'package:frontend/core/l10n/generated/app_localizations.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/stage/data/models/stage_models.dart';
import 'package:frontend/shared/widgets/primary_button.dart';
import 'package:frontend/shared/widgets/space_background.dart';

/// Matches `docs/design/FinDeNiveau.png`.
class StageCompleteView extends StatelessWidget {
  const StageCompleteView({
    super.key,
    required this.stage,
    required this.result,
    required this.onContinue,
  });

  final StageDetailDto stage;
  final CompleteStageResponseDto result;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;
    final isLevelComplete = result.unlockedLevelId != null ||
        stage.type == StageType.finalTest;
    final isReplay = result.flamesEarned == 0 && result.streakBonus == 0;

    return Scaffold(
      body: SpaceBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isReplay) ...[
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                colors.flame.withValues(alpha: 0.45),
                                colors.flame.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                        Image.asset(
                          'assets/images/etoile.png',
                          width: 108,
                          height: 108,
                        ),
                        Positioned(
                          right: 12,
                          bottom: 8,
                          child: Image.asset(
                            'assets/images/validation.png',
                            width: 34,
                            height: 34,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 72,
                      color: colors.success,
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    isLevelComplete
                        ? l10n.levelCompleteTitle
                        : l10n.stageCompleteTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isReplay ? Colors.white : colors.flame,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Reward card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      children: [
                        Text(
                          l10n.rewardLabel,
                          style: TextStyle(
                            color: colors.mutedText,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              color: isReplay ? colors.mutedText : colors.flame,
                              size: 32,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '+${result.flamesEarned}',
                              style: TextStyle(
                                color: isReplay
                                    ? colors.mutedText
                                    : colors.flame,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (result.streakBonus > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                            l10n.streakBonusLabel(result.streakBonus),
                            style: TextStyle(
                              color: colors.success,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                        if (isReplay) ...[
                          const SizedBox(height: 8),
                          Text(
                            l10n.replayNoFlamesNote,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.mutedText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Streak card matching FinDeNiveau.png
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/calendrier.png',
                          width: 44,
                          height: 44,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.currentStreakLabel,
                                style: TextStyle(
                                  color: colors.mutedText,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    l10n.streakDaysCount(result.streakDays),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    color: colors.flame,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (result.newBadges.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.cardElevated,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colors.flame.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            l10n.newBadgesEarned,
                            style: TextStyle(
                              color: colors.flame,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: result.newBadges.map((b) {
                              final visual = BadgeMapper.resolve(
                                iconUrl: b.iconUrl,
                                condition: b.condition,
                                name: b.name,
                              );
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    visual.assetPath,
                                    width: 44,
                                    height: 44,
                                    errorBuilder: (_, _, _) => Icon(
                                      visual.fallbackIcon,
                                      color: visual.accentColor,
                                      size: 36,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    b.name ?? '',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  PrimaryButton(
                    label: l10n.continueButton,
                    backgroundColor: const Color(0xFFFACC15),
                    foregroundColor: const Color(0xFF0D0830),
                    onPressed: onContinue,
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
