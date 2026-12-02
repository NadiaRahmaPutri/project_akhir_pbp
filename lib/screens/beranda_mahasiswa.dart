import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/beranda_service.dart';
import '../services/kelas_service.dart';
import '../services/supabase_service.dart';
import '../utils/format_waktu.dart';
import '../widgets/komponen_beranda.dart';
import 'kuis_daftar_screen.dart';
import 'materi_detail_screen.dart';
import 'materi_list_screen.dart';
import 'siswa_kelas_screen.dart';

class _Data {
  final List<RingkasanKelasMhs> kelas;
  final List<TugasAktif> tugas;

  const _Data(this.kelas, this.tugas);
}

/// Beranda mahasiswa: sapaan dan progres belajar, daftar kelas (otomatis dari
/// NIM), serta kuis dan latihan yang masih berjalan.
class BerandaMahasiswa extends StatefulWidget {
  final String nama;
  final bool nimKosong;
  final VoidCallback onBukaAkun;

  const BerandaMahasiswa({
    super.key,
    required this.nama,
    required this.nimKosong,
    required this.onBukaAkun,
  });

  @override
  State<BerandaMahasiswa> createState() => _BerandaMahasiswaState();
}

class _BerandaMahasiswaState extends State<BerandaMahasiswa> {
  late Future<_Data> _data = _muat();

  Future<_Data> _muat() async {
    final kelas = await BerandaService.ringkasanMahasiswa();
    var tugas = <TugasAktif>[];
    try {
      tugas = await BerandaService.tugasAktif();
    } catch (_) {
      // Daftar tugas boleh kosong; kelas tetap ditampilkan.
    }
    return _Data(kelas, tugas);
  }

  void _segarkan() {
    setState(() {
      _data = _muat();
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _buka(Widget layar) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => layar),
    );
    if (mounted) _segarkan();
  }

  Future<void> _bukaTugas(TugasAktif t) async {
    final kelas = Kelas(id: t.kelasId, nama: t.kelasNama);
    if (t.adalahKuis) {
      await _buka(KuisDaftarScreen(kelas: kelas));
      return;
    }
    try {
      final daftar = await SupabaseService.fetchMateri(t.kelasId);
      final cocok = daftar.where((m) => m.id == t.refId).toList();
      if (!mounted) return;
      if (cocok.isEmpty) {
        _pesan('Materi tidak ditemukan.');
        return;
      }
      await _buka(MateriDetailScreen(materi: cocok.first));
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal membuka latihan. Periksa koneksi internet.');
    }
  }

  Widget _judul(String teks) {
    return Text(
      teks,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppTheme.teksGelap,
      ),
    );
  }

  Widget _kartuKelas(RingkasanKelasMhs k) {
    final kelas = Kelas(id: k.kelasId, nama: k.nama);
    final adaKuisAktif = k.kuisAktif > 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _buka(SiswaKelasScreen(kelas: kelas)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, c) {
              final kiri = Row(
                children: [
                  CincinProgres(nilai: k.progres, ukuran: 56),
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
                          '${k.jumlahMateri} materi · ${k.jumlahKuis} kuis',
                          style: const TextStyle(color: AppTheme.teksRedup),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final aksi = Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  ChipAksi(
                    label: 'Materi',
                    ikon: Icons.menu_book_outlined,
                    onTap: () => _buka(MateriListScreen(kelasId: k.kelasId)),
                  ),
                  ChipAksi(
                    label: 'Kuis',
                    ikon: Icons.quiz_outlined,
                    aktif: adaKuisAktif,
                    titik: adaKuisAktif,
                    onTap: () => _buka(KuisDaftarScreen(kelas: kelas)),
                  ),
                ],
              );

              if (c.maxWidth < 520) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [kiri, const SizedBox(height: 12), aksi],
                );
              }
              return Row(
                children: [
                  Expanded(child: kiri),
                  const SizedBox(width: 12),
                  aksi,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _statusTeks(TugasAktif t) {
    if (t.selesai) {
      return t.nilai == null ? 'Selesai' : 'Selesai • ${t.nilai}';
    }
    if (t.dimulai) return 'Belum selesai';
    final buka = t.bukaPada;
    if (t.adalahKuis && buka != null && buka.isAfter(DateTime.now())) {
      return 'Belum dibuka';
    }
    return 'Kerjakan';
  }

  String _waktuTeks(TugasAktif t) {
    final tutup = t.tutupPada;
    if (t.adalahKuis) {
      final buka = t.bukaPada;
      return 'Buka ${buka == null ? '-' : tglJam(buka)} • '
          'Tutup ${tutup == null ? '-' : tglJam(tutup)}';
    }
    return tutup == null ? 'Tanpa batas tanggal' : 'Tutup ${tglJam(tutup)}';
  }

  Widget _labelStatus(TugasAktif t) {
    final teks = _statusTeks(t);
    Color latar = AppTheme.biruMuda;
    Color warna = AppTheme.teksGelap;
    if (teks == 'Kerjakan') {
      latar = AppTheme.biru;
      warna = Colors.white;
    } else if (t.selesai) {
      latar = const Color(0xFFE3F4EC);
      warna = AppTheme.hijau;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        teks,
        style: TextStyle(
          color: warna,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _kartuTugas(TugasAktif t) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        isThreeLine: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.biruMuda,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            t.adalahKuis ? Icons.quiz_outlined : Icons.task_alt,
            color: AppTheme.biru,
          ),
        ),
        title: Text(
          t.judul,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${t.kelasNama} • ${t.adalahKuis ? 'Kuis' : 'Latihan'}\n'
          '${_waktuTeks(t)}',
        ),
        trailing: _labelStatus(t),
        onTap: () => _bukaTugas(t),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Data>(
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

        final d = snapshot.data!;
        final total = d.kelas.fold<int>(0, (a, k) => a + k.total);
        final selesai = d.kelas.fold<int>(0, (a, k) => a + k.selesai);
        final progres = total == 0 ? 0.0 : selesai / total;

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
                judulKanan: 'Progres belajar',
                subKanan: '${d.kelas.length} kelas aktif',
                progres: progres,
              ),
              if (widget.nimKosong) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('NIM belum diisi'),
                    subtitle: const Text(
                      'Isi NIM agar kelasmu muncul otomatis.',
                    ),
                    trailing: TextButton(
                      onPressed: widget.onBukaAkun,
                      child: const Text('Isi NIM'),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _judul('Kelas saya'),
              const SizedBox(height: 12),
              if (d.kelas.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada kelas untukmu. Kelas muncul otomatis '
                      'setelah dosen memasukkan NIM-mu ke daftar kelas.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final k in d.kelas) _kartuKelas(k),
              if (d.tugas.isNotEmpty) ...[
                const SizedBox(height: 12),
                _judul('Kuis dan latihan terbaru'),
                const SizedBox(height: 4),
                const Text(
                  'Hilang otomatis setelah kamu menyelesaikannya atau batas waktunya lewat.',
                  style: TextStyle(color: AppTheme.teksRedup),
                ),
                const SizedBox(height: 12),
                for (final t in d.tugas) _kartuTugas(t),
              ],
            ],
          ),
        );
      },
    );
  }
}
