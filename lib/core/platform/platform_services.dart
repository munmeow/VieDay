import 'package:flutter/foundation.dart';

/// Android scheduling and home widgets plug into this interface in later phases.
abstract interface class PlatformServices {
  bool get supportsNativeReminders;
  bool get supportsNativeWidgets;
}
class InitialPlatformServices implements PlatformServices {
  const InitialPlatformServices();
  @override
  bool get supportsNativeReminders => false;
  @override
  bool get supportsNativeWidgets => false;
  bool get isWeb => kIsWeb;
}
