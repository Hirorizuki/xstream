import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/xstream_image.dart';
import '../../data/models/anime_model.dart';
import '../../data/services/api_service.dart';
import '../detail/anime_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  List<GenreItem> _genres = [];
  final Set<String> _selectedGenreIds = {};
  String _sort = 'views';

  final List<AnimeItem> _items = [];
  int _page = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  int _requestId = 0;

  static const List<String> _popularKeywords = [
    'One Piece',
    'Jujutsu Kaisen',
    'Naruto',
    'Demon Slayer',
    'Attack on Titan',
    'Bleach',
    'Solo Leveling',
  ];

  static const Map<String, String> _sortOptions = {
    'views': 'Populer',
    'newest': 'Terbaru',
    'favorites': 'Favorit',
  };

  @override
  void initState() {
    super.initState();
    _loadGenres();
    _fetchResults(reset: true);
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 300) {
      _fetchResults(reset: false);
    }
  }

  Future<void> _loadGenres() async {
    try {
      final list = await _api.getGenres();
      if (mounted) setState(() => _genres = list);
    } catch (_) {
      // Genre bersifat opsional; jangan blokir halaman search jika gagal
    }
  }

  Future<void> _fetchResults({required bool reset}) async {
    final requestId = ++_requestId;
    if (reset) {
      setState(() {
        _loadingMore = false;
        _loading = true;
        _error = null;
        _page = 0;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final targetPage = reset ? 0 : _page + 1;
      final res = await _api.exploreAnime(
        keyword: _searchCtrl.text.trim(),
        genreIds: _selectedGenreIds.toList(),
        sort: _sort,
        page: targetPage,
      );

      if (!mounted || requestId != _requestId) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(res.items);
        _page = res.page;
        _hasMore = res.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        if (reset) {
          _items.clear();
          _hasMore = false;
          _error = e.toString();
        }
        _loading = false;
        _loadingMore = false;
      });
      if (!reset) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat halaman berikutnya.')),
        );
      }
    }
  }

  void _applyKeyword(String kw) {
    _searchCtrl.text = kw;
    _fetchResults(reset: true);
  }

  void _toggleGenre(String id) {
    setState(() {
      if (_selectedGenreIds.contains(id)) {
        _selectedGenreIds.remove(id);
      } else {
        _selectedGenreIds.add(id);
      }
    });
    _fetchResults(reset: true);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Search',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _fetchResults(reset: true),
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'Cari judul anime...',
                hintStyle: const TextStyle(color: AppTheme.textSecondary),
                prefixIcon:
                    const Icon(Icons.search_rounded, color: AppTheme.textSecondary),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchCtrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close,
                            size: 18, color: AppTheme.textSecondary),
                        onPressed: () {
                          _searchCtrl.clear();
                          _fetchResults(reset: true);
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_rounded,
                          color: AppTheme.primaryAccent),
                      onPressed: () => _fetchResults(reset: true),
                    ),
                  ],
                ),
                filled: true,
                fillColor: AppTheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),

          // Popular search chips
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _popularKeywords.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final kw = _popularKeywords[i];
                return ActionChip(
                  label: Text(kw, style: const TextStyle(fontSize: 12)),
                  backgroundColor: AppTheme.surface,
                  side: BorderSide.none,
                  onPressed: () => _applyKeyword(kw),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Genre chips
          if (_genres.isNotEmpty)
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _genres.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final g = _genres[i];
                  final selected = _selectedGenreIds.contains(g.id);
                  return FilterChip(
                    label: Text(
                      g.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: selected ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppTheme.primary,
                    backgroundColor: AppTheme.surface,
                    checkmarkColor: Colors.white,
                    side: BorderSide.none,
                    onSelected: (_) => _toggleGenre(g.id),
                  );
                },
              ),
            ),

          // Sort row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_items.length} anime',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _sort,
                    dropdownColor: AppTheme.surface,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                    ),
                    items: _sortOptions.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text('Urutkan: ${e.value}'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null || val == _sort) return;
                      setState(() => _sort = val);
                      _fetchResults(reset: true);
                    },
                  ),
                ),
              ],
            ),
          ),

          // Results grid
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Gagal memuat hasil pencarian',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _fetchResults(reset: true),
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
    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'Anime tidak ditemukan.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return GridView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 10,
        childAspectRatio: 0.58,
      ),
      itemCount: _items.length + (_loadingMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i >= _items.length) {
          return const Center(child: CircularProgressIndicator());
        }
        final item = _items[i];
        return GestureDetector(
          onTap: () => _openDetail(item),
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
}
