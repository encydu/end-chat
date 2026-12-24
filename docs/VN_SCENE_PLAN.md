# Rencana Pemasangan `vn_scene` (Visual Novel Scene) — END CHAT

Dokumen ini adalah rencana implementasi lengkap dan terstruktur untuk menambahkan
step cerita baru `vn_scene`: adegan bergaya visual novel (background layar penuh +
sprite karakter + kotak dialog) di dalam game chat END CHAT.

Tujuan dokumen: bisa dikerjakan bertahap tanpa error, tanpa merusak cerita/save yang
sudah ada, dan setiap tahap punya kriteria selesai yang terukur.

---

## 1. Ruang lingkup

### Termasuk (v1)
- Step baru `vn_scene` di `flow.json` (background, cast sprite, dialog berurutan).
- Overlay layar penuh `VnSceneOverlay` (desktop + mode phone).
- Integrasi engine, save/resume, validator, dokumentasi, dan terjemahan label UI.
- Satu adegan pilot untuk uji (pembuka "kenalan tidak sengaja").
- Efek ketikan (typewriter), klik/Spasi/Enter untuk lanjut, ganti ekspresi sprite.

### Tidak termasuk (fase 2 — jangan dikerjakan dulu)
- Pilihan (`choice`) di dalam scene — tetap pakai step `choice` biasa sesudah scene.
- Mode Auto / Skip / riwayat teks (backlog).
- Voice-over, animasi kamera kompleks, efek partikel.
- Sprite lebih dari 2 karakter sekaligus di layar.
- Integrasi ke Gallery sebagai "recollection scene".

### Prinsip desain
- **Reuse, bukan bikin jalur baru**: `vn_scene` memakai mekanisme `pending_scenes`
  yang sudah ada (sama seperti `scene`/`call`/`live_scene`), sehingga
  `can_advance()`, `nothing_can_move()`, `is_story_exhausted()`, `skip_blockers()`,
  dan snapshot save otomatis ikut menangani `vn_scene`.
- **Jangan pernah dead-end**: kalau aset hilang / overlay gagal dibuka, engine wajib
  tetap bisa lanjut (acknowledge otomatis), sama seperti `SceneOverlay` sekarang.
- **Chat tetap inti**: VN scene hanya untuk momen kunci (pembuka, kencan, konflik, ending).
- **Sumber teks cerita adalah Bahasa Indonesia** (`TextCatalog.SOURCE_LANGUAGE = "id"`, aturan `STORY_GUIDE`); locale lain memakai field ber-suffix `body_<lang>`/`label_<lang>`/`title_<lang>` bila ada dan fallback ke sumber ID. Label UI mengikuti 5 bahasa.

---

## 2. Perbandingan step adegan yang sudah ada

| Step | Fungsi | UI | Status di v1 |
|---|---|---|---|
| `scene` / `scene_end` | Gambar sinematik layar penuh + fade | `SceneOverlay` (warisan `CinematicOverlay`) | Ada, tanpa teks dialog |
| `call` | Adegan panggilan telepon + log | `CallOverlay` | Dipakai (Lucia, Hari 1) |
| `live_scene` | Siaran langsung: slide + kolom chat + kamera | `LiveSceneOverlay` + `LiveScenePlayer` | Engine siap, konten 0 |
| **`vn_scene` (baru)** | Tatap muka: bg + sprite + dialog box | `VnSceneOverlay` (baru) | Akan dibuat |

---

## 3. Kontrak data `vn_scene` (flow.json)

### 3.1 Skema
```json
{
  "id": "vn_quinn_001",
  "kind": "vn_scene",
  "bg": "res://assets/vn/bg_balcony_day.png",
  "cast": {
    "quinn_phone": {
      "side": "left",
      "sprites": {
        "neutral": "res://assets/vn/quinn_neutral.png",
        "smile": "res://assets/vn/quinn_smile.png",
        "shy": "res://assets/vn/quinn_shy.png"
      }
    }
  },
  "lines": [
    { "who": "narrator", "body": "Rain on the balcony rail. A door slides open across the street." },
    { "who": "quinn_phone", "expr": "smile", "body": "You're the one with the blue curtains, right?" },
    { "who": "mc", "body": "Depends who's asking." },
    { "who": "quinn_phone", "expr": "shy", "body": "Quinn. Third floor. I wave at you every morning." }
  ]
}
```

