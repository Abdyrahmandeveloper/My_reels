import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/search/domain/search_models.dart';
import 'package:my_reels/features/search/presentation/search_notifier.dart';

ExploreVideoTile _tile({
  String title = 'BigSur_Coast_4K.mp4',
  String folderName = 'Trips',
  List<String> hashtags = const [],
}) {
  return ExploreVideoTile(
    id: 'clip',
    title: title,
    thumbnail: const MediaImage.asset('assets/images/post_bigsur.png'),
    durationLabel: '00:24',
    categories: const ['demo_trips'],
    folderName: folderName,
    hashtags: hashtags,
  );
}

void main() {
  test('search matches tags with and without the hash sign', () {
    final tile = _tile(hashtags: const ['#sunset', '#roadtrip']);

    expect(exploreTileMatches(tile, 'sunset'), isTrue);
    expect(exploreTileMatches(tile, '#sunset'), isTrue);
    expect(exploreTileMatches(tile, 'road'), isTrue);
    expect(exploreTileMatches(tile, 'tokyo'), isFalse);
  });

  test('search still matches file names and folders', () {
    final tile = _tile();

    expect(exploreTileMatches(tile, 'bigsur'), isTrue);
    expect(exploreTileMatches(tile, 'trips'), isTrue);
    expect(exploreTileMatches(tile, ''), isTrue);
  });
}
