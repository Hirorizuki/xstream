import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Jembatan ke `MainActivity.kt` (PiP, kecerahan, volume). Hanya Android.
class DeviceControlsService {
  static const _channel = MethodChannel('xstream/device');

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> setKeepScreenOn(bool on) =>
      WakelockPlus.toggle(enable: on);

  static Future<T?> _invoke<T>(String method, [Object? args]) async {
    if (!isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (_) {
      return null;
    } on MissingPluginException catch (_) {
      return null;
    }
  }

  static Future<bool> isPipSupported() async =>
      await _invoke<bool>('isPipSupported') ?? false;

  static Future<bool> enterPip() async =>
      await _invoke<bool>('enterPip') ?? false;

  /// Masuk PiP otomatis saat pengguna keluar aplikasi.
  static Future<void> setAutoPip(bool enabled) =>
      _invoke<void>('setAutoPip', {'enabled': enabled});

  static void onPipChanged(ValueChanged<bool>? listener) {
    if (!isAndroid) return;
    _channel.setMethodCallHandler(listener == null
        ? null
        : (call) async {
            if (call.method == 'pipChanged') listener(call.arguments == true);
          });
  }

  /// Nilai 0..1.
  static Future<double?> getBrightness() => _invoke<double>('getBrightness');
  static Future<double?> getVolume() => _invoke<double>('getVolume');

  /// `null` mengembalikan kecerahan ke pengaturan sistem.
  static Future<void> setBrightness(double? value) =>
      _invoke<void>('setBrightness', {'value': value});

  static Future<void> setVolume(double value) =>
      _invoke<void>('setVolume', {'value': value});
}
