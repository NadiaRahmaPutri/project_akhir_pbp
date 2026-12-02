import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Lingkaran progres dengan angka persen di tengah.
class CincinProgres extends StatelessWidget {
  /// 0.0 sampai 1.0
  final double nilai;
  final double ukuran;
  final double tebal;
  final String? label;

  const CincinProgres({
    super.key,
    required this.nilai,
    this.ukuran = 56,
    this.tebal = 6,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final v = nilai.isNaN ? 0.0 : nilai.clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: tebal,
              strokeCap: StrokeCap.round,
              backgroundColor: AppTheme.garis,
              color: AppTheme.biru,
            ),
          ),
          Text(
            label ?? '${(v * 100).round()}%',
            style: TextStyle(
              fontSize: ukuran * 0.25,
              fontWeight: FontWeight.w600,
              color: AppTheme.teksGelap,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol berbentuk pil. [aktif] membuatnya biru tua; [titik] menambah titik
/// putih sebagai penanda ada yang baru.
class ChipAksi extends StatelessWidget {
  final String label;
  final IconData ikon;
  final VoidCallback onTap;
  final bool aktif;
  final bool titik;

  const ChipAksi({
    super.key,
    required this.label,
    required this.ikon,
    required this.onTap,
    this.aktif = false,
    this.titik = false,
  });

  @override
  Widget build(BuildContext context) {
    final latar = aktif ? AppTheme.biru : AppTheme.biruMuda;
    final warna = aktif ? Colors.white : AppTheme.teksGelap;
    return Material(
      color: latar,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 16, color: warna),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: warna, fontWeight: FontWeight.w600),
              ),
              if (titik) ...[
                const SizedBox(width: 6),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: warna,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Logo kecil di bilah atas.
class LogoAplikasi extends StatelessWidget {
  const LogoAplikasi({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppTheme.biruMuda,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.auto_stories, color: AppTheme.biru, size: 22),
    );
  }
}

/// Banner sapaan biru muda dengan ringkasan dan lingkaran progres di kanan.
class BannerSapaan extends StatelessWidget {
  final String nama;
  final String judulKanan;
  final String subKanan;
  final double progres;

  const BannerSapaan({
    super.key,
    required this.nama,
    required this.judulKanan,
    required this.subKanan,
    required this.progres,
  });

  @override
  Widget build(BuildContext context) {
    final tampilNama = nama.isEmpty ? 'Pengguna' : nama;

    final sapaan = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Selamat datang kembali',
          style: TextStyle(color: AppTheme.teksRedup),
        ),
        const SizedBox(height: 4),
        Text(
          'Halo, $tampilNama',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.teksGelap,
              ),
        ),
      ],
    );

    final ringkasan = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              judulKanan,
              style: const TextStyle(color: AppTheme.teksRedup),
            ),
            Text(
              subKanan,
              style: const TextStyle(
                color: AppTheme.teksRedup,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(width: 14),
        CincinProgres(nilai: progres, ukuran: 66, tebal: 7),
      ],
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        color: AppTheme.bannerBiru,
        child: Stack(
          children: [
            Positioned(
              left: -36,
              bottom: -56,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(
                  color: Color(0x40A9C4EA),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: LayoutBuilder(
                builder: (context, c) {
                  if (c.maxWidth < 460) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sapaan,
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ringkasan,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: sapaan),
                      const SizedBox(width: 12),
                      ringkasan,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
