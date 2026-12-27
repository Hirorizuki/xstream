import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferensi pemutaran yang tersimpan di perangkat.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();
  static const qualities = ['360p', '480p', '720p', '1080p'];

  SharedPreferences? _prefs;

  Future<void> load() async => _prefs = await SharedPreferences.getInstance();

  String get quality => _prefs?.getString('quality') ?? '720p';
  bool get autoNext => _prefs?.getBool('autoNext') ?? true;
  bool get dataSaver => _prefs?.getBool('dataSaver') ?? false;
  String get preferredQuality => dataSaver ? '360p' : quality;

  Future<void> setQuality(String v) => _save(_prefs?.setString('quality', v));
  Future<void> setAutoNext(bool v) => _save(_prefs?.setBool('autoNext', v));
  Future<void> setDataSaver(bool v) => _save(_prefs?.setBool('dataSaver', v));

  Future<void> _save(Future<bool>? write) async {
    await write;
    notifyListeners();
  }
}
