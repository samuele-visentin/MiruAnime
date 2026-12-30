import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_anime/logic/paged_list.dart';

void main() {
  test('loads one page after the other until the last', () async {
    final requested = <int>[];
    final list = PagedList<String>((page) async {
      requested.add(page);
      return (items: ['item $page'], maxPage: 2);
    });

    await list.refresh();
    await list.loadMore();
    await list.loadMore();

    expect(list.items, ['item 1', 'item 2']);
    expect(list.hasMore, isFalse);
    expect(requested, [1, 2]);
  });

  test('refresh replaces the items', () async {
    var version = 0;
    final list = PagedList<String>(
      (page) async => (items: ['v${++version}'], maxPage: 3),
    );

    await list.refresh();
    await list.loadMore();
    await list.refresh();

    expect(list.items, ['v3']);
    expect(list.page, 1);
  });

  test('reset loses the items at once', () async {
    final list = PagedList<int>((page) async => (items: [page], maxPage: 2));
    await list.refresh();
    await list.loadMore();
    final loading = list.reset();
    expect(list.items, isEmpty);
    expect(list.page, 0);

    await loading;
    expect(list.items, [1]);
    expect(list.hasMore, isTrue);
  });

  test('after an error the same page can be requested again', () async {
    var offline = false;
    final list = PagedList<int>((page) async {
      if (offline) throw Exception('offline');
      return (items: [page], maxPage: 3);
    });
    await list.refresh();

    offline = true;
    await list.loadMore();
    expect(list.error, isNotNull);
    expect(list.isLoading, isFalse);
    expect(list.items, [1]);

    offline = false;
    await list.retry();
    expect(list.error, isNull);
    expect(list.items, [1, 2]);
  });

  test('a refresh that fails keeps the items and can be repeated', () async {
    var offline = false;
    final list = PagedList<int>((page) async {
      if (offline) throw Exception('offline');
      return (items: [page], maxPage: 3);
    });
    await list.refresh();
    await list.loadMore();

    offline = true;
    await list.refresh();
    expect(list.items, [1, 2]);

    offline = false;
    await list.retry();
    expect(list.items, [1]);
  });

  test('does not request the same page twice', () async {
    var requests = 0;
    final list = PagedList<int>((page) async {
      requests++;
      return (items: [page], maxPage: 3);
    });
    await list.refresh();

    await Future.wait([list.loadMore(), list.loadMore()]);

    expect(requests, 2);
    expect(list.items, [1, 2]);
  });

  test('a page that arrives after a refresh is ignored', () async {
    final slow = Completer<({List<int> items, int maxPage})>();
    final list = PagedList<int>(
      (page) async => page == 2 ? slow.future : (items: [1], maxPage: 3),
    );
    await list.refresh();

    final more = list.loadMore();
    await list.refresh();
    slow.complete((items: [2], maxPage: 3));
    await more;

    expect(list.items, [1]);
    expect(list.isLoading, isFalse);
  });

  test('can be disposed during a request', () async {
    final answer = Completer<({List<int> items, int maxPage})>();
    final list = PagedList<int>((_) => answer.future);

    final request = list.refresh();
    list.dispose();
    answer.complete((items: [1], maxPage: 1));

    await expectLater(request, completes);
  });
}
