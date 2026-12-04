-- =====================================================================
-- Beranda mahasiswa: kuis dan latihan yang BELUM DIKERJAKAN tetap tampil
-- walau tenggatnya sudah lewat (ditandai "Terlambat"). Yang sudah selesai
-- dikerjakan tidak ikut. Jalankan SEKALI di Supabase > SQL Editor.
-- Tanda tangan fungsi sama, jadi aman menimpa versi lama.
-- =====================================================================
create or replace function public.tugas_aktif_saya()
returns table (
  jenis text,
  kelas_id bigint,
  kelas_nama text,
  ref_id bigint,
  judul text,
  buka_pada timestamptz,
  tutup_pada timestamptz,
  dimulai boolean,
  selesai boolean,
  nilai int
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare uid uuid := auth.uid();
begin
  if uid is null then
    return;
  end if;

  return query
  select 'kuis'::text,
         k.kelas_id,
         c.nama::text,
         k.id,
         k.judul::text,
         k.buka_pada,
         k.tutup_pada,
         (pk.id is not null),
         (pk.selesai_pada is not null),
         pk.skor
  from public.kuis k
  join public.kelas c on c.id = k.kelas_id
  join public.kelas_anggota a on a.kelas_id = k.kelas_id and a.user_id = uid
  left join public.percobaan_kuis pk
         on pk.kuis_id = k.id and pk.user_id = uid and pk.direset_pada is null
  where pk.selesai_pada is null

  union all

  select 'latihan'::text,
         m.kelas_id,
         c.nama::text,
         m.id,
         m.judul::text,
         null::timestamptz,
         m.latihan_tutup_pada,
         (h.id is not null),
         (h.selesai_pada is not null),
         case when h.selesai_pada is not null and h.total > 0
              then round(coalesce(h.benar, 0)::numeric / h.total * 100)::int
              else null end
  from public.materi m
  join public.kelas c on c.id = m.kelas_id
  join public.kelas_anggota a on a.kelas_id = m.kelas_id and a.user_id = uid
  left join public.latihan_hasil h on h.materi_id = m.id and h.user_id = uid
  where exists (select 1 from public.latihan l where l.materi_id = m.id)
    and h.selesai_pada is null;
end;
$$;