### 3.2 Aturan field
| Field | Wajib | Aturan |
|---|---|---|
| `id` | ya | unik global seperti step lain (prefix `vn_`) |
| `kind` | ya | `"vn_scene"` |
| `bg` | ya | path `res://...` yang file-nya ada di disk |
| `cast` | opsional | dictionary; key = id profil di `profiles.json` (harus ada). Nilai: `side` (`left`/`right`, default `left`) dan `sprites` (minimal 1 entri; semua path ada di disk) |
| `lines` | ya | array non-kosong; tiap baris: `body` (wajib, non-kosong), `who` (wajib: `"mc"`, `"narrator"`, atau id profil di `cast`/`profiles.json`), `expr` (opsional; harus kunci yang ada di `cast[who].sprites`) |
| `variant` | opsional | didukung otomatis oleh `_with_variant()` engine (sama seperti step lain) |

- Substitusi `{player}` dan `{mc_surname}` dilakukan di overlay (lihat §5.3),
  sama seperti `call`/`live_scene`.
- `who: "mc"` = pemain; `who: "narrator"` = narasi tanpa name plate.
- Teks baris adalah `body` polos (Bahasa Indonesia, sumber cerita; locale lain memakai `body_<lang>` bila diisi, fallback ke sumber ID), TIDAK memakai `media.json` supaya
  background/sprite tidak ikut ter-unlock di Gallery.
- Setelah `vn_scene` selesai, alur lanjut ke step berikutnya di blok yang sama
  (biasanya `choice`, `effect`, `message`, atau `route`).

### 3.3 Aturan penempatan di flow
- Boleh di blok cerita mana pun (main story maupun quest heroine).
- Jangan taruh `vn_scene` di blok `CH_GHOST*` (blok ghost dibaca `GhostlinkFeed`,
  bukan `StoryEngine.advance`).
- Satu blok sebaiknya maksimal 1 `vn_scene`; sesudahnya pakai `choice`/`route`
  ke blok lanjutan.
- Blok baru harus tetap bisa dijangkau dari `days[].start_block`, quest step,
  atau `route`/`activate` supaya tidak kena warning "unreachable block".

---

## 4. Perubahan engine — `src/domain/story_engine.gd`

### 4.1 Variabel baru
- `var vn_progress: Dictionary = {}` (per thread: `{"id": <step id>, "cursor": int}`).

### 4.2 `advance()`
- Baris ±517: ubah cabang
  `"scene", "scene_end", "call", "live_scene":`
  menjadi `"scene", "scene_end", "call", "live_scene", "vn_scene":`
  (blok yang sama: masukkan ke `pending_scenes[thread_id]`, emit `changed`, return).
- Tidak perlu inisialisasi khusus di `advance()`; progress dimulai dari 0 saat
  overlay dibuka / lewat helper.

### 4.3 Helper baru (meniru pola `live_*`, baris ±302–420)
- `func get_pending_vn(thread_id) -> Dictionary` → `pending_scenes.get(thread_id, {})`
  jika `kind == "vn_scene"`, else `{}`.
- `func vn_resume(thread_id) -> Dictionary` → `{"step": step, "cursor": int, "resume": bool}`.
  Cocokkan `vn_progress[thread]["id"]` dengan `step.id`; kalau beda, mulai dari 0.
- `func vn_progressed(thread_id, cursor: int) -> void` → clamp ke `[0, lines.size()]`,
  simpan, `changed.emit()`.
- `func finish_vn(thread_id)` → `vn_progress.erase(thread_id)`.

### 4.4 `acknowledge_scene()` (baris ±283)
- Untuk `kind == "vn_scene"`: `pending_scenes.erase(thread_id)` (sudah), tambah
  `vn_progress.erase(thread_id)`, lalu `changed.emit()` (sudah ada).
- Tidak meng-unlock media apa pun.

