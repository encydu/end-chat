# KEYHOLE — Rencana Mekanik & Implementasi

Dokumen perencanaan untuk fitur **Keyhole**: aplikasi pantau HP Lucia di cerita
`lucia_pilihan_sendiri`. Ditulis sebelum implementasi supaya mekanik, konten,
dan integrasi teknisnya jelas.

---

## 1. Tujuan & Prinsip Desain

**Tujuan**
- Memberi *hook* kuat di awal cerita (Hari 3): pembaca langsung punya pertanyaan
  "isi HP Lucia apa?" dan "apakah MC ketahuan?".
- Menjaga konflik tetap personal antara MC dan Lucia (tidak ada villain/tokoh baru).
- Menghidupkan pilihan pemain: informasi dari Keyhole membuka dialog/opsi baru dan
  punya risiko nyata.
- Memanfaatkan fitur game, bukan hanya chat.

**Prinsip**
1. **Baca arsip = instan.** Data yang sudah pernah dibuka bisa dibaca ulang kapan saja
   tanpa mini-game dan tanpa biaya.
2. **Ambil data terbaru = mini-game.** Hanya *Sync* untuk paket baru yang memicu
   teka-teki.
3. **Opsional.** Cerita tetap jalan tanpa membuka Keyhole. Jalur jujur punya reward
   sendiri (kepercayaan Lucia tumbuh lebih alami).
4. **Tidak ada hukuman permanen yang menjengkelkan.** Gagal mini-game menaikkan
   risiko, bukan membuang konten selamanya.
5. **Pembaca umum aman.** Isi HP berupa misteri personal (rencana pergi, draft pesan,
   foto lama) — bukan konten eksplisit.
6. **Melanggar privasi itu berat.** Meretas bukan tombol menang gratis; ada rasa
   bersalah, kecurigaan Lucia, dan konsekuensi cerita.

---

## 2. Loop Pemain

```
[HP Lucia tertinggal — Hari 3]
        │
        ▼
MC pasang Keyhole (nama samaran di HP Lucia: Notes)
        │
        ▼
Aplikasi Keyhole muncul di HP MC (awalnya kosong)
        │
        ▼
Cerita berjalan ──► event baru ──► "1 new packet · Sync"
                                        │
                                        ▼
                            Tekan Sync → MINI-GAME
                                        │
                     ┌──────────────────┴──────────────────┐
                     ▼                                     ▼
                  BERHASIL                               GAGAL
          paket terbuka (arsip)                  Suspicion naik, paket
          + info baru + opsi dialog              terkunci (bisa coba lagi
          + Suspicion naik sedikit               setelah event berikutnya)
                     │
                     ▼
          Baca ulang kapan saja = INSTAN
```

**State machine sederhana tiap paket:**
`locked` → (tersedia) `available` → (mini-game sukses) `unlocked` → (dibuka pemain) `read`
Gagal mini-game → tetap `available` + `suspicion` naik, bisa diulang nanti.

---

## 3. Aplikasi Keyhole (UI/UX)

### 3.1 Layar utama
- **Header:** `KEYHOLE` + subjudul `Mirror · Lucia's phone` + ikon lubang kunci.
- **Status bar:** baterai Lucia (flavor), sinyal, waktu sync terakhir,
  dan **Suspicion meter** (bilah kecil / ikon lubang kunci).
- **Daftar paket (kiri / atas):**
  - `Messages` (Pesan)
  - `Notes` (Catatan & draft)
  - `Gallery` (Foto)
  - `Call log` (Riwayat panggilan) — fase 2
  - `Location` (Aktivitas) — fase 2
  Tiap baris: judul, status (`Locked` / `1 new packet` / `Read` / `Encrypted`).
- **Panel isi (kanan / bawah):** isi paket yang dipilih — bisa dibaca instan.
- **Tombol Sync:** hanya aktif saat ada paket baru. Kalau tidak ada:
  `No new data · last sync 21:04`.

