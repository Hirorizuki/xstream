import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../../core/theme/app_theme.dart';
import '../../core/widgets/xstream_image.dart';
import '../auth/login_screen.dart';
import '../detail/anime_detail_screen.dart';
import '../player/player_screen.dart';

class LibraryScreen extends StatefulWidget {
  final bool isActive;

  const LibraryScreen({super.key, this.isActive = true});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  List<Map<String, dynamic>> _watchlist = [];
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _favorites = [];
  bool _loading = false;
  String? _error;
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // authStateChanges langsung mengirim status saat ini, sekaligus load awal
    _authSub = FirebaseAuth.instance.authStateChanges().listen((_) => _loadAll());
  }

  @override
  void didUpdateWidget(LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _loadAll(silent: true);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _watchlist = [];
        _history = [];
        _favorites = [];
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = !silent;
      _error = null;
    });

    try {
      final db = Supabase.instance.client;
      final results = await Future.wait([
        db
            .from('watchlist')
            .select()
            .eq('firebase_uid', user.uid)
            .order('created_at', ascending: false),
        db
            .from('watch_history')
            .select()
            .eq('firebase_uid', user.uid)
            .order('updated_at', ascending: false),
        db
            .from('favorites')
            .select()
            .eq('firebase_uid', user.uid)
            .order('created_at', ascending: false),
      ]);

      if (!mounted) return;
      setState(() {
        _watchlist = List<Map<String, dynamic>>.from(results[0] as List);
        _history = List<Map<String, dynamic>>.from(results[1] as List);
        _favorites = List<Map<String, dynamic>>.from(results[2] as List);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openLogin() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (ok == true || FirebaseAuth.instance.currentUser != null) {
      _loadAll();
    }
  }

  Future<void> _removeItem(String table, String animeId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client
          .from(table)
          .delete()
          .eq('firebase_uid', user.uid)
          .eq('anime_id', animeId);
      _loadAll(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus item: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Library',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (user != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadAll,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            gradient: AppTheme.gradient,
            borderRadius: BorderRadius.circular(30),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.all(6),
          dividerColor: Colors.transparent,
          labelColor: AppTheme.textPrimary,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(text: 'Watchlist'),
            Tab(text: 'History'),
            Tab(text: 'Favorite'),
          ],
        ),
      ),
      body: user == null
          ? _buildLoggedOut()
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _buildError()
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildAnimeList(
                          items: _watchlist,
                          table: 'watchlist',
                          emptyText: 'Watchlist masih kosong.',
                        ),
                        _buildHistoryList(),
                        _buildAnimeList(
                          items: _favorites,
                          table: 'favorites',
                          emptyText: 'Belum ada anime favorit.',
                        ),
                      ],
                    ),
    );
  }

  Widget _buildLoggedOut() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.video_library_outlined,
              size: 56,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Masuk untuk menyinkronkan Watchlist, History, dan Favorite.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _openLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Masuk dengan Google'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Gagal memuat library',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadAll,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimeList({
    required List<Map<String, dynamic>> items,
    required String table,
    required String emptyText,
  }) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadAll(silent: true),
      color: AppTheme.primaryAccent,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final row = items[i];
          final animeId = (row['anime_id'] ?? '').toString();
          final title = (row['title'] ?? '').toString();
          final poster = (row['poster'] ?? '').toString();
          final status = (row['status'] ?? '').toString();

          return InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AnimeDetailScreen(animeId: animeId),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  XStreamImage(
                    primaryUrl: poster,
                    title: title,
                    width: 56,
                    height: 78,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        if (status.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            status,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.textSecondary,
                    ),
                    onPressed: () => _removeItem(table, animeId),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryList() {
    if (_history.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada riwayat tontonan.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadAll(silent: true),
      color: AppTheme.primaryAccent,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _history.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final row = _history[i];
          final animeId = (row['anime_id'] ?? '').toString();
          final title = (row['anime_title'] ?? '').toString();
          final poster = (row['poster'] ?? '').toString();
          final epId = (row['episode_id'] ?? '').toString();
          final epNum = (row['episode_number'] ?? '').toString();

          return InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PlayerScreen(
                    episodeId: epId,
                    episodeNumber: epNum,
                    animeId: animeId,
                    animeTitle: title,
                    poster: poster,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  XStreamImage(
                    primaryUrl: poster,
                    title: title,
                    width: 56,
                    height: 78,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Terakhir ditonton: Ep $epNum',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.play_circle_outline_rounded,
                      color: AppTheme.primaryAccent,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PlayerScreen(
                            episodeId: epId,
                            episodeNumber: epNum,
                            animeId: animeId,
                            animeTitle: title,
                            poster: poster,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
