import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/search/presentation/recent_searches_notifier.dart';

void main() {
  setUp(() => LocalStore.instance.clear());

  test('recent searches keep the newest query first without duplicates', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(recentSearchesProvider.notifier);

    notifier.record('sunset');
    notifier.record('trips');
    notifier.record('#SUNSET');

    expect(container.read(recentSearchesProvider), ['#SUNSET', 'trips']);
  });

  test('recent searches are capped and can be cleared', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(recentSearchesProvider.notifier);

    for (var i = 0; i < 12; i++) {
      notifier.record('tag$i');
    }
    final recent = container.read(recentSearchesProvider);
    expect(recent.length, 8);
    expect(recent.first, 'tag11');

    notifier.clear();
    expect(container.read(recentSearchesProvider), isEmpty);
  });
}
