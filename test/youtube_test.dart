import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/utils/youtube.dart';

void main() {
  test('tautan YouTube yang valid menghasilkan ID video', () {
    expect(idYoutube('https://youtu.be/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(
      idYoutube('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
  });

  test('tautan selain YouTube, tanpa https, atau kosong ditolak', () {
    expect(idYoutube('http://youtu.be/dQw4w9WgXcQ'), isNull);
    expect(idYoutube('https://contoh.com/dQw4w9WgXcQ'), isNull);
    expect(idYoutube(''), isNull);
  });
}