### 4.5 Save / restore
- `reset()`: tambah `vn_progress.clear()`.
- `snapshot()` (baris ±1310): tambah `"vn_progress": vn_progress`.
- `restore()` (baris ±1390): `vn_progress = data.get("vn_progress", {}).duplicate(true)`.
  Save lama tanpa key ini otomatis `{}` — aman, tidak perlu migrasi.
- `pending_scenes` sudah ikut tersimpan, jadi step yang sedang tampil ikut pulih.

### 4.6 Yang otomatis sudah benar (tidak perlu diubah, tapi wajib dites)
`can_advance()`, `nothing_can_move()`, `is_story_exhausted()`, `skip_blockers()`,
`story_is_idle()`, dan `next_stop_step()` sudah memblokir selama `pending_scenes`
berisi thread — perilaku ini berlaku juga untuk `vn_scene`.

---

## 5. Overlay baru — `src/ui/overlays/vn_scene_overlay.gd`

### 5.1 Dasar
```gdscript
class_name VnSceneOverlay
extends Control
signal progressed(cursor: int)
signal finished
signal closed
```
Jangan mewarisi `SceneOverlay`/`CinematicOverlay` (itu untuk gambar klik-tutup).
Pakai pola `LiveSceneOverlay` untuk struktur dan lifecycle.

### 5.2 API yang wajib ada
- `func configure(step: Dictionary, progress: Dictionary, text_of: Callable, story: StoryRepository) -> void`
  — menyimpan step, `cursor`, `lines`, `cast`, `bg`; `text_of` = callable dari
  `main.gd` untuk mengambil teks baris (termasuk substitusi nama pemain).
- `func set_compact_layout(enabled: bool) -> void` — mode phone.
- `var reduced_motion: bool = false` — matikan tween saat `UiPreferences.reduced_effects()`.
- `func current_cursor() -> int`, `func is_ending() -> bool`, `func close_scene() -> void`.

### 5.3 Struktur visual (node tree)
1. Root `Control` full rect, `mouse_filter = STOP`, z-index seperti overlay lain.
2. `Bg` — `TextureRect` full rect, `expand_mode = EXPAND_IGNORE_SIZE`,
   `stretch_mode = STRETCH_KEEP_ASPECT_COVERED`, `mouse_filter = IGNORE`.
3. `Sprites` — `Control` full rect, berisi `TextureRect` per cast (maks 2):
   - anchor bawah-kiri / bawah-kanan sesuai `side`, tinggi ±85% layar, jaga rasio.
   - `mouse_filter = IGNORE`, `texture_filter` mengikuti project.
   - ganti sprite = crossfade singkat (`modulate:a`) saat `expr` berubah; jika
     `reduced_motion` langsung ganti.
4. `Vignette` (opsional) — gradient gelap di bawah supaya teks terbaca.
5. `DialogueBox` — `PanelContainer` bawah, lebar ±86% layar, gaya dari `Design`/`UiKit`
   (selaras tema, ikut `HalloweenTheme` bila aktif):
   - `NamePlate` (nama dari `engine/repository.get_profile(who).name` via
     `TextCatalog.content_field`; sembunyikan untuk `mc`/`narrator`).
   - `Body` — `Label` autowrap, diisi oleh **typewriter** (`visible_characters` +
     timer di `_process`; saat `reduced_motion` langsung penuh).
   - `Indicator` — penanda "lanjut" (klik/Spasi/Enter/→).
6. Klik di mana saja / Spasi / Enter / → memanggil `next()`:
   - jika teks masih mengetik → tampilkan penuh dulu;
   - jika baris habis → emit `finished` (sekali saja), lalu `close_scene()`.

### 5.4 Teks & lokalisasi
- Teks baris diambil lewat `text_of.call(line, "body")`; di `main.gd`:
  ```gdscript
  func _vn_text(entry: Dictionary, field: String) -> String:
      var text := TextCatalog.content_field(entry, field, "")
      return text.replace("{player}", engine.player_first_name)\
          .replace("{mc_surname}", engine.player_last_name).strip_edges()
  ```
