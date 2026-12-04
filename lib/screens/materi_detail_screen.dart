import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../models/latihan.dart';
import '../models/materi.dart';
import '../services/latihan_hasil_service.dart';
import '../utils/gdrive.dart';
import '../utils/nilai.dart';
import '../services/latihan_service.dart';
import '../utils/youtube.dart';
import 'latihan_kerjakan_screen.dart';

String _teksWaktu(int detik) {
  if (detik < 60) return '$detik detik';
  final menit = detik ~/ 60;
  final sisa = detik % 60;
  return sisa == 0 ? '$menit menit' : '$menit menit $sisa detik';
}

String _format(DateTime w) {
  final menit = w.minute.toString().padLeft(2, '0');
  return '${w.day}/${w.month}/${w.year} ${w.hour}:$menit';
}

class MateriDetailScreen extends StatelessWidget {
  final Materi materi;

  const MateriDetailScreen({super.key, required this.materi});

  @override
  Widget build(BuildContext context) {
    final url = materi.gambarUrl;
    final video = materi.videoUrl;
    final videoId = video == null ? null : idYoutube(video);
    final gdriveUrl = materi.gdriveUrl;
    final gdrive = gdriveUrl == null ? null : bacaGdrive(gdriveUrl);

    return Scaffold(
      appBar: AppBar(title: Text(materi.judul)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (url != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  url,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    height: 120,
                    color: const Color(0xFFE3EEFF),
                    alignment: Alignment.center,
                    child: const Text('Gambar tidak bisa dimuat'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (video != null && videoId != null) ...[
              _VideoPemutar(id: videoId, url: video),
              const SizedBox(height: 16),
            ],
            Text(
              materi.isi,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (gdrive != null) ...[
              const SizedBox(height: 20),
              _KartuGdrive(tautan: gdrive),
            ],
            const SizedBox(height: 24),
            _LatihanKartu(materi: materi),
          ],
        ),
      ),
    );
  }
}

/// Kartu tautan Google Drive (dokumen pendukung). Dibuka di tab baru.
class _KartuGdrive extends StatelessWidget {
  final TautanGdrive tautan;

  const _KartuGdrive({required this.tautan});

  IconData get _ikon => switch (tautan.jenis) {
        JenisGdrive.file => Icons.insert_drive_file_outlined,
        JenisGdrive.dokumen => Icons.description_outlined,
        JenisGdrive.spreadsheet => Icons.table_chart_outlined,
        JenisGdrive.slide => Icons.slideshow_outlined,
        JenisGdrive.formulir => Icons.assignment_outlined,
        JenisGdrive.folder => Icons.folder_open_outlined,
      };

  Future<void> _buka(BuildContext context) async {
    var ok = false;
    try {
      ok = await launchUrl(
        Uri.parse(tautan.url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan tidak bisa dibuka.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFE3EEFF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_ikon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          tautan.label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Materi pendukung • dibuka di tab baru'),
        trailing: const Icon(Icons.open_in_new),
        onTap: () => _buka(context),
      ),
    );
  }
}

/// Pemutar video yang tertanam langsung di halaman materi.
class _VideoPemutar extends StatefulWidget {
  final String id;
  final String url;

  const _VideoPemutar({required this.id, required this.url});

  @override
  State<_VideoPemutar> createState() => _VideoPemutarState();
}

class _VideoPemutarState extends State<_VideoPemutar> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
    videoId: widget.id,
    autoPlay: false,
    params: const YoutubePlayerParams(showFullscreenButton: true),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  Future<void> _bukaYoutube() async {
    final ok = await launchUrl(
      Uri.parse(widget.url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video tidak bisa dibuka.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: YoutubePlayer(
            controller: _controller,
            aspectRatio: 16 / 9,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _bukaYoutube,
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Tidak bisa diputar? Buka di YouTube'),
          ),
        ),
      ],
    );
  }
}

class _StatusLatihan {
  final List<Latihan> soal;
  final LatihanHasil? hasil;
  final int? waktu; // detik, null = tanpa batas

  const _StatusLatihan(this.soal, this.hasil, this.waktu);
}

/// Kartu latihan di bawah materi. Soal baru tampil setelah tombol ditekan.
class _LatihanKartu extends StatefulWidget {
  final Materi materi;

  const _LatihanKartu({required this.materi});

  @override
  State<_LatihanKartu> createState() => _LatihanKartuState();
}

class _LatihanKartuState extends State<_LatihanKartu> {
  late Future<_StatusLatihan> _future = _muatStatus();

  Future<_StatusLatihan> _muatStatus() async {
    final soal = await LatihanService.fetch(widget.materi.id);
    if (soal.isEmpty) return _StatusLatihan(soal, null, null);
    final hasil = await LatihanHasilService.fetchMilikku(widget.materi.id);
    final waktu = await LatihanHasilService.fetchWaktu(widget.materi.id);
    return _StatusLatihan(soal, hasil, waktu);
  }

  void _muat() {
    setState(() {
      _future = _muatStatus();
    });
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  String _ringkasan(_StatusLatihan s) {
    final waktu = s.waktu == null
        ? 'tanpa batas waktu'
        : 'waktu ${_teksWaktu(s.waktu!)}';
    return '${s.soal.length} soal • $waktu';
  }

  Future<void> _kerjakan(_StatusLatihan s) async {
    final mulai = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kerjakan latihan?'),
        content: Text(
          'Latihan ini hanya bisa dikerjakan sekali.\n'
          '${_ringkasan(s)}.\n\nMulai sekarang?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mulai'),
          ),
        ],
      ),
    );
    if (mulai != true || !mounted) return;

    try {
      await LatihanHasilService.mulai(widget.materi.id, s.soal.length);
    } on PostgrestException catch (e) {
      _pesan(e.code == '23505'
          ? 'Latihan ini sudah pernah dikerjakan.'
          : 'Gagal memulai latihan: ${e.message}');
      _muat();
      return;
    } catch (_) {
      _pesan('Gagal memulai latihan. Periksa koneksi internet.');
      return;
    }

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LatihanKerjakanScreen(
          materi: widget.materi,
          soal: s.soal,
          waktuDetik: s.waktu,
        ),
      ),
    );
    if (mounted) _muat();
  }

  Widget _kartu(_StatusLatihan s) {
    final h = s.hasil;
    final Widget isi;

    if (h == null) {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_ringkasan(s)),
          const SizedBox(height: 4),
          const Text('Hanya bisa dikerjakan sekali.'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _kerjakan(s),
            icon: const Icon(Icons.edit_note),
            label: const Text('Kerjakan latihan'),
          ),
        ],
      );
    } else if (h.selesaiDikerjakan) {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Latihan sudah dikerjakan.'),
          const SizedBox(height: 4),
          Text(
            'Nilai ${nilaiSeratus(h.benar ?? 0, h.total)} dari 100 '
            '(${h.benar ?? 0} dari ${h.total} soal benar)',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(_format(h.selesai!)),
        ],
      );
    } else {
      isi = const Text(
        'Latihan sudah dimulai tetapi belum selesai, dan tidak bisa diulang. '
        'Hubungi dosen untuk mereset.',
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Latihan', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            isi,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_StatusLatihan>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Card(
            child: ListTile(
              title: const Text('Latihan gagal dimuat'),
              trailing: TextButton(
                onPressed: _muat,
                child: const Text('Coba lagi'),
              ),
            ),
          );
        }
        final status = snapshot.data!;
        if (status.soal.isEmpty) return const SizedBox.shrink();
        return _kartu(status);
      },
    );
  }
}