### 3.2 Layar mini-game (overlay di dalam app)
- Scrim gelap + kartu seperti layar kunci HP.
- Judul paket yang dituju, mis. `Sync · Messages (1 new packet)`.
- Slot PIN, keypad angka, tombol hapus, tombol `Unlock`, riwayat tebakan,
  indikator sisa percobaan, tombol `Hint` (jika ada petunjuk cerita).
- Indikator risiko kecil yang naik saat salah.
- Tombol `Put the phone down` untuk batal kapan saja (paket tetap terkunci).

### 3.3 Warna & nuansa
- Bedakan dari GhostLink (hijau matrix): Keyhole pakai **biru arang gelap**
  (`#0d1117` / `#161b22`) dengan aksen **amber keemasan** (`#f5b942`) dan teks terang.
- Nuansa: tenang, intim, agak menegangkan — bukan terminal hacker.
- Ikon: siluet lubang kunci dalam lingkaran (aset baru
  `assets/ui/icons/keyhole.png`).

### 3.4 Skala & layout
- Ikuti pola `ghostlink_screen.gd`: `setup(engine)`, `set_compact_layout(enabled)`,
  `phone_layout`, `_ui_scale()`, `_s()`, `_i()`.
- Support desktop window & phone mode; tombol besar di mode HP.
- Aksesibilitas: feedback mini-game jangan hanya warna (pakai simbol ●○ dan angka),
  hormati `UiPreferences.reduced_effects()` untuk animasi.

---

## 4. Mini-game: Detail & Rahasia Bikin Menarik

### 4.1 Mini-game inti (MVP): "PIN Crack"
Tebak PIN HP Lucia dengan petunjuk deduksi (gaya Mastermind ringan).

**Aturan MVP (Level 1 — 4 digit)**
- PIN 4 digit, **tanpa angka berulang** (lebih adil untuk pemula).
- Pemain memasukkan 4 digit lalu menekan `Unlock`.
- Umpan balik per tebakan:
  - `●` = angka benar, posisi benar
  - `○` = angka ada di PIN, posisi salah
  - Angka salah tidak ditandai
  - Ditulis juga dalam teks: `2 benar posisi · 1 salah posisi`
- Maksimal **4 percobaan** per sync.
- Riwayat tebakan tampil di layar (biar bisa deduksi).
- **Hint** (opsional): membuka satu posisi angka; butuh kunci/petunjuk cerita,
  menambah Suspicion.

**Kenapa deduksi lebih menarik dari progres bar**
- Pemain merasa *memecahkan*, bukan menunggu.
- Umpan balik tiap tebakan bikin penasaran "coba satu lagi".
- Risiko salah tebak langsung terasa (Suspicion naik, percobaan berkurang).

### 4.2 Tingkat kesulitan & variasi
| Level | Jenis | Detail | Dipakai di |
|---|---|---|---|
| 1 | PIN 4 digit | tanpa angka berulang, 4 percobaan | Packet 1 (Messages) |
| 2 | PIN 5 digit | boleh berulang, 5 percobaan, umpan balik tetap ●○ | Packet 2 (Notes) |
| 3 | Pattern Trace | hubungkan 4 titik di grid 3×3 sesuai pola; 3 percobaan, pola makin panjang | Packet 3 (Gallery) |
| 4 | Word/Phrase Fragment | susun 3–4 potongan kata jadi kalimat petunjuk (drag/tap urut) | Packet 4 (Call log) |

> MVP cukup Level 1 + 2 (PIN). Pattern Trace masuk fase 2 supaya tidak kebesaran,
> tapi strukturnya sudah disiapkan agar tiap paket bisa punya `puzzle.type` sendiri.

### 4.3 Elemen ketegangan (harus ada, jangan berlebihan)
- **Narasi penyerta di awal puzzle:** "Dia sedang di kamar mandi. Kamu punya
  waktu sebentar." — ketegangan datang dari cerita, bukan timer keras.
