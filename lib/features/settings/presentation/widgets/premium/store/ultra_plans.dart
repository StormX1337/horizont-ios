import 'package:fluxer_app/core/theme/fluxer_theme_extension.dart';
import 'package:fluxer_app/features/settings/domain/premium_plan_offer.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/card.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/plan_card.dart';
import 'package:fluxer_app/features/settings/presentation/widgets/premium/store/section_heading.dart';
import 'package:fluxer_app/material_ui.dart';

class PremiumStoreUltraPlans extends StatelessWidget {
  const PremiumStoreUltraPlans({
    required this.title,
    required this.yearly,
    required this.monthly,
    super.key,
  });

  final String title;
  final PremiumPlanOffer yearly;
  final PremiumPlanOffer monthly;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PremiumStoreSectionHeading(title),
        PremiumStoreCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PremiumStorePlanCard(plan: yearly, wide: false),
              Divider(
                height: 1,
                thickness: 1,
                color: context.colors.backgroundModifierAccent,
              ),
              PremiumStorePlanCard(plan: monthly, wide: false),
            ],
          ),
        ),
      ],
    );
  }
}
