import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/xstream_image.dart';
import '../../data/models/anime_model.dart';
import '../../data/services/api_service.dart';
import '../detail/anime_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenSearch;
  final VoidCallback? onOpenSchedule;

  const HomeScreen({
    super.key,
    this.onOpenSearch,
    this.onOpenSchedule,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  late Future<HomeData> _homeFuture;
  int _heroIndex = 0;

  @override
  void initState() {
    super.initState();
    _homeFuture = _loadHome();
  }

  static const _endpoints = {
    'Trending Anime': 'popular-section',
    'Episode Baru': 'latest-episodes',
    'Judul Baru': 'new-releases',
    'Hot': 'hot',
    'Rekomendasi Acak': 'random',
  };

  /// /api/home hanya memberi sedikit item, jadi tiap section diisi ulang
  /// dari endpoint-nya. Kalau gagal, pakai data dari /api/home.
  Future<HomeData> _loadHome() async {
    final home = await _api.getHome();
    Future<List<AnimeItem>> fill(String section, List<AnimeItem> fallback) async {
      try {
        final items = await _api.getSection(section, limit: 24);
        return items.isEmpty ? fallback : items;
      } catch (_) {
        return fallback;
      }
    }

    final lists = await Future.wait([
      fill('popular-section', home.popular),
      fill('latest-episodes', home.latestEpisodes),
      fill('new-releases', home.newest),
      fill('hot', home.hot),
      fill('random', home.random),
    ]);
    return HomeData(
      popular: lists[0],
      latestEpisodes: lists[1],
      newest: lists[2],
      hot: lists[3],
      random: lists[4],
      waiting: home.waiting,
      trailers: home.trailers,
      sliders: home.sliders,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _homeFuture = _loadHome();
    });
    try {
      await _homeFuture;
    } catch (_) {
      // Error sudah ditampilkan oleh FutureBuilder
    }
  }

  void _openDetail(AnimeItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnimeDetailScreen(
          animeId: item.id,
          initialAnime: item,
        ),
      ),
    );
  }

  void _openSectionList(String title, List<AnimeItem> items) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SectionListScreen(
          title: title,
          items: items,
          endpoint: _endpoints[title],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Wordmark(),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            tooltip: 'Jadwal Rilis',
            onPressed: widget.onOpenSchedule,
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Cari Anime',
            onPressed: widget.onOpenSearch,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppTheme.primaryAccent,
        child: FutureBuilder<HomeData>(
          future: _homeFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Gagal memuat data beranda',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _refresh,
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

            final data = snapshot.data;
            if (data == null) {
              return const Center(child: Text('Data kosong'));
            }

            final heroItems = data.hot.take(5).toList();

            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (heroItems.isNotEmpty) _buildHeroCarousel(heroItems),
                if (data.popular.isNotEmpty)
                  _buildAnimeSection('Trending Anime', data.popular),
                if (data.latestEpisodes.isNotEmpty)
                  _buildAnimeSection('Episode Baru', data.latestEpisodes),
                if (data.newest.isNotEmpty)
                  _buildAnimeSection('Judul Baru', data.newest),
                if (data.hot.isNotEmpty)
                  _buildAnimeSection('Hot', data.hot),
                if (data.waiting.isNotEmpty)
                  _buildAnimeSection('Coming Soon', data.waiting),
                if (data.random.isNotEmpty)
                  _buildAnimeSection('Rekomendasi Acak', data.random),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroCarousel(List<AnimeItem> items) {
    return Column(
      children: [
        SizedBox(
          height: 340,
          child: PageView.builder(
            itemCount: items.length,
            onPageChanged: (i) => setState(() => _heroIndex = i),
            itemBuilder: (_, i) {
              final item = items[i];
              return GestureDetector(
                onTap: () => _openDetail(item),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      XStreamImage(
                        primaryUrl: item.cover,
                        fallbackUrl: item.poster,
                        title: item.title,
                        fit: BoxFit.cover,
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xE60B0B12)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (item.genres.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                item.genres.take(3).join(' • '),
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            GradientButton(
                              label: 'Watch Now',
                              onPressed: () => _openDetail(item),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            items.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _heroIndex == i ? 18 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: _heroIndex == i
                    ? AppTheme.primaryAccent
                    : Colors.white24,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildAnimeSection(
    String title,
    List<AnimeItem> items, {
    VoidCallback? onSeeAll,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: onSeeAll ?? () => _openSectionList(title, items),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 215,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _buildCard(items[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildCard(AnimeItem item) {
    return GestureDetector(
      onTap: () => _openDetail(item),
      child: SizedBox(
        width: 125,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            XStreamImage(
              primaryUrl: item.poster,
              fallbackUrl: item.cover,
              title: item.title,
              width: 125,
              height: 165,
              borderRadius: BorderRadius.circular(14),
            ),
            const SizedBox(height: 6),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            Text(
              '${item.views} views',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionListScreen extends StatefulWidget {
  final String title;
  final List<AnimeItem> items;
  final String? endpoint;

  const SectionListScreen({
    super.key,
    required this.title,
    required this.items,
    this.endpoint,
  });

  @override
  State<SectionListScreen> createState() => _SectionListScreenState();
}

class _SectionListScreenState extends State<SectionListScreen> {
  static const _step = 30;
  static const _maxLimit = 100;
  final _api = ApiService();
  final _scroll = ScrollController();
  late final List<AnimeItem> _items = [...widget.items];
  int _limit = 0;
  bool _loading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) _loadMore();
    });
    _loadMore();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // API membatasi maksimal limit=100; di atas itu server mengembalikan HTTP 400.
  Future<void> _loadMore() async {
    final endpoint = widget.endpoint;
    if (endpoint == null || _loading || !_hasMore) return;
    if (_limit >= _maxLimit) {
      setState(() => _hasMore = false);
      return;
    }

    setState(() => _loading = true);
    try {
      final limit = (_limit + _step).clamp(1, _maxLimit);
      final result = await _api.getSection(endpoint, limit: limit);
      if (!mounted) return;
      final seen = _items.map((e) => e.id).toSet();
      final fresh = result.where((e) => seen.add(e.id)).toList();
      setState(() {
        _limit = limit;
        _items.addAll(fresh);
        _hasMore = result.length >= limit && limit < _maxLimit;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat daftar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      bottomNavigationBar: _loading ? const LinearProgressIndicator() : null,
      body: GridView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 14,
          childAspectRatio: 0.58,
        ),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final item = _items[i];
          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AnimeDetailScreen(
                    animeId: item.id,
                    initialAnime: item,
                  ),
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: XStreamImage(
                    primaryUrl: item.poster,
                    fallbackUrl: item.cover,
                    title: item.title,
                    width: double.infinity,
                    borderRadius: BorderRadius.circular(14),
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
      ),
    );
  }
}