- Label UI memakai `TextCatalog.ui_text(key, fallback)`; tambahkan key ke 5 file
  `translations/*.json`:
  - `vn.tap_to_continue` ("Klik untuk lanjut" / "Click to continue")
  - `vn.narrator` (cadangan)
  - `vn.loading_bg` (opsional bila bg gagal dimuat)

### 5.5 Penanganan error (anti-dead-end)
- Jika `bg` gagal dimuat (`TextureProvider.load_texture` → null): tetap buka overlay
  dengan latar warna gelap; jangan crash.
- Jika sprite gagal dimuat: lewati sprite itu, dialog tetap jalan.
- Jika `lines` kosong: `finished.emit()` + `close_scene()` segera; `main.gd`
  acknowledge dan lanjut.
- `progressed` di-emit setiap baris maju (agar posisi tersimpan); `finished`
  hanya sekali (guard `_finished_sent`).

### 5.6 Input & fokus
- `_gui_input` untuk klik mouse (`InputEventMouseButton`, `MOUSE_BUTTON_LEFT`).
- `_unhandled_key_input` untuk `KEY_SPACE`, `KEY_ENTER`, `KEY_KP_ENTER`, `KEY_RIGHT`.
- Set `focus_mode = FOCUS_ALL` + `grab_focus()` di `_ready()`; lepas fokus saat ditutup.
- Jangan memakai `get_tree().paused` (game memakai pause manual).

---

## 6. Integrasi `src/main.gd`

Semua titik sentuh (wajib, jangan ada yang terlewat):

| Lokasi (perkiraan baris) | Perubahan |
|---|---|
| const preload (±30) | `const VnSceneOverlayScript = preload("res://src/ui/overlays/vn_scene_overlay.gd")` |
| var overlay (±114) | `var vn_overlay: VnSceneOverlay` (atau `Control`) |
| `_process()` (±306) | `held` dihitung juga saat `vn_overlay` valid, supaya `StoryContextScript.set_story_hold(true)` menahan auto-advance chat |
| `_on_engine_changed()` (±903) | panggil `_sync_vn_scene()` **sebelum** `_show_pending_scene()` (sama seperti `_sync_live_scene()`) |
| `_cinematic_on_screen()` (±925) | tambah `if vn_overlay != null and is_instance_valid(vn_overlay): return true` |
| `_cinematic_waiting()` (±933) | tambah cabang untuk `engine.get_pending_vn(id)` → return true (mencegah overlay lain muncul di atas VN) |
| `_show_pending_scene()` (±959) | tambahkan `"vn_scene"` ke daftar skip `["call", "live_scene"]` agar jalur `SceneOverlay` generik tidak pernah meng-acknowledge `vn_scene` |
| Fungsi baru `_sync_vn_scene()` | pola sama dengan `_sync_live_scene()`: cari thread dengan `get_pending_vn`; buka overlay bila belum ada (hormati flag `_cinematic_gate` / jalur `resume` seperti live); `configure(step, engine.vn_resume(thread), _vn_text, repository)`; sambungkan sinyal |
| Callback | `progressed` → `engine.vn_progressed(thread, cursor)`; `finished` → `engine.acknowledge_scene(thread)` lalu `engine.advance(thread)` bila `can_background_advance(thread, "")`; `closed` → kosongkan `vn_overlay` |
| Fungsi baru `_vn_text()` | lihat §5.4 |
| Fungsi baru `_drop_vn_overlay()` | `queue_free()` + reset variabel; panggil berdampingan dengan `_drop_live_overlay()` di `_skip_prologue()` (±1392) dan `_tester_jump()` (±1516) |
| `_check_ending()` | otomatis aman karena `_cinematic_on_screen()/_cinematic_waiting()` sudah mencakup VN |
| Mode phone | `overlay.set_compact_layout(preferences != null and preferences.is_phone())` dan tambahkan ke `_overlay_parent()` seperti live |

Aturan penting:
- Jangan panggil `engine.acknowledge_scene()` dua kali (guard `_vn_stepping` seperti
  `_live_stepping`).
- Saat `_rewinding` (skip prologue / tester jump), overlay VN harus ditutup dulu.
- `vn_overlay` disimpan di `_overlay_parent()`, `move_to_front()`.

---