- **Event kejutan (scripted, bukan acak):** pada paket tertentu, di tengah puzzle
  muncul getaran/notifikasi: *"Lucia: kamu di mana?"* → pemain bisa langsung tutup
  atau lanjut (pilihan kecil, bukan fail otomatis).
- **Baterai Lucia** sebagai hiasan status (mis. `18%`) yang menambah rasa sempit;
  tidak perlu mekanik habis.
- **Risiko terlihat:** setiap salah tebak, meter Suspicion di layar naik + teks
  kecil ("She might notice.").

### 4.4 Umpan balik & "juice"
- Animasi tekan tombol keypad, suara klik halus, getar di mobile.
- Sukses: kunci terbuka, layar berubah jadi daftar pesan, bunyi konfirmasi lembut.
- Gagal tebakan: slot bergetar halus + baris feedback muncul; tidak menghukum
  dengan animasi panjang.
- Hindari animasi hack 12 detik ala GhostLink. Maksimal transisi 0.4–0.6 detik.
- `reduced_effects` → lewati animasi, tetap ada teks status.

### 4.5 Gagal & coba lagi (fail-forward)
- Salah tebak: `Suspicion += 5`.
- Percobaan habis: paket tetap `Encrypted`, `Suspicion += 10`; muncul pesan
  "Terlalu banyak percobaan. Coba lagi setelah kejadian berikutnya."
- Bisa diulang setelah pemain menutup app / memajukan cerita satu adegan.
  Tidak ada konten yang hilang permanen.
- Kode puzzle tetap sama sampai berhasil (biar deduksi tidak di-reset).

### 4.6 Yang wajib ada supaya mini-game tidak membosankan (checklist)
- [ ] Tujuan jelas dalam 1 kalimat ("Buka kunci untuk mengambil Messages terbaru").
- [ ] Ada informasi yang cukup untuk deduksi (bukan tebak-tebakan buta).
- [ ] Umpan balik informatif dan langsung terlihat.
- [ ] Ada taruhan/risiko yang terasa (Suspicion, percobaan, narasi).
- [ ] Kesulitan naik bertahap + variasi jenis puzzle.
- [ ] Gagal tidak menghukum berlebihan (bisa coba lagi, tidak kehilangan konten).
- [ ] Hadiah terasa layak: isi paket benar-benar menarik dan mengubah cerita.
- [ ] Tidak diulang tanpa alasan: hanya saat Sync paket baru.
- [ ] Bisa dibatalkan kapan saja tanpa kerugian besar.
- [ ] Cepat: satu sesi puzzle ±20–40 detik.

### 4.7 Yang harus dihindari
- Progress bar palsu / menunggu lama tanpa keputusan.
- Puzzle yang 100% untung-untungan tanpa petunjuk.
- Mengulang puzzle identik berkali-kali.
- Menjadikan meretas sebagai jalur yang selalu lebih baik dari jujur.
- Mereset Suspicion diam-diam tanpa konsekuensi cerita.

---

## 5. Suspicion (Risiko Ketahuan)

**Variabel:** `keyhole_suspicion` (0–100, disimpan di `engine.variables` /
`engine.flags` agar ikut snapshot).

| Aksi | Perubahan |
|---|---|
| Sync berhasil (paket baru terbuka) | +8 |
| Salah tebak PIN | +5 |
| Percobaan habis | +10 |
| Pakai Hint | +6 |
| Event cerita: memberi ruang / jujur | −10 s.d. −20 (lewat pilihan cerita) |
| Hapus aplikasi Keyhole | risiko berhenti, kunci jalur pantau |

