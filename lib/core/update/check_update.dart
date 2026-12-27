import 'dart:io';

import 'package:flutter/material.dart';

import 'app_update_dialog.dart';
import 'app_update_service.dart';

/// [manual] true: dipanggil dari tombol, jadi hasil "sudah terbaru" atau galat
/// ikut ditampilkan. false: pengecekan otomatis yang diam bila gagal.
Future<void> checkForUpdate(BuildContext context, {bool manual = false}) async {
  if (!Platform.isAndroid) return;
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) {
    if (manual) messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  try {
    final service = AppUpdateService();
    final result = await service.checkForUpdate();
    if (!context.mounted) return;
    if (!result.hasUpdate) {
      say('Sudah versi terbaru (v${result.currentVersionName}).');
      return;
    }
    await AppUpdateDialog.showIfNeeded(context, result: result, service: service);
  } catch (_) {
    say('Gagal mengecek update. Periksa koneksi lalu coba lagi.');
  }
}