## 7. Validator — `tools/validate_story.gd`

1. Tambah `"vn_scene"` ke `const KINDS` (baris ±16–21).
2. Di loop step (setelah cek `kind`), tambah blok validasi khusus `vn_scene`:
   - `lines` harus Array dan tidak kosong → error.
   - tiap baris: Dictionary; `who` wajib dan harus `"mc"`, `"narrator"`, atau id di
     `profiles.json` → error; `body` wajib non-kosong → error.
   - `bg` wajib, diawali `res://`, dan `FileAccess.file_exists(bg)` → error jika tidak.
   - `cast` (jika ada): tiap key harus ada di `profiles.json`; tiap nilai punya
     `sprites` Dictionary non-kosong; setiap path sprite harus ada di disk.
   - `expr` pada baris: jika `who` ada di `cast`, `expr` harus ada di
     `cast[who].sprites` → error; jika `who` tidak ada di `cast` dan `expr` diisi → warning.
   - Unknown keys di step atau di baris → warning (membantu menangkap typo seperti
     `expre`/`bgs` supaya "tidak ada kesalahan").
3. `_targets_of()` tidak perlu diubah (vn_scene tidak punya edge ke blok lain).
4. `_code_strings` (scan `src/**.gd`) otomatis mengenali path aset yang disebut di
   kode, jadi reachability aman.
5. Jalankan: `Godot --headless --path . --script tools/validate_story.gd` → harus
   `clean` (exit 0) sebelum dan sesudah menambah konten.

---

## 8. Dokumentasi — `docs/STORY_GUIDE.md`

- Tabel §4 "Step kinds": tambah baris `vn_scene` (`bg`, `cast`, `lines`).
- Tambah sub-bagian baru setelah §10.16 (livestream): "10.16b A visual-novel scene"
  berisi contoh JSON dan aturan §3.2 di atas.
- §10.18 daftar app: tidak berubah.
- Bagian §11 Pitfalls: tambah
  - "`vn_scene` bukan untuk blok `CH_GHOST*`."
  - "Aset VN tidak masuk `media.json` — taruh di `assets/vn/`."
  - "Jangan taruh file `vn_scene` di mode phone tanpa cek `set_compact_layout`."
- §12 Checklist: tambah
  - `[ ] Setiap vn_scene punya bg dan minimal satu sprite yang ada di disk`
  - `[ ] who di setiap baris valid dan expr cocok dengan sprites`
  - `[ ] vn_scene diikuti choice/route yang benar`

---

## 9. Aset — `assets/vn/`

- Struktur:
  ```
  assets/vn/
    bg_<lokasi>_<waktu>.png        (mis. bg_balcony_day.png)
    <karakter>_<ekspresi>.png      (mis. quinn_neutral.png, quinn_smile.png)
  ```
- Spesifikasi:
  - Background: 1600×900 (atau 1920×1080), PNG/JPG, target ≤ 600 KB setelah
    kompresi palet 256 warna seperti aset lain.
  - Sprite: PNG transparan ±900×1400, karakter menghadap depan, posisi mata/kepala
    konsisten antar ekspresi, tanpa teks/watermark, pakaian sopan (game tetap 18+).
  - Ekspresi minimum per heroine: `neutral`, `smile`, `shy`; opsional `sad`, `angry`.
- Alur impor: taruh file → `Godot --headless --path . --import` → `.import` dan
  `.ctex` ter-generate → jangan lupa commit `.import`-nya.
- Jangan menambah file ke `media.json` (agar tidak muncul di Gallery).
- Anggaran rilis: 4 heroine × (2 bg + 4 sprite) ≈ 24 file; mulai dari 1 karakter
  (3 bg/sprite) untuk pilot.

---

## 10. Urutan implementasi & kriteria selesai per fase

### Fase 0 — Persiapan (0,5 jam)
- Pastikan working tree bersih, branch `main`, validator & boot hijau.
- Selesai bila: `validate_story.gd` exit 0 dan `--headless --quit-after 120` exit 0.

