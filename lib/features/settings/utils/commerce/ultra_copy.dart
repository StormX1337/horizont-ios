import 'package:fluxer_app/l10n/generated/fluxer_localizations.dart';

/// Texts for the Ultra tier, which only exists on the Horizont server.
class UltraCopy {
  UltraCopy(FluxerLocalizations l10n, this.premiumName)
    : _de = l10n.localeName.startsWith('de');

  final String premiumName;
  final bool _de;

  String get name => '$premiumName Ultra';

  String get compareTitle => _de ? 'Pläne im Vergleich' : 'Compare plans';
  String get yourPlan => _de ? 'Dein Plan' : 'Your plan';
  String get included => _de ? 'Enthalten' : 'Included';
  String get notIncluded => _de ? 'Nicht enthalten' : 'Not included';

  String get fileSize => _de ? 'Dateigröße' : 'File size';
  String get messageLength =>
      _de ? 'Zeichen pro Nachricht' : 'Characters per message';
  String get communities => _de ? 'Communitys' : 'Communities';
  String get pollAnswers => _de ? 'Antworten pro Umfrage' : 'Answers per poll';
  String get expressions => _de ? 'Emojis überall nutzen' : 'Emojis everywhere';
  String get animatedProfile => _de ? 'Animiertes Profil' : 'Animated profile';
  String get videoQuality =>
      _de ? 'Video in hoher Qualität' : 'High quality video';
  String get badge => _de ? 'Profil-Abzeichen' : 'Profile badge';

  String get plansNote => _de
      ? 'Alles aus $premiumName, dazu höhere Limits.'
      : 'Everything in $premiumName, plus higher limits.';

  String get upgrade => _de ? 'Upgrade auf Ultra' : 'Upgrade to Ultra';
  String get upgradeTitle => _de ? 'Upgrade auf $name?' : 'Upgrade to $name?';
  String upgradeBody(String price) => _de
      ? 'Das Upgrade gilt sofort. Heute zahlst du nur die Differenz für den '
            'Rest deines Abrechnungszeitraums, danach $price.'
      : 'The upgrade starts now. Today you only pay the difference for the '
            'rest of your billing period, then $price.';
  String get upgraded => _de ? 'Du hast jetzt $name.' : 'You now have $name.';
  String get upgradeFailedTitle =>
      _de ? 'Upgrade nicht möglich' : "Couldn't upgrade";
  String get upgradeFailedBody => _de
      ? 'Prüfe deine Zahlungsmethode und versuch es nochmal.'
      : 'Check your payment method and try again.';
}
