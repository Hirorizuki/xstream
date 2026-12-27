import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/community/models/community_models.dart';
import '../../features/community/screens/community_chat_screen.dart';
import '../../features/detail/anime_detail_screen.dart';

/// Notifikasi push: anime baru lewat topic, tag/balasan lewat token per akun.
/// Pengirimnya tool/notify.mjs. Saat aplikasi tertutup, Android menampilkan
/// notifikasinya sendiri.
class PushService {
  PushService._();

  static const releasesTopic = 'xstream_releases';
  static const _releasesKey = 'notifReleases';
  static const _communityKey = 'notifCommunity';

  static final navigatorKey = GlobalKey<NavigatorState>();
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();
  static bool _started = false;

  static Future<bool> _get(String key) async =>
      (await SharedPreferences.getInstance()).getBool(key) ?? true;

  static Future<bool> releasesEnabled() => _get(_releasesKey);
  static Future<bool> communityEnabled() => _get(_communityKey);

  static Future<void> setReleases(bool on) async {
    await (await SharedPreferences.getInstance()).setBool(_releasesKey, on);
    await _syncTopic();
  }

  static Future<void> setCommunity(bool on) async {
    await (await SharedPreferences.getInstance()).setBool(_communityKey, on);
    await _syncToken();
  }

  static Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      FirebaseMessaging.onMessage.listen(_showInApp);
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      messaging.onTokenRefresh.listen((_) => _syncToken());
      FirebaseAuth.instance.authStateChanges().listen((_) => _syncToken());
      await _syncTopic();
      final first = await messaging.getInitialMessage();
      if (first != null) _open(first);
    } catch (e) {
      debugPrint('Push tidak aktif: $e');
    }
  }

  static Future<void> _syncTopic() async {
    try {
      final messaging = FirebaseMessaging.instance;
      if (await releasesEnabled()) {
        await messaging.subscribeToTopic(releasesTopic);
      } else {
        await messaging.unsubscribeFromTopic(releasesTopic);
      }
    } catch (_) {}
  }

  static Future<void> _syncToken() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final ref = FirebaseFirestore.instance.collection('fcm_tokens').doc(uid);
      if (!await communityEnabled()) return await ref.delete();
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await ref.set({'token': token, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  /// Panggil sebelum sign out, selagi masih punya izin menulis.
  static Future<void> removeToken() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('fcm_tokens').doc(uid).delete();
    } catch (_) {}
  }

  static void _showInApp(RemoteMessage message) {
    final note = message.notification;
    if (note == null) return;
    messengerKey.currentState?.showSnackBar(SnackBar(
      content: Text('${note.title ?? ''}\n${note.body ?? ''}',
          maxLines: 3, overflow: TextOverflow.ellipsis),
      action: SnackBarAction(label: 'Buka', onPressed: () => _open(message)),
    ));
  }

  static void _open(RemoteMessage message) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    final animeId = '${message.data['anime_id'] ?? ''}';
    final channelId = '${message.data['channel_id'] ?? ''}';
    if (animeId.isNotEmpty) {
      navigator.push(MaterialPageRoute(
          builder: (_) => AnimeDetailScreen(animeId: animeId)));
    } else if (channelId.isNotEmpty &&
        FirebaseAuth.instance.currentUser != null) {
      _openChannel(navigator, channelId);
    }
  }

  static Future<void> _openChannel(NavigatorState navigator, String id) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('community_channels')
          .doc(id)
          .get();
      if (!doc.exists) return;
      navigator.push(MaterialPageRoute(
          builder: (_) =>
              CommunityChatScreen(channel: CommunityChannel.fromDoc(doc))));
    } catch (_) {}
  }
}
