import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/settings/domain/premium_page_info.dart';
import 'package:fluxer_app/features/settings/domain/premium_tier_limits.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/card.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/page_scope.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/section_heading.dart';
import 'package:fluxer_app/features/settings/providers/commerce/premium_page_info_provider.dart';
import 'package:fluxer_app/features/settings/utils/commerce/premium_formatting.dart';
import 'package:fluxer_app/features/settings/utils/commerce/ultra_copy.dart';
import 'package:fluxer_app/l10n/generated/fluxer_localizations.dart';
import 'package:fluxer_app/material_ui.dart';
import 'package:fluxer_app/shared/icons/phosphor.dart';
import 'package:fluxer_dart/constants.dart';

enum PremiumStoreTier { free, premium, ultra }

/// Free, Premium and Ultra side by side, with the limits this server gives.
class PremiumStoreTierTable extends ConsumerWidget {
  const PremiumStoreTierTable({required this.current, super.key});

  static const double _kLabelShare = 0.34;

  final PremiumStoreTier current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FluxerLocalizations l10n = FluxerLocalizations.of(context);
    final PremiumPageInfo info = ref.watch(premiumPageInfoProvider);
    final PremiumTierLimits limits = info.limits;
    final UltraCopy copy = UltraCopy(l10n, info.premiumProductName);
    String number(int value) => formatPremiumCount(value, l10n.localeName);
    String size(int bytes) =>
        formatPremiumFileSize(bytes).replaceFirst('.0 ', ' ');

    List<Object>? amounts(String key, String Function(int value) format) {
      final List<String> values = [
        format(limits.free(key)),
        format(limits.premium(key)),
        format(limits.ultra(key)),
      ];
      return values.toSet().length == 1 ? null : values;
    }

    List<Object>? feature(String key) {
      final List<bool> values = [
        limits.freeHas(key),
        limits.premiumHas(key),
        limits.ultra(key) > 0,
      ];
      return values.toSet().length == 1 ? null : values;
    }

    final List<(String, List<Object>?)> rows = [
      (copy.fileSize, amounts(LimitKeys.maxAttachmentFileSize, size)),
      (copy.messageLength, amounts(LimitKeys.maxMessageLength, number)),
      (copy.communities, amounts(LimitKeys.maxGuilds, number)),
      (copy.pollAnswers, amounts(LimitKeys.maxPollAnswers, number)),
      (copy.expressions, feature(LimitKeys.featureGlobalExpressions)),
      (copy.animatedProfile, feature(LimitKeys.featureAnimatedAvatar)),
      (copy.videoQuality, feature(LimitKeys.featureHigherVideoQuality)),
      (copy.badge, [false, info.premiumProductName, 'Ultra']),
    ];
    final Map<PremiumStoreTier, String> names = {
      PremiumStoreTier.free: l10n.premiumFreeColumn,
      PremiumStoreTier.premium: info.premiumProductName,
      PremiumStoreTier.ultra: 'Ultra',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PremiumStoreSectionHeading(copy.compareTitle),
        PremiumStoreCard(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return Table(
                columnWidths: {
                  0: FixedColumnWidth(constraints.maxWidth * _kLabelShare),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: context.colors.backgroundModifierAccent,
                  ),
                ),
                children: [
                  TableRow(
                    children: [
                      const SizedBox.shrink(),
                      for (final PremiumStoreTier tier
                          in PremiumStoreTier.values)
                        _TierName(
                          name: names[tier]!,
                          note: tier == current ? copy.yourPlan : null,
                        ),
                    ],
                  ),
                  for (final (String label, List<Object>? values) in rows)
                    if (values != null)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              label,
                              style: context.textStyles.display.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),
                          for (final (int column, Object value)
                              in values.indexed)
                            _TierValue(
                              value: value,
                              copy: copy,
                              strong: column == PremiumStoreTier.ultra.index,
                              semanticPrefix:
                                  names[PremiumStoreTier.values[column]]!,
                            ),
                        ],
                      ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TierName extends StatelessWidget {
  const _TierName({required this.name, required this.note});

  final String name;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final String? note = this.note;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              maxLines: 1,
              style: context.textStyles.display.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: context.colors.textPrimary,
              ),
            ),
          ),
          if (note != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                note,
                maxLines: 1,
                style: context.textStyles.display.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: PremiumStorePageScope.iconColorOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TierValue extends StatelessWidget {
  const _TierValue({
    required this.value,
    required this.copy,
    required this.strong,
    required this.semanticPrefix,
  });

  /// A text, or whether the tier has the feature.
  final Object value;
  final UltraCopy copy;
  final bool strong;
  final String semanticPrefix;

  @override
  Widget build(BuildContext context) {
    final Object value = this.value;
    final String spoken = switch (value) {
      true => copy.included,
      false => copy.notIncluded,
      _ => '$value',
    };
    return Semantics(
      label: '$semanticPrefix: $spoken',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Center(
          child: value is bool
              ? PhosphorIcon(
                  value ? PhosphorIconsBold.check : PhosphorIconsBold.minus,
                  size: 18,
                  color: value
                      ? PremiumStorePageScope.iconColorOf(context)
                      : context.colors.textTertiary,
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$value',
                    maxLines: 1,
                    style: context.textStyles.display.copyWith(
                      fontSize: 15,
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                      height: 1.3,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