**Ambang & efek cerita**
- `0–29` Aman. Tidak ada gejala.
- `30–59` Lucia menyebut HP-nya aneh sekali (baris varian di chat).
- `60–84` Lucia lebih waspada; beberapa baris hangat berganti dingin.
- `85–99` Peringatan: notifikasi mencurigakan; opsi `Delete Keyhole` muncul.
- `100` **Ketahuan** → event cerita bercabang:
  - `Confess` (mengaku) → konflik kepercayaan tapi ada jalan pulih.
  - `Deny` (menyangkal) → kepercayaan rusak, Lucia menarik diri lebih lama.
  - `Delete` (hapus diam-diam) → risiko berhenti, tapi ada ganjalan rahasia.

Suspicion bukan angka yang tampil menakutkan; ditampilkan sebagai bilah kecil
dengan label samar (`Calm` / `Uneasy` / `Suspicious` / `Danger`).

---

## 6. Konten Paket & Jadwal Cerita

**Pemicu:** Hari 3 sore — HP Lucia tertinggal saat dia minta bantuan memotong/
mengangkat kardus. MC mengembalikan HP-nya, tapi menyempatkan memasang Keyhole
(nama samaran `Notes`). Hari 3 malam lanjut ke adegan suara kardus yang sudah ada.

| Paket | Muncul | Isi | Fungsi cerita |
|---|---|---|---|
| **1 · Messages** | Hari 4/5 | Chat dengan "Rumah"/"Ibu" dan agen properti: sewa unit berakhir September, "tanggal itu tidak bisa diundur" | Hook utama: Lucia punya batas waktu / rencana pergi |
| **2 · Notes** | Hari 6/7 | Checklist "Rencana setelah September"; draft tak terkirim untuk MC: *"Jangan terlalu dekat denganku."* | Konflik batin; membuka opsi dialog menyinggung September |
| **3 · Gallery** | Hari 9/10 | 2 foto lama (rumah lama / keluarga / sebelum pindah) | Alasan dia pergi; memunculkan empati |
| **4 · Call log** | Hari 11/12 | Panggilan dari "Rumah" yang selalu ditolak; panggilan ke agen properti/kantor | Konfirmasi rencana pergi; memengaruhi pilihan Hari 12 & Chapter 2 |

**Aturan konten**
- Tiap paket minimal memberi **satu informasi baru + satu pilihan dialog baru**.
- Informasi dari Keyhole membuka opsi khusus di chat (lewat `branch` + blok pilihan
  terpisah, karena opsi `choice` tidak membaca requirement).
- Isi paket tidak pernah explicit; tetap PG-13, fokus misteri personal.
- Semua konten paket disimpan di data cerita, bukan hardcoded di kode.

### 6.1 Contoh format data
`content/stories/lucia_pilihan_sendiri/keyhole.json`:
```json
{
  "schema": 1,
  "packets": [
    {
      "id": "messages_1",
      "app": "messages",
      "title": "Messages",
      "subtitle": "Rumah & agen properti",
      "available_flag": "keyhole_packet_messages_1_available",
      "unlocked_flag": "keyhole_packet_messages_1_unlocked",
      "read_flag": "keyhole_packet_messages_1_read",
      "puzzle": { "type": "pin", "digits": 4, "unique": true, "attempts": 4 },
      "entries": [
        { "type": "divider", "label": "Rumah" },
        { "type": "message", "sender": "them", "name": "Rumah", "body": "Kamu sudah putuskan?" },
        { "type": "message", "sender": "them", "name": "Rumah", "body": "Tanggal itu tidak bisa diundur lagi." }
      ]
    }
  ]
}
```
Daftar paket dan puzzle dibaca runtime oleh layar Keyhole. Flag ketersediaan diset
dari `flow.json` lewat effect `set_flag`.

---

## 7. Integrasi Cerita dengan Pilihan

- **Hari 3:** pilihan pasang Keyhole saat mengembalikan HP:
  `Kembalikan langsung` → tidak ada Keyhole (jalur jujur; bisa dapat cerita
  dari Lucia sendiri nanti) vs `Pasang Keyhole diam-diam` → aplikasi muncul.
