import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/notifikasi_service.dart';
import '../utils/format_waktu.dart';
import '../widgets/error_view.dart';

/// Daftar notifikasi pengguna. Semua notifikasi ditandai dibaca saat dibuka.
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  late Future<List<Notifikasi>> _data = _muat();

  Future<List<Notifikasi>> _muat() async {
    try {
      await NotifikasiService.sinkron();
    } catch (_) {
      // Daftar tetap ditampilkan walau sinkronisasi tenggat gagal.
    }
    final daftar = await NotifikasiService.daftar();
    if (daftar.any((n) => !n.dibaca)) {
      try {
        await NotifikasiService.tandaiDibaca();
      } catch (_) {}
    }
    return daftar;
  }

  void _muatUlang() {
    setState(() {
      _data = _muat();
    });
  }

  IconData _ikon(String jenis) => switch (jenis) {
        'materi_baru' => Icons.menu_book_outlined,
        'kuis_baru' => Icons.quiz_outlined,
        'latihan_baru' => Icons.task_alt,
        'kelas_baru' => Icons.school_outlined,
        'kuis_segera' => Icons.alarm,
        'kuis_berakhir' || 'kuis_terlewat' => Icons.timer_off_outlined,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: FutureBuilder<List<Notifikasi>>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(onRetry: _muatUlang);
          }
          final daftar = snapshot.data ?? [];
          if (daftar.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada notifikasi.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _muatUlang();
              await _data;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: daftar.length,
              itemBuilder: (context, i) {
                final n = daftar[i];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.biruMuda,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_ikon(n.jenis), color: AppTheme.biru),
                    ),
                    title: Text(
                      n.judul,
                      style: TextStyle(
                        fontWeight:
                            n.dibaca ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${(n.isi ?? '').isEmpty ? '' : '${n.isi}\n'}'
                      '${tglJam(n.dibuat)}',
                    ),
                    isThreeLine: (n.isi ?? '').isNotEmpty,
                    trailing: n.dibaca
                        ? null
                        : Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppTheme.biru,
                              shape: BoxShape.circle,
                            ),
                          ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
