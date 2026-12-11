import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/key_value_store.dart';

void main() {
  test('SharedPrefsStore persists across a new store over the same preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SharedPrefsStore(await SharedPreferences.getInstance());
    expect(first.read('k'), isNull);

    await first.write('k', '{"a":1}');
    expect(SharedPrefsStore(await SharedPreferences.getInstance()).read('k'), '{"a":1}');

    await first.remove('k');
    expect(first.read('k'), isNull);
  });

  test('MemoryStore behaves the same', () async {
    final store = MemoryStore({'x': '1'});
    expect(store.read('x'), '1');
    await store.write('x', '2');
    expect(store.read('x'), '2');
    await store.remove('x');
    expect(store.read('x'), isNull);
  });
}
