import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/xstream_image.dart';
import '../../data/models/anime_model.dart';
import '../../data/services/api_service.dart';
import '../auth/login_screen.dart';
import '../player/player_screen.dart';

class AnimeDetailScreen extends StatefulWidget {
  final String animeId;
  final AnimeItem? initialAnime;

  const AnimeDetailScreen({
    super.key,
    required this.animeId,
    this.initialAnime,
  });

  @override
  State<AnimeDetailScreen> createState() => _AnimeDetailScreenState();
}

class _AnimeDetailScreenState extends State<AnimeDetailScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late final TabController _tabController;

  AnimeDetailData? _detail;
  bool _loadingDetail = true;
  String? _detailError;

  final List<EpisodeItem> _episodes = [];
  int _epPage = 0;
  bool _epHasMore = false;
  bool _loadingEpisodes = true;
  bool _loadingMoreEpisodes = false;
  String? _episodeError;

  bool _isFavorite = false;
  bool _inWatchlist = false;
  bool _busyAction = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDetail();
    _loadEpisodes(reset: true);
    _checkUserLists();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loadingDetail = true;
      _detailError = null;
    });
    try {
      final data = await _api.getAnimeDetail(widget.animeId);
      if (!mounted) return;
      setState(() {
        _detail = data;
        _loadingDetail = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _detailError = e.toString();
        _loadingDetail = false;
      });
    }
  }

  Future<void> _loadEpisodes({required bool reset}) async {
    if (reset) {
      setState(() {
        _loadingEpisodes = true;
        _episodeError = null;
        _epPage = 0;
      });
    } else {
      setState(() => _loadingMoreEpisodes = true);
    }

    try {
      final targetPage = reset ? 0 : _epPage + 1;
      final res = await _api.getEpisodes(widget.animeId, page: targetPage);
      if (!mounted) return;
      setState(() {
        if (reset) _episodes.clear();
        _episodes.addAll(res.episodes);
        _epPage = res.page;
        _epHasMore = res.hasMore;
        _loadingEpisodes = false;
        _loadingMoreEpisodes = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (reset) _episodeError = e.toString();
        _loadingEpisodes = false;
        _loadingMoreEpisodes = false;
      });
      if (!reset) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat episode berikutnya.')),
        );
      }
    }
  }

  Future<void> _checkUserLists() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final db = Supabase.instance.client;
      final favRes = await db
          .from('favorites')
          .select('id')
          .eq('firebase_uid', user.uid)
          .eq('anime_id', widget.animeId)
          .maybeSingle();
      final wlRes = await db
          .from('watchlist')
          .select('id')
          .eq('firebase_uid', user.uid)
          .eq('anime_id', widget.animeId)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _isFavorite = favRes != null;
        _inWatchlist = wlRes != null;
      });
    } catch (_) {
      // Abaikan jika Supabase belum dikonfigurasi / RLS menolak
    }
  }

  Future<bool> _ensureLoggedIn() async {
    if (FirebaseAuth.instance.currentUser != null) return true;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    return ok == true || FirebaseAuth.instance.currentUser != null;
  }

  Future<void> _toggleFavorite() async {
    if (_busyAction) return;
    final loggedIn = await _ensureLoggedIn();
    if (!loggedIn) return;

    final user = FirebaseAuth.instance.currentUser!;
    final anime = _detail?.anime ?? widget.initialAnime;
    if (anime == null) return;

    setState(() => _busyAction = true);
    try {
      final db = Supabase.instance.client;
      if (_isFavorite) {
        await db
            .from('favorites')
            .delete()
            .eq('firebase_uid', user.uid)
            .eq('anime_id', anime.id);
      } else {
        await db.from('favorites').upsert({
          'firebase_uid': user.uid,
          'anime_id': anime.id,
          'title': anime.title,
          'poster': anime.poster,
        }, onConflict: 'firebase_uid,anime_id');
      }
      if (!mounted) return;
      setState(() => _isFavorite = !_isFavorite);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui favorit: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _toggleWatchlist() async {
    if (_busyAction) return;
    final loggedIn = await _ensureLoggedIn();
    if (!loggedIn) return;

    final user = FirebaseAuth.instance.currentUser!;
    final anime = _detail?.anime ?? widget.initialAnime;
    if (anime == null) return;

    setState(() => _busyAction = true);
    try {
      final db = Supabase.instance.client;
      if (_inWatchlist) {
        await db
            .from('watchlist')
            .delete()
            .eq('firebase_uid', user.uid)
            .eq('anime_id', anime.id);
      } else {
        await db.from('watchlist').upsert({
          'firebase_uid': user.uid,
          'anime_id': anime.id,
          'title': anime.title,
          'poster': anime.poster,
          'status': 'PLANNING',
        }, onConflict: 'firebase_uid,anime_id');
      }
      if (!mounted) return;
      setState(() => _inWatchlist = !_inWatchlist);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui watchlist: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  void _openEpisode(EpisodeItem ep) {
    final anime = _detail?.anime ?? widget.initialAnime;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          episodeId: ep.id,
          episodeNumber: ep.index,
          animeId: anime?.id ?? widget.animeId,
          animeTitle: anime?.title ?? ep.title,
          poster: anime?.poster ?? ep.thumbnail,
        ),
      ),
    );
  }

  void _openRelated(AnimeItem item) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AnimeDetailScreen(
          animeId: item.id,
          initialAnime: item,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final anime = _detail?.anime ?? widget.initialAnime;

    if (anime == null && _loadingDetail) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (anime == null && _detailError != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_detailError!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _loadDetail,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final firstEp = _detail?.firstEpisode ??
        (_episodes.isNotEmpty ? _episodes.first : null);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            backgroundColor: AppTheme.background,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  XStreamImage(
                    primaryUrl: anime.cover,
                    fallbackUrl: anime.poster,
                    title: anime.title,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x660B0B12),
                          Color(0xE60B0B12),
                          AppTheme.background,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    anime.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      if (anime.type.isNotEmpty) _metaBadge(anime.type),
                      if (anime.status.isNotEmpty) _metaBadge(anime.status),
                      if (anime.year != null && anime.year!.isNotEmpty)
                        _metaBadge(anime.year!),
                      _metaBadge('${anime.views} views'),
                    ],
                  ),
                  if (anime.genres.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: anime.genres
                          .map(
                            (g) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                g,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (anime.synopsis.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      anime.synopsis,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: GradientButton(
                      onPressed:
                          firstEp != null ? () => _openEpisode(firstEp) : null,
                      label: firstEp != null
                          ? 'Watch Now (Ep ${firstEp.index})'
                          : 'Belum Ada Episode',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _actionButton(
                        icon: _isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        label: 'Favorite',
                        active: _isFavorite,
                        onTap: _toggleFavorite,
                      ),
                      _actionButton(
                        icon: _inWatchlist
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        label: 'Watchlist',
                        active: _inWatchlist,
                        onTap: _toggleWatchlist,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverTabBarDelegate(
              TabBar(
                controller: _tabController,
                indicatorColor: AppTheme.primaryAccent,
                labelColor: AppTheme.textPrimary,
                unselectedLabelColor: AppTheme.textSecondary,
                tabs: const [
                  Tab(text: 'Episodes'),
                  Tab(text: 'Related'),
                  Tab(text: 'Details'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildEpisodesTab(),
            _buildRelatedTab(),
            _buildDetailsTab(anime!),
          ],
        ),
      ),
    );
  }

  Widget _metaBadge(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.textSecondary,
        fontSize: 12,
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Column(
          children: [
            Icon(
              icon,
              color: active ? AppTheme.primaryAccent : AppTheme.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: active ? AppTheme.textPrimary : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEpisodesTab() {
    if (_loadingEpisodes) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_episodeError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Gagal memuat daftar episode.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _loadEpisodes(reset: true),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }
    if (_episodes.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada daftar episode.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    final animeTitle = _detail?.anime.title ?? widget.initialAnime?.title;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _episodes.length + (_epHasMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i >= _episodes.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: _loadingMoreEpisodes
                  ? const CircularProgressIndicator()
                  : OutlinedButton(
                      onPressed: () => _loadEpisodes(reset: false),
                      child: const Text('Muat Lebih Banyak'),
                    ),
            ),
          );
        }
        final ep = _episodes[i];
        return InkWell(
          onTap: () => _openEpisode(ep),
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
                  primaryUrl: ep.thumbnail,
                  fallbackUrl: _detail?.anime.poster,
                  title: animeTitle,
                  width: 96,
                  height: 58,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Episode ${ep.index}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (ep.title.isNotEmpty)
                        Text(
                          ep.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                if (ep.isNew)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'NEW',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppTheme.primaryAccent,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRelatedTab() {
    final seasons = _detail?.seasons ?? [];
    if (_loadingDetail) {
      return const Center(child: CircularProgressIndicator());
    }
    if (seasons.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada season terkait.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 10,
        childAspectRatio: 0.58,
      ),
      itemCount: seasons.length,
      itemBuilder: (_, i) {
        final item = seasons[i];
        return GestureDetector(
          onTap: () => _openRelated(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: XStreamImage(
                  primaryUrl: item.poster,
                  fallbackUrl: item.cover,
                  title: item.title,
                  width: double.infinity,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailsTab(AnimeItem anime) {
    final rows = <MapEntry<String, String>>[
      MapEntry('Tipe', anime.type),
      MapEntry('Status', anime.status),
      MapEntry('Hari Rilis', anime.day),
      MapEntry('Tahun', anime.year ?? ''),
      MapEntry('Studio', anime.studio ?? ''),
      MapEntry('Tayang Mulai', anime.airedStart ?? ''),
      MapEntry('Tayang Selesai', anime.airedEnd ?? ''),
      MapEntry('Favorit', anime.favorites.toString()),
      MapEntry('Sinonim', anime.synonyms ?? ''),
    ].where((e) => e.value.isNotEmpty).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (anime.synopsis.isNotEmpty) ...[
          const Text(
            'Sinopsis',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            anime.synopsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
        ],
        ...rows.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(
                    e.key,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    e.value,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: AppTheme.background,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _SliverTabBarDelegate oldDelegate) => false;
}
