/// Jenis tautan Google Drive yang dikenali.
enum JenisGdrive { file, dokumen, spreadsheet, slide, formulir, folder }

/// Tautan Google Drive yang sudah divalidasi.
class TautanGdrive {
  final String url;
  final JenisGdrive jenis;

  const TautanGdrive(this.url, this.jenis);

  String get label => switch (jenis) {
        JenisGdrive.file => 'File Google Drive',
        JenisGdrive.dokumen => 'Dokumen Google',
        JenisGdrive.spreadsheet => 'Spreadsheet Google',
        JenisGdrive.slide => 'Slide Google',
        JenisGdrive.formulir => 'Formulir Google',
        JenisGdrive.folder => 'Folder Google Drive',
      };
}

final RegExp _idGdrive = RegExp(r'^[A-Za-z0-9_-]{10,}$');

/// Membaca dan memvalidasi tautan Google Drive. Hasilnya null bila tautan
/// bukan https, bukan dari drive.google.com atau docs.google.com, atau ID
/// file/foldernya tidak ditemukan.
///
/// Dikenali: drive.google.com/file/d/ID/view, /open?id=ID, /uc?id=ID,
/// /drive/folders/ID, serta docs.google.com untuk document, spreadsheets,
/// presentation, dan forms.
TautanGdrive? bacaGdrive(String teks) {
  final t = teks.trim();
  if (t.isEmpty) return null;

  final uri = Uri.tryParse(t);
  if (uri == null || uri.scheme != 'https') return null;

  final host = uri.host.toLowerCase();
  final bagian = uri.pathSegments.where((s) => s.isNotEmpty).toList();

  bool idValid(String? id) => id != null && _idGdrive.hasMatch(id);

  String? sesudah(String kunci) {
    final i = bagian.indexOf(kunci);
    return (i >= 0 && i + 1 < bagian.length) ? bagian[i + 1] : null;
  }

  if (host == 'drive.google.com') {
    if (bagian.contains('folders')) {
      return idValid(sesudah('folders'))
          ? TautanGdrive(t, JenisGdrive.folder)
          : null;
    }
    if (bagian.isNotEmpty && bagian.first == 'folderview') {
      return idValid(uri.queryParameters['id'])
          ? TautanGdrive(t, JenisGdrive.folder)
          : null;
    }
    if (bagian.contains('file') && idValid(sesudah('d'))) {
      return TautanGdrive(t, JenisGdrive.file);
    }
    if (bagian.isNotEmpty &&
        (bagian.first == 'open' || bagian.first == 'uc') &&
        idValid(uri.queryParameters['id'])) {
      return TautanGdrive(t, JenisGdrive.file);
    }
    return null;
  }

  if (host == 'docs.google.com') {
    if (bagian.isEmpty) return null;
    final JenisGdrive? jenis = switch (bagian.first) {
      'document' => JenisGdrive.dokumen,
      'spreadsheets' => JenisGdrive.spreadsheet,
      'presentation' => JenisGdrive.slide,
      'forms' => JenisGdrive.formulir,
      _ => null,
    };
    if (jenis == null) return null;

    var id = sesudah('d');
    if (id == 'e') id = sesudah('e'); // formulir: /forms/d/e/ID/viewform
    return idValid(id) ? TautanGdrive(t, jenis) : null;
  }

  return null;
}
