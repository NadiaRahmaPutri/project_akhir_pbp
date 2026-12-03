import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_theme.dart';
import '../services/beranda_service.dart';
import '../services/kelas_service.dart';
import '../widgets/komponen_beranda.dart';
import 'analisis_soal_screen.dart';
import 'kelola_screen.dart';
import 'mahasiswa_kelas_screen.dart';
import 'nilai_kelas_screen.dart';

/// Beranda dosen: sapaan dan partisipasi kuis, daftar kelas dengan tombol
/// pintas (materi, kuis, mahasiswa, nilai), dan tombol buat kelas.
class BerandaDosen extends StatefulWidget {
  final String nama;

  const BerandaDosen({super.key, required this.nama});

  @override
  State<BerandaDosen> createState() => _BerandaDosenState();
}

class _BerandaDosenState extends State<BerandaDosen> {
  late Future<List<RingkasanKelasDosen>> _data =
      BerandaService.ringkasanDosen();

  void _segarkan() {
    setState(() {
      _data = BerandaService.ringkasanDosen();
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), duration: const Duration(seconds: 8)),
    );
  }

  Future<void> _buka(Widget layar) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => layar),
    );
    if (mounted) _segarkan();
  }

  Future<void> _buatKelas() async {
    final ctrl = TextEditingController();
    final nama = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat kelas baru'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama kelas / mata kuliah',
            hintText: 'Contoh: Basis Data - A',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    if (nama == null || nama.isEmpty) return;

    try {
      await KelasService.buatKelas(nama);
      if (!mounted) return;
      _pesan('Kelas dibuat. Pilih Mahasiswa lalu tempel daftar NIM.');
      _segarkan();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _pesan('Gagal membuat kelas: ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal membuat kelas. Periksa koneksi internet.');
    }
  }

  Future<void> _hapus(RingkasanKelasDosen k) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kelas?'),
        content: Text(
          'Kelas "${k.nama}" akan dihapus beserta anggota, materi, kuis, '
          'dan nilainya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    try {
      await KelasService.hapusKelas(k.kelasId);
      if (!mounted) return;
      _segarkan();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _pesan('Gagal menghapus kelas: ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal menghapus kelas. Periksa koneksi internet.');
    }
  }

  Widget _kartuKelas(RingkasanKelasDosen k) {
    final kelas = Kelas(id: k.kelasId, nama: k.nama);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, c) {
            final kiri = Row(
              children: [
                CincinProgres(nilai: k.partisipasi, ukuran: 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        k.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.teksGelap,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${k.jumlahMateri} materi · ${k.jumlahKuis} kuis · '
                        '${k.jumlahMahasiswa} mahasiswa',
                        style: const TextStyle(color: AppTheme.teksRedup),
                      ),
                      const Text(
                        'Lingkaran: partisipasi kuis',
                        style: TextStyle(
                          color: AppTheme.teksRedup,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final aksi = Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                ChipAksi(
                  label: 'Materi',
                  ikon: Icons.menu_book_outlined,
                  onTap: () => _buka(KelolaScreen(kelas: kelas, tabAwal: 0)),
                ),
                ChipAksi(
                  label: 'Kuis',
                  ikon: Icons.quiz_outlined,
                  aktif: true,
                  onTap: () => _buka(KelolaScreen(kelas: kelas, tabAwal: 1)),
                ),
                ChipAksi(
                  label: 'Mahasiswa',
                  ikon: Icons.how_to_reg_outlined,
                  onTap: () => _buka(MahasiswaKelasScreen(kelas: kelas)),
                ),
                ChipAksi(
                  label: 'Nilai',
                  ikon: Icons.groups_outlined,
                  onTap: () => _buka(NilaiKelasScreen(kelas: kelas)),
                ),
                ChipAksi(
                  label: 'Analisis',
                  ikon: Icons.insights_outlined,
                  onTap: () => _buka(AnalisisSoalScreen(kelas: kelas)),
                ),
              ],
            );

            final menu = PopupMenuButton<String>(
              tooltip: 'Lainnya',
              onSelected: (v) {
                if (v == 'hapus') _hapus(k);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'hapus', child: Text('Hapus kelas')),
              ],
            );

            if (c.maxWidth < 720) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [Expanded(child: kiri), menu]),
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: aksi),
                ],
              );
            }
            return Row(
              children: [
                Expanded(flex: 5, child: kiri),
                const SizedBox(width: 12),
                Expanded(flex: 6, child: aksi),
                menu,
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<RingkasanKelasDosen>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'Data beranda gagal dimuat. Periksa koneksi internet. '
                    'Jika baru memasang beranda baru, pastikan SQL Tahap 5 '
                    'sudah dijalankan di Supabase.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _segarkan,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final daftar = snapshot.data ?? [];
        final mahasiswa = daftar.fold<int>(0, (a, k) => a + k.jumlahMahasiswa);
        final target = daftar.fold<int>(0, (a, k) => a + k.target);
        final selesai = daftar.fold<int>(0, (a, k) => a + k.kuisSelesai);
        final partisipasi = target == 0
            ? 0.0
            : (selesai / target).clamp(0.0, 1.0).toDouble();

        return RefreshIndicator(
          onRefresh: () async {
            _segarkan();
            await _data;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              BannerSapaan(
                nama: widget.nama,
                judulKanan: 'Partisipasi kuis',
                subKanan: '${daftar.length} kelas · $mahasiswa mahasiswa',
                progres: partisipasi,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kelas saya',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.teksGelap,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _buatKelas,
                    icon: const Icon(Icons.add),
                    label: const Text('Buat kelas'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (daftar.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada kelas. Tekan "Buat kelas" untuk memulai.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final k in daftar) _kartuKelas(k),
            ],
          ),
        );
      },
    );
  }
}
