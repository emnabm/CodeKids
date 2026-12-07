import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/badges/badge_mapper.dart';
import 'package:frontend/core/l10n/error_localizer.dart';
import 'package:frontend/core/l10n/generated/app_localizations.dart';
import 'package:frontend/core/l10n/locale_provider.dart';
import 'package:frontend/core/router/app_router.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/auth/application/auth_controller.dart';
import 'package:frontend/features/children/application/children_controller.dart';
import 'package:frontend/features/rewards/application/rewards_controller.dart';
import 'package:frontend/shared/widgets/child_avatar.dart';
import 'package:frontend/shared/widgets/primary_button.dart';
import 'package:frontend/shared/widgets/space_background.dart';
import 'package:go_router/go_router.dart';

/// Matches `docs/design/Profile.png` (no avatar edit pencil per user rule).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isDeleting = false;

  Future<void> _changeLanguage(String childId, String currentCode) async {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;

    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.languageSetting,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.languageContentNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.mutedText, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Text('🇫🇷', style: TextStyle(fontSize: 22)),
                  title: const Text('Français'),
                  trailing: currentCode == 'fr'
                      ? Icon(Icons.check_rounded, color: colors.success)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop('fr'),
                ),
                ListTile(
                  leading: const Text('🇬🇧', style: TextStyle(fontSize: 22)),
                  title: const Text('English'),
                  trailing: currentCode == 'en'
                      ? Icon(Icons.check_rounded, color: colors.success)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop('en'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen != null) {
      await ref.read(localeProvider.notifier).setChildLocale(childId, chosen);
    }
  }

  Future<void> _confirmDeleteChild(String childId, String childName) async {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.deleteChildConfirmTitle(childName)),
          content: Text(
            l10n.deleteChildConfirmMessage,
            style: TextStyle(color: colors.mutedText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: colors.error),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await ref.read(childrenControllerProvider.notifier).deleteChild(childId);
      if (!mounted) return;
      final remaining = ref.read(childrenControllerProvider).children;
      context.go(
        remaining.isEmpty ? AppRoutes.createChild : AppRoutes.children,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizeApiError(l10n, e))),
      );
    }
  }

  void _showAboutDialog() {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.aboutItem),
        content: Text(
          l10n.aboutDescription,
          style: TextStyle(color: context.ckColors.mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.ckColors;
    final child = ref.watch(
      childrenControllerProvider.select((s) => s.activeChild),
    );
    final badges = ref.watch(
      rewardsControllerProvider.select((s) => s.data?.badges ?? const []),
    );
    final langCode = ref.watch(localeProvider).languageCode;

    if (child == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      body: SpaceBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              children: [
                ChildAvatar(
                  avatarId: child.avatarId,
                  size: 112,
                  borderColor: const Color(0xFF7B5CFF),
                  glow: true,
                ),
                const SizedBox(height: 14),
                Text(
                  child.name ?? '',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: 26,
                      ),
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: badges.take(4).map((b) {
                      final visual = BadgeMapper.resolve(
                        iconUrl: b.iconUrl,
                        condition: b.condition,
                        name: b.name,
                      );
                      return Image.asset(
                        visual.assetPath,
                        width: 44,
                        height: 44,
                        errorBuilder: (_, _, _) => Icon(
                          visual.fallbackIcon,
                          size: 36,
                          color: visual.accentColor,
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 22),
                Container(
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      _ProfileMenuRow(
                        leading: Text(
                          langCode == 'fr' ? '🇫🇷' : '🇬🇧',
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: l10n.languageSetting,
                        trailingText: langCode == 'fr' ? 'Français' : 'English',
                        onTap: () => _changeLanguage(child.id, langCode),
                      ),
                      Divider(height: 1, color: colors.border),
                      _ProfileMenuRow(
                        leading: Icon(Icons.code_rounded, color: colors.flame),
                        title: l10n.programmingLanguageSetting,
                        trailingText: 'Python',
                      ),
                      Divider(height: 1, color: colors.border),
                      _ProfileMenuRow(
                        leading: Icon(
                          Icons.switch_account_rounded,
                          color: colors.primary,
                        ),
                        title: l10n.switchChild,
                        onTap: () => context.go(AppRoutes.children),
                      ),
                      Divider(height: 1, color: colors.border),
                      _ProfileMenuRow(
                        leading: Icon(
                          Icons.info_outline_rounded,
                          color: colors.primary,
                        ),
                        title: l10n.aboutItem,
                        onTap: _showAboutDialog,
                      ),
                      Divider(height: 1, color: colors.border),
                      _ProfileMenuRow(
                        leading: Icon(
                          Icons.delete_outline_rounded,
                          color: colors.error,
                        ),
                        title: l10n.deleteChild,
                        titleColor: colors.error,
                        onTap: _isDeleting
                            ? null
                            : () => _confirmDeleteChild(
                                  child.id,
                                  child.name ?? '',
                                ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: l10n.logout,
                  leadingIcon: Icons.logout_rounded,
                  isLoading: _isDeleting,
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.leading,
    required this.title,
    this.trailingText,
    this.titleColor,
    this.onTap,
  });

  final Widget leading;
  final String title;
  final String? trailingText;
  final Color? titleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.ckColors;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              SizedBox(width: 28, child: Center(child: leading)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: titleColor ?? Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: TextStyle(color: colors.mutedText, fontSize: 15),
                ),
                const SizedBox(width: 6),
              ],
              if (onTap != null)
                Icon(Icons.chevron_right_rounded, color: colors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}