### Fase 1 — Engine + validator (2–3 jam)
- Edit `src/domain/story_engine.gd` (§4) dan `tools/validate_story.gd` (§7).
- Selesai bila:
  - validator mengenali `vn_scene` (uji dengan 1 step contoh di folder test/sementara);
  - harness engine (lihat §11) membuktikan advance → pending → acknowledge → lanjut;
  - boot headless tetap exit 0.

### Fase 2 — Overlay UI (4–6 jam)
- Tulis `src/ui/overlays/vn_scene_overlay.gd` (§5).
- Selesai bila: overlay bisa dibuka manual di scene test dengan bg + sprite +
  dialog + typewriter + klik/Spasi, `reduced_motion` dan `set_compact_layout` jalan.

### Fase 3 — Integrasi main (2–3 jam)
- Edit `src/main.gd` (§6).
- Selesai bila: memulai `vn_scene` dari flow menampilkan overlay, menutupnya
  melanjutkan step berikutnya, tidak ada overlay lain menumpuk, auto-advance berhenti
  selama overlay terbuka, ending tidak muncul di tengah scene.

### Fase 4 — Save/resume & edge case (1–2 jam)
- `vn_progress` di snapshot/restore + tes: save di tengah scene → keluar → load →
  lanjut dari baris terakhir; uji bg/sprite hilang; uji lines kosong; uji rewind/jump
  (skip prologue & tester jump).

### Fase 5 — Aset + pilot (2–4 jam, tergantung aset)
- Buat 1 background + 3 sprite (pilot: Quinn balkon atau Lucia "salah kirim").
- Tulis 1 `vn_scene` pembuka di `flow.json` + blok sekitarnya.
- Selesai bila: validator clean, boot exit 0, adegan tampil utuh di desktop dan
  phone mode, teks `{player}` terganti.

### Fase 6 — Dokumentasi, label, commit (1 jam)
- Update `docs/STORY_GUIDE.md` (§8), tambahkan key `vn.*` ke 5 terjemahan (§5.4).
- `--headless --import` (jika ada aset baru), validator, boot, export build ulang
  untuk memastikan `.pck` tetap sehat.
- Commit terpisah: `feat(vn): ...` lalu push ke repo private.

---

## 11. Rencana pengujian

### 11.1 Otomatis
1. `Godot --headless --path . --script tools/validate_story.gd` → exit 0, `clean`.
2. `Godot --headless --path . --quit-after 120` → exit 0, log normal.
3. Harness sementara `verify_vn.gd` (`extends SceneTree`, hapus setelah dipakai):
   - muat repo + engine, `start_quest_step` atau `_route` ke blok ber-`vn_scene`,
     `advance` → assert `get_pending_vn(thread)` tidak kosong;
   - `vn_progressed(thread, 2)` → `snapshot()` → `reset()` → `restore()`
     → assert `pending_scenes` dan `vn_progress` kembali;
   - `acknowledge_scene(thread)` → `advance` → assert step berikutnya jalan dan
     `vn_progress` kosong;
   - uji `vn_progressed` dengan cursor di luar batas (negatif / > lines.size()) → clamp.
4. `Godot --headless --path . --export-release "Windows Desktop" "build/windows/END CHAT.exe"`
   → exit 0, cek `.pck` memuat aset `vn_scene` pilot.

### 11.2 Manual (checklist QA)
- [ ] Desktop: pembuka VN tampil (bg, sprite, name plate, teks).
- [ ] Klik / Spasi / Enter / → maju; saat mengetik, klik pertama menampilkan penuh.
- [ ] Ganti `expr` → sprite berganti halus; tanpa `reduced_motion` ada transisi.
- [ ] `reduced_motion` aktif → tanpa tween, teks langsung penuh.
- [ ] Mode phone: layout rapi, tidak terpotong, tombol tetap bisa diklik.
- [ ] `{player}` dan `{mc_surname}` terganti nama pemain.
- [ ] Setelah baris terakhir → overlay tutup → step berikutnya (choice/pesan) jalan.
- [ ] Save di tengah scene → keluar → Continue → lanjut dari baris yang sama.
- [ ] Buka Save/Load, Settings, atau rewind saat scene terbuka → tidak crash,
      overlay tertutup/tersusun benar.
