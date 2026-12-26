import 'package:flutter_test/flutter_test.dart';
import 'package:goccialu/update.dart';

void main() {
  Map<String, Object> release(int n, {String apk = 'Goccialu.apk'}) => {
    'tag_name': 'build-$n',
    'draft': false,
    'assets': [
      {
        'name': apk,
        'browser_download_url': 'https://github.com/x/$n',
        'size': 9,
      },
    ],
  };

  test('propone solo la versione più nuova', () {
    final list = [release(9), release(12), release(10)];
    expect(newestRelease(list, 9)!.build, 12);
    expect(newestRelease(list, 12), isNull);
    expect(newestRelease([release(20, apk: 'altro.apk')], 1), isNull);
    expect(newestRelease({'message': 'limite'}, 1), isNull);
  });
}