- **Hari 4–12:** `branch` di chat memeriksa flag: kalau MC sudah tahu isi paket,
  tersedia opsi untuk menyinggung/menyembunyikan info (mis. menyebut "September"
  dengan hati-hati, atau memilih pura-pura tidak tahu).
- **Chapter 2:** kalau keyhole masih terpasang & Suspicion tinggi, konflik
  kepercayaan meletus; kalau MC menghapus/mengaku lebih dulu, jalur rujuk lebih
  terbuka. Lucia tetap memakai "Anda" sampai akhir Ch2 (konsisten dengan revisi
  pacing lambat).
- **Jalur jujur harus tetap utuh:** tanpa Keyhole, pemain tetap bisa mencapai
  ending baik lewat percakapan biasa — hanya dengan ritme lebih lambat.

---

## 8. Arsitektur Teknis

### 8.1 File baru
| File | Isi |
|---|---|
| `src/apps/keyhole_screen.gd` | Layar aplikasi: daftar paket, arsip instan, tombol Sync, status & suspicion, memanggil overlay puzzle |
| `src/apps/keyhole_puzzle.gd` | Logika & UI mini-game (PIN 4/5 digit; fase 2 pattern) — bisa berupa Control full-rect di dalam app |
| `src/apps/keyhole_feed.gd` | Renderer isi paket (message, note, photo, divider) dengan palet Keyhole; bisa meniru pola `ghostlink_feed.gd` |
| `content/stories/lucia_pilihan_sendiri/keyhole.json` | Definisi paket + konten |
| `assets/ui/icons/keyhole.png` | Ikon aplikasi |

### 8.2 File yang diubah
| File | Perubahan |
|---|---|
| `src/shell/desktop/os_app_catalog.gd` | Tambah entri `"keyhole"` (title, icon, size, accent, order) |
| `src/main.gd` | Preload script; kasus `"keyhole"` di `_get_app_view`; `view.setup(engine)`; dukung `enable_app`/notification |
| `translations/{en,id,es,fr,pt_br}.json` | Key UI: `app.keyhole`, `keyhole.*` (tab, status, tombol, feedback puzzle, suspicion label) |
| `content/stories/lucia_pilihan_sendiri/flow.json` | Blok pemicu Hari 3 (`D3_HP`), flag ketersediaan paket, branch konsekuensi |
| `story.json` / `quests.json` / `path.json` | Judul/langkah bila Hari 3 berubah |
| `path.json` | `app_flags` untuk keyhole bila memakai link |
| `docs/STORY_GUIDE.md` (opsional) | Catatan singkat fitur app khusus cerita |

> `ghostlink_screen.gd` tidak disentuh. Keyhole adalah aplikasi terpisah,
> tidak memakai target hardcoded GhostLink.

### 8.3 State & save
Semua state persisten lewat `engine.flags` dan `engine.variables` agar otomatis
masuk `engine.snapshot()` (save/restore/rewind sudah menangani):
- `keyhole_installed` (flag)
- `keyhole_packet_<id>_available` / `_unlocked` / `_read` (flag)
- `keyhole_suspicion` (var 0–100)
- `keyhole_confessed` / `keyhole_deleted` / `keyhole_caught` (flag)
- `keyhole_hint_<id>` (flag)

State sementara (tebakan di tengah puzzle, animasi) tidak disimpan; kalau pemain
keluar saat puzzle, percobaan di-reset tapi kode tetap sama dan Suspicion dari
kesalahan sebelumnya sudah tersimpan.

### 8.4 Alur teknis mini-game
1. Pemain tekan `Sync` → `keyhole_screen` cek paket `available && !unlocked`.
2. Ambil konfigurasi puzzle paket → generate kode (acak per instalasi).
3. Tampilkan overlay puzzle (Control di dalam layar Keyhole, full-rect).
4. Tiap tebakan: hitung ●/○, tambah `suspicion` via `engine.variables` + emit
   `engine.changed` (agar auto-save & refresh).