- [ ] Tidak ada overlay lain (monolog/input/call/time jump/ending) muncul di atas VN.
- [ ] Chat thread lain tidak auto-advance selama VN terbuka.
- [ ] `bg` sengaja dihapus → scene tetap jalan tanpa crash (fallback warna gelap).
- [ ] Export build menjalankan scene pilot sama persis seperti di editor.

---

## 12. Risiko & mitigasi

| Risiko | Mitigasi |
|---|---|
| `vn_scene` di-acknowledge diam-diam oleh jalur `SceneOverlay` generik | Tambahkan ke skip-list `_show_pending_scene()` + `_cinematic_waiting()` |
| Auto-advance chat jalan saat VN terbuka | Masukkan `vn_overlay` ke kondisi `held` di `_process()` agar `story_hold` aktif |
| Overlay tumpang tindih (monolog/input/call) | `_cinematic_waiting()` return true selama pending vn; gate sama seperti live |
| Double acknowledge / double advance | Guard `_vn_stepping` di callback `main.gd` |
| Dead-end karena aset hilang | Fallback background gelap / lewati sprite; lines kosong → auto-finished |
| Save lama tidak punya `vn_progress` | `data.get("vn_progress", {})` — default aman |
| Scene rusak setelah rewind/jump | `_drop_vn_overlay()` di `_skip_prologue()` dan `_tester_jump()` |
| Typo field JSON (mis. `expre`) | Warning unknown keys di validator |
| Aset masuk Gallery tanpa sengaja | Simpan di `assets/vn/`, jangan daftarkan di `media.json` |
| Biaya art membengkak | Batasi pilot 1 karakter dulu; ekspresi minimum 3 |

---

## 13. Definition of Done ("tidak ada lagi kesalahan")

- [ ] Validator `clean` (exit 0) untuk `lucia_nier_ruth`.
- [ ] Headless boot exit 0.
- [ ] Harness engine VN lulus semua assertion.
- [ ] Semua item checklist QA manual di §11.2 tercentang.
- [ ] Export Windows berhasil dan scene pilot tampil di build.
- [ ] `docs/STORY_GUIDE.md` diperbarui; key `vn.*` ada di 5 bahasa.
- [ ] `git status` hanya berisi file yang direncanakan; commit & push ke `origin/main`.
- [ ] Tidak ada perubahan pada cerita lama yang membuat save lama rusak
      (`save_compatibility` tetap jalan).

---

## 14. Estimasi

| Fase | Estimasi waktu |
|---|---|
| 1. Engine + validator | 2–3 jam |
| 2. Overlay | 4–6 jam |
| 3. Integrasi main | 2–3 jam |
| 4. Save/resume + edge case | 1–2 jam |
| 5. Aset + pilot | 2–4 jam (aset bisa paralel) |
| 6. Dokumentasi + QA + export | 1–2 jam |
| **Total** | **±12–20 jam kerja** |

---

## 15. Integrasi time skip (appointment VN) — sudah diimplementasikan

- Quest step dengan `start_time` (mis. `20:00`) + `requirements` → tombol **Set up**
  di Quests (atau effect baru `{"effect":"arm_quest","args":{"quest":"<id>"}}`).
- Tombol jam `⏩ 20:00` memanggil `skip_ahead()` → `TimeJumpOverlay` →
  `_fire_due_quests()` me-route thread ke block appointment.
- Jika step pertama block adalah `vn_scene`: `main._on_quest_due()` menandai
  `_auto_vn_threads[thread]`; `_sync_vn_scene()` men-set `_cinematic_gate = true`
  dan membuka overlay otomatis setelah `cinematic` (time jump) selesai.
- Guard hari: `_fire_due_quests()` dan `skip_ahead()` hanya menambah `day` bila
  `day < repository.get_days().size()` (tidak pernah membuat day 3 tanpa data).
- Pilot: `quinn_date` ("Coffee at eight", `start_time: 20:00`, requirements
  `lnr_quinn_done`) → block `CH0_QUINN_DATE` (`vn_quinn_date_001`, bg senja
  `bg_balcony_evening.png`) → `lnr_quinn_date_done` → pesan penutup.
