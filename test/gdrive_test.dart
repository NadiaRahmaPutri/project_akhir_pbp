import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_pbp/models/materi.dart';
import 'package:project_akhir_pbp/utils/gdrive.dart';

const _id = '1AbCdEfGhIjKlMnOpQrStUvWxYz';

void main() {
  group('Tautan Google Drive yang valid', () {
    test('file', () {
      final t = bacaGdrive(
          'https://drive.google.com/file/d/$_id/view?usp=sharing');
      expect(t?.jenis, JenisGdrive.file);
      expect(t?.label, 'File Google Drive');
    });

    test('file bentuk open?id= dan uc?id=', () {
      expect(bacaGdrive('https://drive.google.com/open?id=$_id')?.jenis,
          JenisGdrive.file);
      expect(
          bacaGdrive('https://drive.google.com/uc?export=download&id=$_id')
              ?.jenis,
          JenisGdrive.file);
    });

    test('folder, termasuk yang memuat /u/0/', () {
      expect(
          bacaGdrive('https://drive.google.com/drive/folders/$_id?usp=sharing')
              ?.jenis,
          JenisGdrive.folder);
      expect(
          bacaGdrive('https://drive.google.com/drive/u/0/folders/$_id')?.jenis,
          JenisGdrive.folder);
    });

    test('dokumen, spreadsheet, slide, dan formulir', () {
      expect(
          bacaGdrive('https://docs.google.com/document/d/$_id/edit')?.jenis,
          JenisGdrive.dokumen);
      expect(
          bacaGdrive('https://docs.google.com/spreadsheets/d/$_id/edit#gid=0')
              ?.jenis,
          JenisGdrive.spreadsheet);
      expect(
          bacaGdrive('https://docs.google.com/presentation/d/$_id/edit')?.jenis,
          JenisGdrive.slide);
      expect(
          bacaGdrive('https://docs.google.com/forms/d/e/$_id/viewform')?.jenis,
          JenisGdrive.formulir);
    });

    test('spasi di awal dan akhir diabaikan', () {
      expect(
          bacaGdrive('  https://drive.google.com/file/d/$_id/view  '), isNotNull);
    });
  });

  group('Tautan yang ditolak', () {
    test('bukan https', () {
      expect(bacaGdrive('http://drive.google.com/file/d/$_id/view'), isNull);
    });

    test('bukan dari Google', () {
      expect(bacaGdrive('https://www.dropbox.com/s/$_id/materi.pdf'), isNull);
      expect(bacaGdrive('https://youtube.com/watch?v=dQw4w9WgXcQ'), isNull);
    });

    test('menyamar sebagai alamat Google', () {
      expect(
          bacaGdrive('https://drive.google.com.palsu.com/file/d/$_id/view'),
          isNull);
      expect(
          bacaGdrive('https://palsu.com/drive.google.com/file/d/$_id/view'),
          isNull);
    });

    test('ID terlalu pendek atau tidak ada', () {
      expect(bacaGdrive('https://drive.google.com/file/d/pendek/view'), isNull);
      expect(bacaGdrive('https://drive.google.com/drive/my-drive'), isNull);
      expect(bacaGdrive('https://docs.google.com/'), isNull);
    });

    test('jenis dokumen Google yang tidak dikenal', () {
      expect(bacaGdrive('https://docs.google.com/unknown/d/$_id/edit'), isNull);
    });

    test('kosong atau bukan tautan', () {
      expect(bacaGdrive(''), isNull);
      expect(bacaGdrive('   '), isNull);
      expect(bacaGdrive('bukan tautan'), isNull);
    });
  });

  group('Materi dengan tautan Google Drive', () {
    test('tautan dibaca dan dirapikan', () {
      final m = Materi.fromMap({
        'id': 1,
        'judul': 'Struktur Data',
        'gdrive_url': '  https://drive.google.com/file/d/$_id/view  ',
      });
      expect(m.gdriveUrl, 'https://drive.google.com/file/d/$_id/view');
    });

    test('kosong atau tidak ada berarti null', () {
      expect(Materi.fromMap({'id': 1, 'judul': 'A', 'gdrive_url': '  '}).gdriveUrl,
          isNull);
      expect(Materi.fromMap({'id': 2, 'judul': 'B'}).gdriveUrl, isNull);
    });
  });
}
