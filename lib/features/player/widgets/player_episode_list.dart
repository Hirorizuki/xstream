import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../../core/theme/x_colors.dart';
import '../../../data/models/anime_model.dart';

/// Daftar episode di bawah pemutar: rentang per 50 dan grid nomor.
class PlayerEpisodeList extends StatefulWidget {
  const PlayerEpisodeList({
    super.key,
    required this.episodes,
    required this.currentId,
    required this.onSelected,
  });

  final List<EpisodeItem> episodes;
  final String currentId;
  final ValueChanged<EpisodeItem> onSelected;

  @override
  State<PlayerEpisodeList> createState() => _PlayerEpisodeListState();
}

class _PlayerEpisodeListState extends State<PlayerEpisodeList> {
  static const _pageSize = 50;
  bool _newestFirst = false;
  int? _page;

  double _number(EpisodeItem e) => double.tryParse(e.index) ?? 0;

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.episodes]..sort((a, b) => _newestFirst
        ? _number(b).compareTo(_number(a))
        : _number(a).compareTo(_number(b)));
    final pages = (sorted.length / _pageSize).ceil();
    final current = sorted.indexWhere((e) => e.id == widget.currentId);
    // Sebelum pengguna memilih, buka rentang berisi episode yang diputar.
    final page = (_page ?? (current < 0 ? 0 : current ~/ _pageSize))
        .clamp(0, pages > 0 ? pages - 1 : 0);
    final visible = sorted.skip(page * _pageSize).take(_pageSize).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Daftar Episode',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${sorted.length} episode',
                      style: const TextStyle(
                          color: XColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _newestFirst = !_newestFirst;
                _page = null;
              }),
              icon: const Icon(LucideIcons.arrow_up_down, size: 14),
              label: Text(_newestFirst ? 'Terbaru' : 'Terlama'),
            ),
          ],
        ),
        if (pages > 1) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < pages; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      selected: i == page,
                      label: Text(
                        '${sorted[i * _pageSize].index}–'
                        '${sorted[((i + 1) * _pageSize).clamp(1, sorted.length) - 1].index}',
                      ),
                      onSelected: (_) => setState(() => _page = i),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.55,
          ),
          itemCount: visible.length,
          itemBuilder: (_, i) {
            final episode = visible[i];
            final active = episode.id == widget.currentId;
            return Material(
              color: active ? XColors.primaryPurple : XColors.surfaceCard,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: active ? null : () => widget.onSelected(episode),
                child: Center(
                  child: Text(episode.index,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
