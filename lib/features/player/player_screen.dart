import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/services/device_controls_service.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/x_colors.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/x_toast.dart';
import '../../data/models/anime_model.dart';
import '../../data/services/anime_bridge.dart';
import '../../data/services/api_service.dart';
import '../../data/services/user_store.dart';
import '../auth/login_screen.dart';
import '../detail/anime_detail_screen.dart';
import '../nobar/nobar_lobby_screen.dart';
import '../nobar/nobar_picker.dart';
import '../nobar/nobar_room_screen.dart';
import 'widgets/player_controls.dart';
import 'widgets/player_episode_list.dart';
import 'widgets/player_sheets.dart';

class PlayerScreen extends StatefulWidget {
  final String episodeId;
  final String episodeNumber;
  final String animeId;
  final String animeTitle;
  final String poster;

  const PlayerScreen({
    super.key,
    required this.episodeId,
    required this.episodeNumber,
    required this.animeId,
    required this.animeTitle,
    required this.poster,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final _api = ApiService();

  EpisodeStreamData? _data;
  StreamServerItem? _active;
  VideoPlayerController? _video;
  WebViewController? _web;
  Timer? _saveTimer, _hideTimer;
  String? _error;
  bool _controls = true, _locked = false, _full = false, _advanced = false;
  double _speed = 1;
  int _token = 0;
  Duration _resume = Duration.zero;

  late String _episodeId = widget.episodeId;
  late String _episodeNumber = widget.episodeNumber;
  int _episodeToken = 0;

  AnimeItem? _anime;
  List<EpisodeItem> _episodes = const [];
  bool _episodesFailed = false;
  bool _saved = false, _savingList = false;

  bool _pipSupported = false, _inPip = false, _autoPip = true;
  bool _gestureLocked = true;
  Timer? _sleepTimer, _levelTimer;
  int _sleepMinutes = 0; // 0 = mati, -1 = sampai episode selesai
  bool _dragBrightness = false;
  double? _level;
  String? _levelLabel;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _saveTimer =
        Timer.periodic(const Duration(seconds: 15), (_) => _saveHistory());
    _load();
    _loadAnime();
    _loadEpisodes();
    _checkSaved();
    _initPip();
  }

  @override
  void dispose() {
    _token++;
    _saveHistory();
    _saveTimer?.cancel();
    _hideTimer?.cancel();
    _sleepTimer?.cancel();
    _levelTimer?.cancel();
    DeviceControlsService.onPipChanged(null);
    DeviceControlsService.setAutoPip(false);
    DeviceControlsService.setBrightness(null);
    _video?.dispose();
    WakelockPlus.disable();
    if (_full) _applyOrientation(false);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final episode = _episodeToken;
    try {
      final results = await Future.wait<Object>([
        _api.getEpisodeStream(_episodeId),
        UserStore.resumePosition(widget.animeId, _episodeId),
      ]);
      if (!mounted || episode != _episodeToken) return;
      final data = results[0] as EpisodeStreamData;
      _data = data;
      _resume = results[1] as Duration;
      await _autoSelect(data);
    } catch (e) {
      if (mounted && episode == _episodeToken) {
        setState(() => _error = 'Gagal mengambil link stream: $e');
      }
    }
  }

  Future<void> _loadAnime() async {
    try {
      final data = await _api.getAnimeDetail(widget.animeId);
      if (mounted) setState(() => _anime = data.anime);
    } catch (_) {
      // Info tambahan saja; pemutaran tetap jalan.
    }
  }

  Future<void> _loadEpisodes() async {
    setState(() => _episodesFailed = false);
    try {
      final list = await _api.getAllEpisodes(widget.animeId);
      if (mounted) setState(() => _episodes = list);
    } catch (_) {
      if (mounted) setState(() => _episodesFailed = true);
    }
  }

  Future<void> _checkSaved() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client
          .from('watchlist')
          .select('id')
          .eq('firebase_uid', user.uid)
          .eq('anime_id', widget.animeId)
          .maybeSingle();
      if (mounted) setState(() => _saved = row != null);
    } catch (_) {}
  }

  Future<bool> _ensureLoggedIn() async {
    if (FirebaseAuth.instance.currentUser != null) return true;
    await _pushAway(const LoginScreen());
    return FirebaseAuth.instance.currentUser != null;
  }

  Future<void> _toggleSaved() async {
    if (_savingList || !await _ensureLoggedIn() || !mounted) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    setState(() => _savingList = true);
    try {
      final table = Supabase.instance.client.from('watchlist');
      if (_saved) {
        await table
            .delete()
            .eq('firebase_uid', uid)
            .eq('anime_id', widget.animeId);
      } else {
        await table.upsert({
          'firebase_uid': uid,
          'anime_id': widget.animeId,
          'title': widget.animeTitle,
          'poster': widget.poster,
          'status': 'PLANNING',
        }, onConflict: 'firebase_uid,anime_id');
      }
      if (mounted) setState(() => _saved = !_saved);
    } catch (e) {
      _toast('Gagal memperbarui watchlist: $e');
    } finally {
      if (mounted) setState(() => _savingList = false);
    }
  }

  void _toast(String message) {
    if (mounted) {
      showXToast(context, message: message, tone: XToastTone.warning);
    }
  }

  /// Buka layar lain: video dijeda dan PiP otomatis dimatikan sementara.
  Future<void> _pushAway(Widget screen) async {
    if (_full) _toggleFull();
    await _video?.pause();
    await DeviceControlsService.setAutoPip(false);
    if (!mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen));
    if (!mounted) return;
    DeviceControlsService.onPipChanged(_onPipChanged);
    await _syncAutoPip();
    await DeviceControlsService.setKeepScreenOn(true);
  }

  void _openDetail() => _pushAway(
      AnimeDetailScreen(animeId: widget.animeId, initialAnime: _anime));

  Future<void> _openNobar() async {
    final data = _data;
    if (data == null) return _toast('Tunggu video selesai dimuat.');
    // Nobar hanya bisa menyinkronkan video MP4 langsung.
    if (data.directStreams.isEmpty) {
      return _toast('Episode ini tidak punya sumber yang bisa disinkronkan.');
    }
    if (!await _ensureLoggedIn() || !mounted) return;
    await _video?.pause();
    if (!mounted) return;
    final code = await showCreateNobarSheet(
      context,
      NobarPick(
        widget.animeId,
        widget.animeTitle,
        widget.poster,
        AnimeEpisode(
          double.tryParse(_episodeNumber)?.floor() ?? 0,
          _episodeId,
        ),
      ),
    );
    if (code != null && mounted) await _pushAway(NobarRoomScreen(code: code));
  }

  Future<void> _initPip() async {
    DeviceControlsService.onPipChanged(_onPipChanged);
    final supported = await DeviceControlsService.isPipSupported();
    if (!mounted) return;
    setState(() => _pipSupported = supported);
    await _syncAutoPip();
  }

  /// PiP otomatis hanya saat ada video native; embed dan layar error tidak.
  Future<void> _syncAutoPip() => DeviceControlsService.setAutoPip(
      _autoPip && _pipSupported && _video != null);

  void _onPipChanged(bool inPip) {
    if (mounted) setState(() => _inPip = inPip);
  }

  Future<void> _enterPip() async {
    if (!await DeviceControlsService.enterPip()) {
      _toast('Mode pop-up tidak bisa dibuka di perangkat ini.');
    }
  }

  void _setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    setState(() => _sleepMinutes = minutes);
    if (minutes <= 0) return;
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      _video?.pause();
      if (mounted) setState(() => _sleepMinutes = 0);
    });
  }

  /// Geser vertikal: kiri = kecerahan, kanan = volume.
  Future<void> _startLevelDrag(bool brightness) async {
    if (_gestureLocked || _locked || !DeviceControlsService.isAndroid) return;
    _levelTimer?.cancel();
    _dragBrightness = brightness;
    _level = brightness
        ? await DeviceControlsService.getBrightness()
        : await DeviceControlsService.getVolume();
  }

  void _updateLevelDrag(DragUpdateDetails details) {
    final level = _level;
    if (level == null) return;
    final next = (level - details.delta.dy / 180).clamp(0.0, 1.0);
    _level = next;
    _dragBrightness
        ? DeviceControlsService.setBrightness(next)
        : DeviceControlsService.setVolume(next);
    setState(() => _levelLabel = '${_dragBrightness ? 'Kecerahan' : 'Volume'} '
        '${(next * 100).round()}%');
  }

  void _endLevelDrag() {
    _level = null;
    _levelTimer?.cancel();
    _levelTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _levelLabel = null);
    });
  }

  Future<void> _playEpisode(String id, String number) async {
    if (id == _episodeId) return;
    await _saveHistory();
    if (!mounted) return;
    _token++;
    _episodeToken++;
    final old = _video;
    setState(() {
      _episodeId = id;
      _episodeNumber = number;
      _data = null;
      _video = null;
      _web = null;
      _active = null;
      _resume = Duration.zero;
      _advanced = false;
      _controls = true;
    });
    _syncAutoPip();
    await old?.dispose();
    if (mounted) await _load();
  }

  /// Coba kualitas pilihan dulu, lalu sumber lain sampai ada yang jalan.
  Future<void> _autoSelect(EpisodeStreamData data) async {
    final wanted = AppSettings.instance.preferredQuality;
    final direct = [...data.directStreams]..sort((a, b) {
        int rank(StreamServerItem s) => s.quality == wanted ? 0 : 1;
        return rank(a) - rank(b);
      });
    final episode = _episodeToken;
    for (final server in direct) {
      // Berhenti kalau pengguna sudah pindah episode.
      if (!mounted || episode != _episodeToken) return;
      if (await _open(server)) return;
    }
    if (!mounted || episode != _episodeToken) return;
    final embed = _embeds(data);
    if (embed.isNotEmpty) {
      await _open(embed.first);
    } else if (mounted) {
      setState(() => _error = 'Tidak ada server yang bisa diputar.');
    }
  }

  List<StreamServerItem> _embeds(EpisodeStreamData data) {
    final seen = <String>{};
    return data.embedStreams
        .where((s) =>
            !s.quality.toUpperCase().contains('XX') &&
            seen.add('${s.name}-${s.quality}'.toLowerCase()))
        .toList();
  }

  Future<bool> _open(StreamServerItem server) async {
    final token = ++_token;
    final old = _video;
    if (old != null && old.value.position > Duration.zero) {
      _resume = old.value.position;
    }
    setState(() {
      _video = null;
      _web = null;
      _active = server;
      _error = null;
    });
    _syncAutoPip();
    await old?.dispose();
    if (!mounted || token != _token) return true;

    if (!server.isDirect) {
      final uri = Uri.tryParse(server.url);
      if (uri == null || !uri.hasScheme) {
        setState(() => _error = 'Alamat server embed tidak valid.');
        return false;
      }
      setState(() => _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(uri, headers: _data?.streamHeaders ?? const {}));
      return true;
    }

    final ctrl = VideoPlayerController.networkUrl(
        Uri.parse(AppConfig.proxyStreamUrl(server.url)));
    try {
      await ctrl.initialize().timeout(const Duration(seconds: 20));
      if (_resume > Duration.zero) await ctrl.seekTo(_resume);
      await ctrl.setPlaybackSpeed(_speed);
      await ctrl.play();
    } catch (_) {
      await ctrl.dispose();
      if (mounted && token == _token) {
        setState(() => _error = 'Server ini gagal diputar.');
      }
      return false;
    }
    if (!mounted || token != _token) {
      await ctrl.dispose();
      return true;
    }
    ctrl.addListener(() => _watchEnd(ctrl));
    setState(() => _video = ctrl);
    _syncAutoPip();
    _scheduleHide();
    return true;
  }

  void _watchEnd(VideoPlayerController c) {
    final v = c.value;
    if (_advanced ||
        _sleepMinutes == -1 ||
        !AppSettings.instance.autoNext) {
      return;
    }
    if (v.duration > Duration.zero && v.position >= v.duration) {
      _advanced = true;
      _next();
    }
  }

  Future<void> _saveHistory() async {
    final user = FirebaseAuth.instance.currentUser;
    final v = _video?.value;
    // Tanpa video aktif jangan menimpa posisi tersimpan dengan nol.
    if (user == null || (v == null && _web == null)) return;
    final row = <String, dynamic>{
      'firebase_uid': user.uid,
      'anime_id': widget.animeId,
      'anime_title': widget.animeTitle,
      'poster': widget.poster,
      'episode_id': _episodeId,
      'episode_number': _episodeNumber,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      if (v != null) 'position_seconds': v.position.inSeconds,
      if (v != null) 'duration_seconds': v.duration.inSeconds,
    };
    try {
      await Supabase.instance.client
          .from('watch_history')
          .upsert(row, onConflict: 'firebase_uid,anime_id');
    } catch (_) {
      // Sinkronisasi riwayat tidak boleh mengganggu pemutaran.
    }
  }

  void _next() {
    final next = _data?.nextEpisode;
    if (next != null && mounted) _playEpisode(next.id, next.index);
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && (_video?.value.isPlaying ?? false)) {
        setState(() => _controls = false);
      }
    });
  }

  void _seekBy(int seconds) {
    final c = _video;
    if (c == null || _locked) return;
    final target = c.value.position + Duration(seconds: seconds);
    c.seekTo(target < Duration.zero
        ? Duration.zero
        : (target > c.value.duration ? c.value.duration : target));
    _scheduleHide();
  }

  void _applyOrientation(bool full) {
    SystemChrome.setPreferredOrientations(full
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
        full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  void _toggleFull() {
    setState(() => _full = !_full);
    _applyOrientation(_full);
  }

  List<StreamServerItem> get _servers {
    final data = _data;
    return data == null ? const [] : [...data.directStreams, ..._embeds(data)];
  }

  String _serverLabel(StreamServerItem s) => s.isDirect
      ? (s.quality.isEmpty ? s.name : s.quality)
      : '${s.name} ${s.quality} (embed)';

  Future<void> _pickQuality() async {
    final picked = await showPlayerOptions<StreamServerItem>(
      context,
      title: 'Kualitas Video',
      options: {for (final s in _servers) s: _serverLabel(s)},
      selected: _active,
    );
    if (picked != null && picked != _active && mounted) await _open(picked);
  }

  Future<void> _pickSpeed() async {
    final picked = await showPlayerOptions<double>(
      context,
      title: 'Kecepatan Putar',
      options: {
        for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0]) s: _speedLabel(s),
      },
      selected: _speed,
    );
    if (picked == null || !mounted) return;
    setState(() => _speed = picked);
    await _video?.setPlaybackSpeed(picked);
  }

  Future<void> _pickSleep() async {
    final picked = await showPlayerOptions<int>(
      context,
      title: 'Timer Tidur',
      options: const {
        0: 'Mati',
        15: '15 menit',
        30: '30 menit',
        45: '45 menit',
        60: '60 menit',
        -1: 'Sampai episode selesai',
      },
      selected: _sleepMinutes,
    );
    if (picked != null && mounted) _setSleepTimer(picked);
  }

  String _speedLabel(double s) =>
      '${s == s.roundToDouble() ? s.toInt() : s}x';

  void _openSettings() {
    final active = _active;
    showPlayerSettings(context, [
      if (_servers.isNotEmpty)
        PlayerSetting(LucideIcons.sliders_horizontal, 'Kualitas Video',
            active == null ? '-' : _serverLabel(active), _pickQuality),
      if (_video != null) ...[
        PlayerSetting(LucideIcons.gauge, 'Kecepatan Putar',
            _speedLabel(_speed), _pickSpeed),
        PlayerSetting(
            LucideIcons.moon,
            'Timer Tidur',
            _sleepMinutes == 0
                ? 'Mati'
                : (_sleepMinutes < 0 ? 'Akhir episode' : '$_sleepMinutes mnt'),
            _pickSleep),
      ],
      if (DeviceControlsService.isAndroid)
        PlayerSetting(
            _gestureLocked ? LucideIcons.lock : LucideIcons.lock_open,
            'Kunci Geser Cahaya & Volume',
            _gestureLocked ? 'Aktif' : 'Mati',
            () => setState(() => _gestureLocked = !_gestureLocked)),
      if (_pipSupported) ...[
        PlayerSetting(LucideIcons.picture_in_picture_2, 'Mode Pop-up (PiP)',
            'Buka', _enterPip),
        PlayerSetting(LucideIcons.external_link, 'Pop-up Keluar App',
            _autoPip ? 'Aktif' : 'Mati', () {
          setState(() => _autoPip = !_autoPip);
          _syncAutoPip();
        }),
      ],
      PlayerSetting(LucideIcons.maximize_2, 'Layar Penuh',
          _full ? 'Keluar' : 'Landscape', _toggleFull),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    // Di jendela PiP hanya video yang ditampilkan.
    final c = _video;
    if (_inPip) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: c == null
              ? const CircularProgressIndicator()
              : AspectRatio(
                  aspectRatio:
                      c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9,
                  child: VideoPlayer(c),
                ),
        ),
      );
    }
    return PopScope(
      canPop: !_full,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toggleFull();
      },
      child: Scaffold(
        backgroundColor: _full ? Colors.black : null,
        body: _full
            ? Center(child: _player())
            : SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child:
                          ColoredBox(color: Colors.black, child: _player()),
                    ),
                    if (c != null)
                      ColoredBox(
                        color: Colors.black,
                        child:
                            PlayerScrubber(controller: c, enabled: !_locked),
                      ),
                    Expanded(child: _info()),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _header() => Row(
        children: [
          PlayerGlassButton(
            icon: LucideIcons.chevron_left,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'EP $_episodeNumber · ${widget.animeTitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700),
            ),
          ),
          if (_pipSupported && _video != null) ...[
            const SizedBox(width: 8),
            PlayerGlassButton(
                icon: LucideIcons.picture_in_picture_2, onTap: _enterPip),
          ],
          if (_video != null) ...[
            const SizedBox(width: 8),
            PlayerGlassButton(label: _speedLabel(_speed), onTap: _pickSpeed),
          ],
          const SizedBox(width: 8),
          PlayerGlassButton(icon: LucideIcons.settings, onTap: _openSettings),
        ],
      );

  /// Header di atas tampilan tanpa kontrol video (loading, error, embed).
  Widget _framed(Widget child) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(left: 8, right: 8, top: 8, child: _header()),
        ],
      );

  Widget _player() {
    if (_error != null) {
      return _framed(Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center, maxLines: 3),
            TextButton(onPressed: _load, child: const Text('Coba Lagi')),
          ],
        ),
      ));
    }
    if (_web != null) return _framed(WebViewWidget(controller: _web!));
    final c = _video;
    if (c == null) {
      return _framed(const Center(child: CircularProgressIndicator()));
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9,
            child: VideoPlayer(c),
          ),
        ),
        Row(
          children: [
            for (final step in const [-10, 10])
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() => _controls = !_controls);
                    _scheduleHide();
                  },
                  onDoubleTap: () => _seekBy(step),
                  onVerticalDragStart: (_) => _startLevelDrag(step < 0),
                  onVerticalDragUpdate: _updateLevelDrag,
                  onVerticalDragEnd: (_) => _endLevelDrag(),
                ),
              ),
          ],
        ),
        if (_controls)
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: c,
            builder: (_, v, __) => _overlay(c, v),
          ),
        if (_levelLabel != null)
          IgnorePointer(
            child: Center(
              child: Chip(label: Text(_levelLabel!)),
            ),
          ),
      ],
    );
  }

  Widget _overlay(VideoPlayerController c, VideoPlayerValue v) {
    final lock = PlayerGlassButton(
      icon: _locked ? LucideIcons.lock : LucideIcons.lock_open,
      active: _locked,
      onTap: () => setState(() => _locked = !_locked),
    );
    if (_locked) {
      return Stack(children: [Positioned(right: 8, top: 8, child: lock)]);
    }
    return Stack(
      children: [
        Positioned(left: 8, right: 8, top: 8, child: _header()),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerGlassButton(
                  label: '-10s', size: 44, onTap: () => _seekBy(-10)),
              const SizedBox(width: 28),
              PlayerGlassButton(
                icon: v.isPlaying ? LucideIcons.pause : LucideIcons.play,
                size: 52,
                onTap: () {
                  v.isPlaying ? c.pause() : c.play();
                  _scheduleHide();
                },
              ),
              const SizedBox(width: 28),
              PlayerGlassButton(
                  label: '+10s', size: 44, onTap: () => _seekBy(10)),
            ],
          ),
        ),
        Positioned(
          left: 12,
          right: 8,
          bottom: 4,
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    '${formatDuration(v.position)} / '
                    '${formatDuration(v.duration)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  lock,
                  const SizedBox(width: 8),
                  PlayerGlassButton(
                    icon:
                        _full ? LucideIcons.minimize_2 : LucideIcons.maximize_2,
                    onTap: _toggleFull,
                  ),
                ],
              ),
              if (_full) PlayerScrubber(controller: c),
            ],
          ),
        ),
      ],
    );
  }

  Widget _info() {
    final anime = _anime;
    final meta = [
      if (anime != null && anime.type.isNotEmpty) anime.type,
      if (anime?.year?.isNotEmpty ?? false) anime!.year!,
    ].join(' · ');
    // Satu tombol per kualitas; server lain tetap ada di pengaturan.
    final qualities = <String, StreamServerItem>{};
    for (final s in _data?.directStreams ?? const <StreamServerItem>[]) {
      if (s.quality.isNotEmpty) qualities.putIfAbsent(s.quality, () => s);
    }
    final next = _data?.nextEpisode;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        Text(
          'Episode $_episodeNumber · ${widget.animeTitle}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(meta,
              style: const TextStyle(color: XColors.textMuted, fontSize: 12)),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            PlayerGlassButton(
              icon:
                  _saved ? LucideIcons.bookmark_check : LucideIcons.bookmark,
              active: _saved,
              size: 40,
              onTap: _toggleSaved,
            ),
            const SizedBox(width: 8),
            PlayerGlassButton(
                icon: LucideIcons.users, size: 40, onTap: _openNobar),
            const SizedBox(width: 8),
            PlayerGlassButton(
                label: 'Detail ›', size: 40, pill: true, onTap: _openDetail),
          ],
        ),
        if (qualities.length > 1) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              for (final entry in qualities.entries)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: _active?.quality == entry.key
                            ? XColors.primaryPurple
                            : XColors.surfaceCard,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        if (_active?.quality != entry.key) _open(entry.value);
                      },
                      child: Text(entry.key),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (next != null) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GradientButton(
              icon: Icons.skip_next_rounded,
              label: 'Episode ${next.index}',
              onPressed: _next,
            ),
          ),
        ],
        const SizedBox(height: 22),
        if (_episodesFailed)
          TextButton(
            onPressed: _loadEpisodes,
            child: const Text('Gagal memuat daftar episode. Coba lagi'),
          )
        else if (_episodes.isEmpty)
          const Center(child: CircularProgressIndicator())
        else
          PlayerEpisodeList(
            episodes: _episodes,
            currentId: _episodeId,
            onSelected: (e) => _playEpisode(e.id, e.index),
          ),
      ],
    );
  }
}
