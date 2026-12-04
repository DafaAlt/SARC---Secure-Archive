<div align="center">

# 🔐 SARC — Secure Archive

### Ultra-compressed · AES-256 encrypted · Scrambled filename · Terminal-first

**Arsip terenkripsi yang hanya bisa dibuka kembali oleh script ini.**

**Created by [X-FA 404](https://github.com/x-fa404)**

[![Bash](https://img.shields.io/badge/bash-5.0%2B-blue?logo=gnu-bash&logoColor=white)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/platform-Termux%20%7C%20Linux%20%7C%20macOS-lightgrey)]()
[![Encryption](https://img.shields.io/badge/encryption-AES--256--CBC-red)]()
[![Compression](https://img.shields.io/badge/compression-xz%20--9e%20%7C%20zstd%20%7C%20gzip%20%7C%20bzip2-orange)]()
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen)]()
[![Author](https://img.shields.io/badge/author-X--FA%20404-purple)](https://github.com/x-fa404)

[Fitur](#-fitur) · [Instalasi](#-instalasi) · [Penggunaan](#-penggunaan) · [Cara Kerja](#-cara-kerja) · [Keamanan](#-keamanan) · [FAQ](#-faq) · [Roadmap](#-roadmap)

</div>

---

## 📖 Daftar Isi

- [Kenapa SARC?](#-kenapa-sarc)
- [Fitur](#-fitur)
- [Perbandingan dengan Tools Lain](#-perbandingan-dengan-tools-lain)
- [Persyaratan](#-persyaratan)
- [Instalasi](#-instalasi)
- [Penggunaan](#-penggunaan)
  - [Sintaks](#sintaks)
  - [Flag](#flag)
  - [Kompresor](#kompresor)
  - [Password](#password)
  - [Contoh](#contoh)
- [Output Contoh](#-output-contoh)
- [Cara Kerja](#-cara-kerja)
  - [Pipeline Kompresi](#pipeline-kompresi)
  - [Pipeline Ekstraksi](#pipeline-ekstraksi)
  - [Verifikasi Integritas](#verifikasi-integritas)
  - [Spesifikasi Format `.sarc`](#spesifikasi-format-sarc)
- [Keamanan](#-keamanan)
  - [Yang Dilindungi](#yang-dilindungi)
  - [Batasan](#batasan)
  - [Tips Keamanan Maksimal](#tips-keamanan-maksimal)
- [Benchmark](#-benchmark)
- [Use Case](#-use-case)
- [Integrasi dengan Tools Lain](#-integrasi-dengan-tools-lain)
- [Troubleshooting](#-troubleshooting)
- [FAQ](#-faq)
- [Roadmap](#-roadmap)
- [Berkontribusi](#-berkontribusi)
- [Lisensi](#-lisensi)
- [Disclaimer](#️-disclaimer)
- [Credits](#-credits)

---

## 💡 Kenapa SARC?

Tools arsip biasa seperti `zip`, `7z`, atau `tar` punya beberapa kelemahan untuk kebutuhan privasi:

| Masalah | Solusi SARC |
|---|---|
| Nama file asli terlihat oleh file manager | 🔐 Nama output = hash enkripsi dari nama asli |
| Format mudah dikenali (`unzip` langsung bisa) | 🎭 Ekstensi `.sarc` + header kustom — archiver umum gagal |
| Kompresi default kurang maksimal | 🗜️ `xz -9e` (LZMA2 extreme) = rasio terbaik di kelasnya |
| Password sering bocor lewat argumen | 🛡️ Default password = bisa diganti, ada catatan keamanan |
| Tidak ada verifikasi setelah kompresi | ✅ Auto-verify: decrypt → decompress → tar test |
| Rawan salah hapus source | 🗑️ `-h` dengan 5 safety check — tidak akan hapus jika arsip invalid |

SARC dirancang untuk **privasi praktis di terminal**, bukan untuk menggantikan solusi enterprise seperti VeraCrypt atau GnuPG. Cocok untuk: backup pribadi, transfer file antar device, menyimpan data sensitif di cloud.

---

## ✨ Fitur

### Inti

- 🗜️ **Ultra compression** — default `xz -9e` (LZMA2 extreme), rasio terbaik di kelasnya
- 🔐 **Enkripsi AES-256-CBC** via OpenSSL + PBKDF2 (salt otomatis)
- 🎭 **Nama file output dienkripsi** — nama asli tidak terlihat di filesystem
- 🪄 **Ekstensi samaran** `.sarc` — `tar`, `unzip`, `7z`, ZArchiver gagal mengenali
- 🛡️ **Header validasi** — file non-SARC langsung ditolak sebelum dekripsi

### Keamanan & Integritas

- ✅ **Auto-verifikasi integritas** — decrypt → decompress → `tar -t` setelah kompresi
- 🗑️ **Auto-hapus source** (`-h`) dengan **5 safety check**
- 🔒 **Fail-safe** — jika verifikasi gagal, source **TIDAK dihapus** meski `-h` aktif
- 🎯 **Deteksi korup** — `pipefail` menangkap kegagalan di semua tahap pipeline

### Ergonomi

- 📦 **Multi-kompresor**: `xz` | `zstd` | `gzip` | `bzip2` (pilih via argumen)
- ⚙️ **Auto-install dependensi** — khusus Termux via `pkg`
- 🔔 **Notifikasi Android** — via `termux-notification` (opsional)
- ⌨️ **Ctrl+C aman** — pembatalan bersih tanpa stuck
- 🔄 **Backward compatible** — file `.sarc` versi lama tetap bisa diekstrak
- 🎨 **Log berwarna** — level info/ok/warn/error terbedakan

---

## ⚔️ Perbandingan dengan Tools Lain

| Fitur | **SARC** | `zip -e` | `7z -p` | `tar + gpg` | VeraCrypt |
|---|---|---|---|---|---|
| Enkripsi isi | ✅ AES-256 | ⚠️ ZipCrypto/AES | ✅ AES-256 | ✅ GPG | ✅ AES-256 |
| Nama file tersembunyi | ✅ | ❌ | ❌ | ⚠️ (header tar terenkripsi) | ✅ |
| Kompresi ultra | ✅ xz -9e | ❌ | ⚠️ LZMA2 | ⚠️ (tergantung) | ❌ |
| Ekstensi samaran | ✅ `.sarc` | ❌ `.zip` | ❌ `.7z` | ❌ `.gpg` | ✅ (container) |
| Auto-verify | ✅ | ⚠️ Manual | ⚠️ Manual | ⚠️ Manual | ✅ |
| Auto-hapus source | ✅ `-h` | ❌ | ❌ | ❌ | ❌ |
| CLI native | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| Termux-friendly | ✅ | ⚠️ | ⚠️ | ✅ | ❌ |
| Tanpa root | ✅ | ✅ | ✅ | ✅ | ❌ |
| Install size | ~5 MB | ~1 MB | ~10 MB | ~10 MB | ~50 MB |

**Kesimpulan**: SARC unggul di **Termux/CLI** untuk **backup pribadi**. Untuk full-disk encryption atau threat model tingkat tinggi, gunakan **VeraCrypt** atau **GnuPG**.

---

## 📋 Persyaratan

| Kebutuhan | Versi | Keterangan |
|---|---|---|
| **Bash** | 5.0+ | Wajib |
| **OpenSSL** | 3.0+ | Paket Termux: `openssl-tool` |
| **tar** | GNU atau BusyBox | Umumnya sudah ada |
| **coreutils** | — | `base64`, `head`, `tail`, `tr`, `cut`, `wc`, `dirname`, `basename` |
| **Kompresor** | — | `xz-utils` (default), `zstd`, `gzip`, atau `bzip2` |
| **gawk** | — | Untuk hitung rasio kompresi |
| **findutils** | — | `find` untuk hitung file |

**Opsional:**
- `termux-api` + app **Termux:API** (dari F-Droid) → notifikasi Android

> 💡 Semua dependensi **di-install otomatis** saat pertama kali dijalankan (khusus Termux via `pkg`).

---

## 🚀 Instalasi

### Termux (Android)

```bash
pkg update && pkg upgrade -y
pkg install git -y
git clone https://github.com/x-fa404/sarc.git
cd sarc
chmod +x encrypt.sh

# (opsional) pasang Termux:API untuk notifikasi
pkg install termux-api -y
```

### Linux (Debian/Ubuntu)

```bash
sudo apt install git openssl tar xz-utils gawk findutils coreutils -y
git clone https://github.com/x-fa404/sarc.git
cd sarc
chmod +x encrypt.sh
```

### Linux (Arch)

```bash
sudo pacman -S git openssl tar xz gawk findutils coreutils
git clone https://github.com/x-fa404/sarc.git
cd sarc
chmod +x encrypt.sh
```

### macOS

```bash
brew install git openssl xz gawk findutils coreutils
git clone https://github.com/x-fa404/sarc.git
cd sarc
chmod +x encrypt.sh
```

> ⚠️ **Windows**: gunakan **WSL** atau **Git Bash**. Beberapa paket (`openssl`, `xz`) mungkin perlu di-install manual.

---

## 📖 Penggunaan

### Sintaks

```bash
encrypt.sh -compress <file|folder> [password] [compressor] [-h] [--no-verify]
encrypt.sh -extrack  <file.sarc>    [password]
```

### Flag

| Flag | Fungsi | Default |
|---|---|---|
| `-h` | **Hapus source** otomatis setelah kompresi + verifikasi sukses | nonaktif |
| `--no-verify` | Lewati verifikasi (lebih cepat, tapi `-h` otomatis tidak jalan) | nonaktif |
| `--help` | Tampilkan bantuan | — |

### Kompresor

Argumen ke-4 menentukan algoritma kompresi:

| Argumen | Perintah | Rasio | Kecepatan | RAM | Rekomendasi |
|---|---|---|---|---|---|
| `xz` ⭐ | `xz -9e` | **Paling kecil (~35% dari gzip)** | 🐢 Lambat | ~700 MB | File kecil (<500 MB), arsip final |
| `zstd` | `zstd --ultra -22 --long=27` | Hampir xz (~+5%) | ⚡ Cepat | ~128 MB | File besar, HP RAM terbatas |
| `bzip2` | `bzip2 -9` | Sedang | ⚡⚡ | ~8 MB | File teks, kompatibilitas |
| `gzip` | `gzip -9` | Besar | ⚡⚡⚡ | ~1 MB | Kecepatan prioritas, file kecil |

**Default**: `xz` (ultra)

### Password

- **Default**: `X-FA 404` — bisa dipakai tanpa argumen
- **Override**: tambahkan sebagai argumen ke-3
- ⚠️ **Tidak ada recovery** — jika lupa, file tidak bisa dibuka selamanya

### Contoh

#### Kompresi

```bash
# Dasar (password default, xz ultra)
bash encrypt.sh -compress /sdcard/folder

# Hapus source otomatis setelah sukses
bash encrypt.sh -compress /sdcard/folder -h

# Password custom + zstd (lebih cepat, tetap kecil)
bash encrypt.sh -compress /sdcard/folder "passwordku123" zstd

# Password custom + zstd + hapus source
bash encrypt.sh -compress /sdcard/folder "passwordku123" zstd -h

# Skip verifikasi (lebih cepat, tidak disarankan)
bash encrypt.sh -compress /sdcard/folder --no-verify

# Kompres satu file (bukan folder)
bash encrypt.sh -compress /sdcard/foto.jpg
```

#### Ekstraksi

```bash
# Auto-deteksi kompresor dari header
bash encrypt.sh -extrack /sdcard/abc123XYZ.sarc

# Dengan password custom
bash encrypt.sh -extrack /sdcard/abc123XYZ.sarc "passwordku123"

# Path absolut
bash encrypt.sh -extrack /home/user/backup/aB3xY9.sarc
```

---

## 📺 Output Contoh

### Kompresi + Verifikasi + Hapus Source

```
[14:30:01] encrypt.sh - Secure Archive v8
[14:30:01] Mode: -compress | Target: /sdcard/folder

[14:30:01] ═══ Cek Dependensi (kompresor: xz) ═══
[14:30:01]   ✓ openssl ditemukan
[14:30:01]   ✓ tar ditemukan
[14:30:01]   ✓ xz ditemukan
...

[14:30:02] ═══ Mulai Kompresi (ULTRA) ═══
[14:30:02] Target       : /sdcard/folder
[14:30:02] Password     : (default)
[14:30:02] Kompresor    : xz
[14:30:02] Mode hapus   : AKTIF
[14:30:02] Mode verify  : AKTIF

[14:30:02] ═══ Analisis Target ═══
[14:30:02] Tipe         : Direktori
[14:30:02] Jumlah file  : 142
[14:30:02] Total ukuran : 15.3 MB (16043212 byte)

[14:30:02] ═══ Membuat Nama Output Terenkripsi ═══
[14:30:02] Output       : /sdcard/g7Hx2Kp9...LzQ3a1.sarc

[14:30:02] ═══ Kompresi ULTRA (xz) + Enkripsi (aes-256-cbc) ═══
[14:30:02] Mode ultra = file paling kecil tapi LAMBAT. Sabar ya...
[14:30:02] Daftar file yang dikompres:
[14:30:02] ----------------------------------------
folder/
folder/photo1.jpg
folder/photo2.jpg
folder/dokumen.pdf
...
[14:30:49] ----------------------------------------
[14:30:49] Stream kompresi + enkripsi selesai

[14:30:49] ═══ Hasil Kompresi ═══
[14:30:49] ✓ Arsip dibuat : /sdcard/g7Hx2Kp9...LzQ3a1.sarc
[14:30:49]   Ukuran asli  : 15.3 MB
[14:30:49]   Ukuran arsip : 6.4 MB (6704210 byte)
[14:30:49]   Kompresi     : hemat 58.3%
[14:30:49]   Waktu        : 47 detik
[14:30:49]   Kompresor    : xz

[14:30:49] ═══ Verifikasi Integritas Arsip ═══
[14:30:49] Proses ini membaca ulang seluruh arsip (bisa memakan waktu).
[14:30:49]   Ukuran arsip : 6.4 MB (6704210 byte)
[14:30:49]   ✓ Header valid
[14:30:49]   Menguji dekripsi + dekompresi + listing tar...
[14:31:00] ✓ Verifikasi OK — 142 entri tervalidasi (11 detik)

[14:31:00] ═══ Hapus Source (-h aktif) ═══
[14:31:00] Menghapus source: /sdcard/folder
[14:31:00] ✓ Source berhasil dihapus.

[14:31:00] ═══ Ringkasan Akhir ═══
[14:31:00] ✓ Kompresi selesai
[14:31:00]   Arsip        : /sdcard/g7Hx2Kp9...LzQ3a1.sarc
[14:31:00]   Verifikasi   : OK ✓
[14:31:00]   Hapus source : source dihapus ✓
[14:31:00]   Total waktu  : 59 detik
```

### Saat Verifikasi Gagal (Arsip Korup)

```
[14:30:58] ═══ Verifikasi Integritas Arsip ═══
[14:30:58]   ✓ Header valid
[14:30:58]   Menguji dekripsi + dekompresi + listing tar...
[14:31:03] ✗ Verifikasi GAGAL — arsip korup atau password salah
[14:31:03] ════════════════════════════════════════════
[14:31:03]  VERIFIKASI GAGAL — ARSIP KORUP!
[14:31:03]  Source TIDAK dihapus (aman).
[14:31:03]  Arsip bermasalah: /sdcard/abc123.sarc
[14:31:03] ════════════════════════════════════════════
```

Notifikasi Android: `encrypt.sh: VERIFIKASI GAGAL ✗ — Arsip abc123.sarc korup! Source aman (tidak dihapus).`

---

## 🧠 Cara Kerja

### Pipeline Kompresi

```
┌────────────────────────────────────────────────────────────┐
│  1. Tulis header: "SECURE_ARCHIVE_V2 <kompresor>\n"        │
├────────────────────────────────────────────────────────────┤
│  2. tar -cvf - -C <dir> <basename>                         │
│         │ (kumpulkan file ke stream tar)                   │
│         ▼                                                  │
│  3. <kompresor> -9e / -22 / -9 (kompresi)                  │
│         │                                                  │
│         ▼                                                  │
│  4. openssl enc -aes-256-cbc -pbkdf2 -salt -pass <pwd>     │
│         │ (enkripsi stream)                                │
│         ▼                                                  │
│  5. > output.sarc  (tulis ke file)                         │
└────────────────────────────────────────────────────────────┘
```

**Catatan**: **nama file asli tidak disimpan** di header. Header hanya berisi versi format + tipe kompresor. Nama file asli tetap ada di dalam stream `tar` yang terenkripsi — jadi tidak bisa dibaca tanpa password.

### Pipeline Ekstraksi

```
┌────────────────────────────────────────────────────────────┐
│  1. Cek header (baris pertama):                            │
│     • "SECURE_ARCHIVE_V1"           → kompresor = gzip     │
│     • "SECURE_ARCHIVE_V2 <nama>"    → kompresor = <nama>   │
│     • Selain itu                    → tolak (exit 1)       │
├────────────────────────────────────────────────────────────┤
│  2. tail -n +2 file.sarc  (skip header)                    │
│         │                                                  │
│         ▼                                                  │
│  3. openssl enc -d -aes-256-cbc -pbkdf2 -pass <pwd>        │
│         │ (dekripsi; gagal di sini jika password salah)    │
│         ▼                                                  │
│  4. <kompresor> -d (dekompresi)                            │
│         │                                                  │
│         ▼                                                  │
│  5. tar -xvf - -C <input_dir>  (ekstrak)                   │
└────────────────────────────────────────────────────────────┘
```

### Verifikasi Integritas

Setelah kompresi, script **otomatis menjalankan ulang pipeline** (tanpa menulis ke disk) untuk memastikan arsip bisa dibaca kembali:

1. ✅ **File ada?** — `[ -f file ]`
2. ✅ **Ukuran ≥ 100 byte?** — cegah file kosong
3. ✅ **Header valid?** — cocok dengan `MAGIC_V1` atau `MAGIC_V2 *`
4. ✅ **Full pipeline test**: `tail | openssl -d | decompress | tar -t`
5. ✅ **Jumlah entri > 0?** — cegah arsip kosong yang tidak error

Jika salah satu gagal → **arsip dianggap korup**, source **tidak dihapus** (meskipun `-h` aktif), exit code 1.

### Spesifikasi Format `.sarc`

```
Byte 0..N:  Header ASCII, diakhiri newline (\n)
            Contoh: "SECURE_ARCHIVE_V2 xz\n"

Byte N+1..: Payload terenkripsi
            = openssl(AES-256-CBC, PBKDF2) dari:
              = kompresor(tar(isi file))

Struktur payload (sebelum enkripsi):
  Salt "Salted__" (8 byte, dari openssl)
  Salt value (8 byte)
  Ciphertext (AES-256-CBC, PKCS#7 padding)

Struktur payload (setelah dekripsi):
  Kompresi stream (xz/zstd/gzip/bzip2)
    → tar archive (format POSIX ustar)
      → berisi file/folder
```

**Magic header**:
| Versi | Header | Kompresor |
|---|---|---|
| V1 (legacy) | `SECURE_ARCHIVE_V1` | `gzip` (dipaksa) |
| V2 (sekarang) | `SECURE_ARCHIVE_V2 <nama>` | `xz` \| `zstd` \| `gzip` \| `bzip2` |

**Alasan format ini dipilih**:
- Header di plaintext → mudah validasi & deteksi versi
- Kompresor disimpan di header → tidak perlu trial-error saat ekstrak
- Salt dari OpenSSL → tidak perlu implementasi PBKDF2 manual

---

## 🔒 Keamanan

### Yang Dilindungi

| Aspek | Mekanisme |
|---|---|
| **Kerahasiaan isi** | AES-256-CBC + PBKDF2 (iterasi default OpenSSL, 10 000) |
| **Kerahasiaan nama file** | Nama file output = hash dari nama asli (di-hash via OpenSSL) |
| **Integritas** | Verifikasi pipeline + PKCS#7 padding check (OpenSSL) |
| **Deteksi archiver umum** | Ekstensi `.sarc` + header non-standar |
| **Brute-force resistance** | PBKDF2 (10k iterasi) + salt per file |

### Batasan

⚠️ **SARC bukan pengganti solusi enterprise.** Batasan yang harus dipahami:

- **Tidak authenticated encryption (GCM/ChaCha20-Poly1305)** — integritas dijaga lewat pipeline test, bukan MAC
- **PBKDF2 iterasi default** OpenSSL (10 000) — di bawah rekomendasi OWASP (600 000+ untuk SHA-256). Untuk keamanan lebih, override via env `OPENSSL_CONF` atau modifikasi script
- **Password default** (`X-FA 404`) = **celah keamanan** jika tidak diganti
- **Tidak ada forward secrecy** — password sama untuk semua arsip
- **Password di shell history** — jika diketik sebagai argumen
- **`rm -rf` standar** untuk `-h` — file bisa di-recover dengan tool forensik
- **Metadata timestamp** masih ada di dalam tar (terenkripsi)

### Tips Keamanan Maksimal

```bash
# 1. Selalu pakai password custom yang kuat (jangan default)
bash encrypt.sh -compress /sdcard/data "MyStr0ng!P@ssw0rd_2024" xz -h

# 2. Hapus shell history setelah kompresi data sensitif
history -c && history -w

# 3. Simpan password di password manager (Bitwarden, KeePass, dll.)
#    JANGAN di file teks biasa

# 4. Verifikasi file .sarc setelah transfer (via sha256sum)
sha256sum file.sarc > file.sarc.sha256
# Di tujuan:
sha256sum -c file.sarc.sha256

# 5. Untuk hapus permanen, edit delete_source() di script:
#    Ganti: rm -rf -- "$src"
#    Jadi:  find "$src" -type f -exec shred -u -n 3 {} + && rm -rf -- "$src"
#    (butuh: pkg install coreutils)
```

---

## 📊 Benchmark

**Test**: folder berisi campuran file (foto JPEG, dokumen PDF, teks, kode sumber), total **15.3 MB**, **142 file**.

| Kompresor | Flag | Ukuran Output | Rasio | Waktu | RAM Peak |
|---|---|---|---|---|---|
| **xz** ⭐ | `-9e` | **6.4 MB** | **58.3%** | 47 dtk | ~700 MB |
| **zstd** | `--ultra -22 --long=27` | 6.7 MB | 56.2% | 8 dtk | ~128 MB |
| **bzip2** | `-9` | 7.8 MB | 49.0% | 15 dtk | ~8 MB |
| **gzip** | `-9` | 9.9 MB | 35.3% | 3 dtk | ~1 MB |
| Tanpa kompresi | — | 15.3 MB | 0% | 1 dtk | ~1 MB |

**Device**: Android 12, Snapdragon 778G, RAM 8 GB, Termux.

**Rasio** = (1 − ukuran_arsip / ukuran_asli) × 100%.

**Catatan**:
- `xz -9e` **~3× lebih kecil dari gzip**, tapi **~15× lebih lambat** — trade-off untuk arsip final
- `zstd --ultra -22` adalah **sweet spot**: hampir sekecil xz, tapi ~6× lebih cepat dan hemat RAM
- File yang sudah terkompresi (JPEG, MP4, PDF terkompresi) **tidak akan banyak menyusut** — kompresi hanya efektif untuk teks, kode, log, database dump

---

## 🎯 Use Case

### 1. Backup Pribadi ke Cloud

```bash
# Backup folder foto, hapus source, upload ke Google Drive
bash encrypt.sh -compress /sdcard/DCIM "BackupPass!2024" xz -h
# → upload file .sarc hasil
```

### 2. Transfer File Sensitif via Chat

```bash
# File terlalu besar untuk email, chat tidak aman
bash encrypt.sh -compress /sdcard/dokumen-penting "MeetingPass2024" zstd
# → kirim .sarc via WhatsApp/Telegram
# → penerima harus punya script + password
```

### 3. Arsip Proyek

```bash
# Backup folder project, hapus source
bash encrypt.sh -compress ~/project "ProjectPass" xz -h
```

### 4. Simpan Konfigurasi Server

```bash
# Backup /etc, /home/user/.config, dll.
sudo bash encrypt.sh -compress /etc "ServerPass!2024" zstd -h
```

### 5. Arsip untuk Diarsipkan Jangka Panjang

```bash
# Data yang jarang diakses, prioritas ukuran kecil
bash encrypt.sh -compress /sdcard/arsip-2023 "ArsipTahunan2023" xz -h
```

---

## 🔗 Integrasi dengan Tools Lain

### Verifikasi Transfer via SHA-256

```bash
# Setelah kompresi
sha256sum backup.sarc > backup.sarc.sha256

# Transfer kedua file
scp backup.sarc backup.sarc.sha256 user@server:/backup/

# Di server, verifikasi
sha256sum -c backup.sarc.sha256
# → backup.sarc: OK
```

### Backup Otomatis (Cron di Termux)

```bash
# crontab -e
# Setiap hari jam 2 pagi, backup folder tertentu
0 2 * * * cd ~/sarc && bash encrypt.sh -compress /sdcard/Documents "AutoPass!2024" zstd -h >> ~/sarc/logs/backup.log 2>&1
```

### Upload ke Remote via `rsync` atau `rclone`

```bash
bash encrypt.sh -compress /sdcard/folder "Pass" xz
rclone copy /sdcard/*.sarc remote:backup/
```

### Alias Shell

Tambahkan ke `~/.bashrc`:

```bash
alias sarc='bash ~/sarc/encrypt.sh'
alias sarc-compress='bash ~/sarc/encrypt.sh -compress'
alias sarc-extract='bash ~/sarc/encrypt.sh -extrack'
```

Kemudian:

```bash
sarc-compress /sdcard/folder -h
sarc-extract /sdcard/abc123.sarc
```

---

## 🛠️ Troubleshooting

### `openssl: command not found`

```bash
pkg install openssl-tool -y
```

### `xz: command not found`

```bash
pkg install xz-utils -y
```

### `Permission denied` saat baca `/proc/stat`

Bukan error — Android 10+ memblokir akses `/proc/stat` untuk privasi. Sudah ditangani (monitor CPU dimatikan otomatis).

### `pv: command not found`

Versi terbaru (v8) tidak lagi memakai `pv`. Jika masih muncul error ini, kamu menjalankan versi lama — update ke v8.

### Arsip tidak bisa diekstrak: "Header tidak cocok"

Kemungkinan:
- File **bukan dibuat oleh SARC** (mungkin zip/rar/7z yang di-rename)
- File **korup saat transfer** (upload terpotong) — cek dengan `sha256sum`
- File **bukan SARC versi ini** (mungkin dari tools lain yang juga pakai `.sarc`)

### Verifikasi gagal setelah kompresi

- **Password salah?** — typo saat input
- **Disk penuh?** — `df -h`, cek kapasitas
- **Arsip korup** — file `.sarc` bermasalah, source **aman** (tidak dihapus)

### Notifikasi Android tidak muncul

Butuh **dua hal**:
1. Paket Termux: `pkg install termux-api`
2. App **"Termux:API"** dari **F-Droid** (bukan Play Store — versi baru sudah tidak support)

Jika salah satu tidak ada, notifikasi otomatis dimatikan (script tetap jalan normal).

### Ctrl+C tidak keluar

Versi terbaru (v8) sudah memperbaiki ini. Jika masih:
```bash
bash -x encrypt.sh -compress /sdcard/folder
```
untuk debug, atau kill paksa: `Ctrl+Z` lalu `kill %1`.

### File `.sarc` terlalu besar untuk dikirim

Belum ada fitur split di versi ini (lihat [Roadmap](#-roadmap)). Sementara bisa pakai:

```bash
# Kompres dulu
bash encrypt.sh -compress /sdcard/folder "Pass" zstd
# → hasil: abc123.sarc

# Split manual
split -b 100M abc123.sarc abc123.sarc.part.

# Gabung di tujuan
cat abc123.sarc.part.* > abc123.sarc
# → kemudian ekstrak normal
```

---

## ❓ FAQ

### Q: Apakah format `.sarc` sama dengan Nintendo SARC?

**Tidak.** Nintendo SARC adalah format arsip game (tidak terenkripsi, dibaca via library khusus). `.sarc` di project ini adalah format **kustom** yang dirancang khusus untuk enkripsi + penyamaran. Keduanya tidak kompatibel — ini bagian dari penyamaran.

### Q: Bisakah file `.sarc` dibuka tanpa script ini?

**Secara teknis bisa**, jika kamu tahu struktur formatnya:

```bash
tail -n +2 file.sarc | openssl enc -d -aes-256-cbc -pbkdf2 -pass pass:<password> | xz -d | tar -x
```

Tapi butuh **password yang benar** dan **pengetahuan struktur**. Tidak bisa "klik-buka" di file manager atau archiver.

### Q: Bagaimana kalau lupa password?

**Tidak bisa dibuka.** Tidak ada backdoor, tidak ada recovery. AES-256 dengan PBKDF2 dirancang persis untuk ini.

### Q: Bisa dipakai untuk file > 4 GB?

**Bisa**, tapi ada catatan:
- `xz -9e` butuh **~700 MB RAM** saat kompresi file besar
- Untuk file > 1 GB, gunakan **`zstd`** (hemat RAM, lebih cepat)
- Pastikan kapasitas disk mencukupi (arsip bisa sementara lebih besar saat kompresi berjalan)

### Q: Apakah `-h` bisa hapus permanen?

`-h` memakai `rm -rf` standar — **masih bisa di-recover** dengan tool forensik. Untuk hapus permanen:
```bash
# Edit fungsi delete_source() di script:
# Ganti baris:  rm -rf -- "$src"
# Jadi:         find "$src" -type f -exec shred -u -n 3 {} + && rm -rf -- "$src"
```

### Q: Bisa dipakai di Windows?

**Tidak langsung.** Windows butuh **WSL** atau **Git Bash**. Di Git Bash, beberapa perintah (`openssl`, `xz`) mungkin perlu di-install manual. Alternatif: jalankan SARC di WSL (Ubuntu) di Windows.

### Q: Apakah SARC aman untuk data bank / password / kunci kripto?

**Untuk data sangat sensitif**, gunakan:
- **VeraCrypt** (full-disk encryption, TCG Opal)
- **GnuPG** (dengan key dari hardware token)
- **age** (simple encrypted file)
- **KeePassXC** (password manager)

SARC cocok untuk **backup pribadi dengan privasi praktis** — bukan untuk melindungi dari penyerang dengan resource besar atau target yang ditargetkan secara spesifik.

### Q: Bagaimana cara ganti password default?

Ada dua cara:

**Cara 1 — override per pemakaian:**
```bash
bash encrypt.sh -compress /sdcard/folder "PasswordBaru123!"
```

**Cara 2 — ubah default di script:**
```bash
# Edit encrypt.sh, cari baris:
DEFAULT_PASSWORD="X-FA 404"

# Ganti dengan:
DEFAULT_PASSWORD="PasswordBaruSaya123!"
```

### Q: Apakah script ini open source?

Ya — **MIT License**. Bebas digunakan, dimodifikasi, didistribusikan. Lihat [LICENSE](LICENSE).

### Q: Bisa dipakai untuk backup otomatis harian?

Bisa — pakai **cron** atau **Termux:Boot** + script wrapper. Lihat [Integrasi dengan Tools Lain](#-integrasi-dengan-tools-lain).

---

## 🗺️ Roadmap

Fitur yang sudah direncanakan:

### v9 (next)
- [ ] `-list` — lihat isi arsip tanpa ekstrak (`tar -tf` setelah decrypt)
- [ ] `-split <size>` — pecah arsip besar otomatis (`.sarc.001`, `.sarc.002`)
- [ ] Prompt password interaktif (jika tidak ada di argumen) — **hindari shell history**

### v10
- [ ] `--exclude <pattern>` — skip file/folder tertentu (`.git`, `node_modules`, `*.tmp`)
- [ ] `--shred` — hapus permanen DoD 5220.22-M (3-pass overwrite)
- [ ] Multiple target: `encrypt.sh -compress file1.txt file2.txt folder/` dalam satu arsip

### v11+
- [ ] Resume kompresi yang terputus (`--resume`)
- [ ] Password dari file (`--passfile`)
- [ ] Config file (`~/.sarc.conf`) untuk default pribadi
- [ ] Progress bar (opsional, tanpa pv — pure bash)
- [ ] Authenticated encryption (GCM) — jika kompatibel dengan OpenSSL 3.0+
- [ ] Kompresor tambahan: `brotli`, `lz4`
- [ ] Docker image untuk CI/CD

**Punya ide fitur?** Buka [issue](https://github.com/x-fa404/sarc/issues) atau PR.

---

## 🤝 Berkontribusi

Pull request, issue, dan saran sangat diterima!

### Cara Berkontribusi

1. **Fork** repo
2. **Clone** fork kamu: `git clone https://github.com/<your-username>/sarc.git`
3. **Buat branch**: `git checkout -b feature/nama-fitur`
4. **Commit**: `git commit -m 'feat: tambah fitur X'` (format [Conventional Commits](https://www.conventionalcommits.org/))
5. **Push**: `git push origin feature/nama-fitur`
6. **Buka Pull Request** dengan deskripsi jelas

### Pedoman

- **Test di Termux** sebelum PR — mayoritas user SARC pakai Termux
- **Jaga bash 5.0+ compatibility** — jangan pakai sintaks bash 5.1+ kecuali diperlukan
- **Update README** jika menambah flag/fitur baru
- **Ikuti gaya kode** yang sudah ada (indent 4 spasi, `local` untuk variabel fungsi)
- **Sertakan contoh output** di PR description untuk fitur baru

### Melaporkan Bug

Buka [issue](https://github.com/x-fa404/sarc/issues) dengan info:
- Versi Termux / OS
- Versi bash (`bash --version`)
- Perintah yang dijalankan
- Output error (lengkap, dengan `bash -x` jika perlu)
- File `.sarc` (jika bisa dibagikan — **jangan sertakan data sensitif**)

---

## 📄 Lisensi

[MIT License](LICENSE) © 2024 **X-FA 404**

Bebas digunakan, dimodifikasi, dan didistribusikan. Lihat file [LICENSE](LICENSE) untuk detail.

---

## ⚠️ Disclaimer

Project ini disediakan **"as is"**, tanpa jaminan apa pun, tersurat maupun tersirat. Pengguna bertanggung jawab penuh atas:

- Data yang dienkripsi
- Keamanan password yang dipilih
- Legalitas penggunaan (jangan pakai untuk menyembunyikan konten ilegal)
- Kepatuhan terhadap hukum lokal (enkripsi mungkin dibatasi di beberapa negara)

Penulis **tidak bertanggung jawab** atas:
- Kehilangan data akibat lupa password
- Korupsi file akibat media penyimpanan rusak
- Penyalahgunaan tool untuk aktivitas ilegal
- Kerusakan perangkat atau data akibat penggunaan script

---

## 🙏 Credits

- **Created by [X-FA 404](https://github.com/x-fa404)** dengan ❤️
- Dibangun menggunakan **Bash**, **OpenSSL**, **xz**, **zstd**, dan **GNU tar**
- Terinspirasi dari kebutuhan backup terenkripsi di **Termux/Android**
- Terima kasih untuk komunitas [Termux](https://termux.dev/), [OpenSSL](https://www.openssl.org/), dan [XZ Utils](https://tukaani.org/xz/)
- Ikon dan badge dari [Shields.io](https://shields.io/)

---

<div align="center">

**[⬆ Kembali ke Atas](#-sarc--secure-archive)**

Dibuat dengan 🔐 oleh **X-FA 404** untuk privasi praktis di terminal.

<sub>© 2024 **X-FA 404** · [MIT License](LICENSE)</sub>

</div>