5. Sukses: set `keyhole_packet_<id>_unlocked = true`, `suspicion += 8`,
   tutup overlay, tampilkan isi paket (instan).
6. Gagal habis: `suspicion += 10`, overlay menampilkan pesan gagal; bisa ditutup.

### 8.5 Integrasi input & tampilan
- Gunakan pola `ghostlink_screen.gd` untuk `_ui_scale`, `set_compact_layout`,
  rebuild saat ukuran berubah.
- `engine.changed` → refresh daftar paket (kecuali saat puzzle aktif).
- Hormati `UiPreferences.reduced_effects()`.
- `SoundPlayer` untuk klik/sukses/gagal jika tersedia; jangan wajib.

---

## 9. Balancing Angka Awal

| Parameter | Nilai awal |
|---|---|
| Suspicion awal | 0 |
| Sync sukses | +8 |
| Salah tebak | +5 |
| Percobaan habis | +10 |
| Pakai Hint | +6 |
| Threshold gejala | 30 / 60 / 85 / 100 |
| PIN MVP | 4 digit unik, 4 percobaan |
| PIN Level 2 | 5 digit, 5 percobaan |
| Durasi target 1 puzzle | 20–40 detik |
| Jumlah paket MVP | 3 (Messages, Notes, Gallery) |

Angka-angka ini dituning setelah playtest; target: gagal total (habis percobaan)
tidak lebih dari ~25% pada pemain baru, tapi tetap terasa menantang.

---

## 10. Rencana Pengujian

**Otomatis (headless Godot)**
- Validator cerita tetap `clean` (flag terpasang, blok valid).
- Simulasi: paket `available` → sync → unlocked → read; fail → suspicion naik;
  threshold memicu branch cerita yang benar.
- Save/restore: flag & var Keyhole bertahan; save lama tanpa flag tetap jalan.
- Semua jalur cerita (dengan/tanpa Keyhole) mencapai day_20 tanpa blok menggantung.

**Manual**
- Desktop window & phone layout: ukuran tombol keypad, scroll arsip, overlay pas.
- Alur mini-game: sukses, salah, habis percobaan, batal, hint, reduced effects.
- Baca arsip lama instan (tidak memicu puzzle).
- Tidak ada kebocoran info rahasia ke jalur karakter yang belum tahu.

---

## 11. Roadmap

**Fase 1 — MVP**
- App Keyhole + ikon + registrasi katalog/main/translations.
- Paket: Messages, Notes, Gallery (konten Hari 4–10).
- Mini-game PIN 4 digit + level 5 digit.
- Suspicion meter + threshold dasar + 1 event ketahuan.
- Integrasi Hari 3 (`D3_HP`) + branch opsi dialog Hari 4–12.
- Tes headless + manual.

**Fase 2 — Variasi & Poles**
- Pattern Trace & Word Fragment.
- Paket Call log + Location + update Chapter 2.
- Event ketegangan scripted ("Lucia: kamu di mana?") saat puzzle.
- Animasi & suara lebih kaya; pencapaian (achievement) Keyhole.
- Balancing berdasarkan playtest.

---

## 12. Keputusan yang Masih Terbuka (perlu konfirmasi)
1. **Jalur pasang Keyhole:** apakah pemain boleh menolak pasang sama sekali
   (jalur jujur tanpa Keyhole), atau selalu terpasang demi hook? (Rekomendasi: boleh menolak.)
2. **Isi paket Gallery:** perlu 2 gambar baru (foto lama Lucia) — apakah dibuat
   lewat generate_image atau memakai placeholder dulu?
3. **Chapter 2:** apakah Keyhole tetap aktif setelah Hari 12, atau kuncinya
   selesai di akhir Chapter 1 dan konsekuensinya saja yang terbawa?
4. **Judul/subjudul Hari 3:** "Ponsel yang tertinggal" vs tetap "Suara dari unit sebelah".
