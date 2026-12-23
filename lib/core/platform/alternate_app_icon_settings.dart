import 'package:flutter/foundation.dart';

bool get isAlternateAppIconSettingsAvailable {
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => false,
    TargetPlatform.android => true,
    _ => false,
  };
}
