#!/usr/bin/env bash
# encrypt.sh - Secure Archive v8
# Fitur:
#   - Kompresi ULTRA (xz -9e default, bisa ganti zstd/gzip/bzip2)
#   - Enkripsi AES-256-CBC + password default "X-FA 404"
#   - Nama file output dienkripsi + ekstensi samaran .sarc
#   - Header validasi (SECURE_ARCHIVE_V2 <kompresor>)
#   - Notifikasi (termux-notification) saat sukses/gagal
#   - Auto-verifikasi integritas setelah kompresi
#   - Auto-hapus source dengan -h (setelah verify OK)
#   - Ctrl+C berfungsi (exit bersih)
#
# Usage:
#   bash encrypt.sh -compress <file|folder> [password] [compressor] [-h] [--no-verify]
#   bash encrypt.sh -extrack  <file.sarc>    [password]
#
# Flag:
#   -h           HAPUS source otomatis setelah kompresi + verifikasi sukses
#   --no-verify  Lewati verifikasi integritas
#   --help       Tampilkan bantuan
#
# Kompresor: xz (default, -9e ultra) | zstd | gzip | bzip2
# Password default: "X-FA 404"

set -euo pipefail

# ==================== KONFIGURASI ====================
MAGIC_EXT=".sarc"
MAGIC_V1="SECURE_ARCHIVE_V1"
MAGIC_V2="SECURE_ARCHIVE_V2"
CIPHER="aes-256-cbc"
DEFAULT_PASSWORD="X-FA 404"
DEFAULT_COMPRESSOR="xz"
MIN_VERIFY_SIZE=100
# ====================================================

# ==================== WARNA ====================
if [ -t 1 ]; then
    C_RESET='\033[0m'; C_INFO='\033[1;34m'; C_OK='\033[1;32m'
    C_WARN='\033[1;33m'; C_ERR='\033[1;31m'; C_STEP='\033[1;36m'; C_DIM='\033[2m'
else
    C_RESET=''; C_INFO=''; C_OK=''; C_WARN=''; C_ERR=''; C_STEP=''; C_DIM=''
fi
# ====================================================

# ---------- Logger ----------
ts() { date '+%H:%M:%S'; }
log()      { printf "${C_DIM}[%s]${C_RESET} %s\n" "$(ts)" "$*"; }
log_info() { printf "${C_DIM}[%s]${C_RESET} ${C_INFO}%s${C_RESET}\n" "$(ts)" "$*"; }
log_ok()   { printf "${C_DIM}[%s]${C_RESET} ${C_OK}%s${C_RESET}\n" "$(ts)" "$*"; }
log_warn() { printf "${C_DIM}[%s]${C_RESET} ${C_WARN}%s${C_RESET}\n" "$(ts)" "$*"; }
log_err()  { printf "${C_DIM}[%s]${C_RESET} ${C_ERR}%s${C_RESET}\n" "$(ts)" "$*" >&2; }
log_step() { printf "\n${C_STEP}[%s] ═══ %s ═══${C_RESET}\n" "$(ts)" "$*"; }

humanize() {
    local n="$1"
    if   [ "$n" -lt 1024 ];        then echo "${n} B"
    elif [ "$n" -lt 1048576 ];     then awk "BEGIN{printf \"%.1f KB\", $n/1024}"
    elif [ "$n" -lt 1073741824 ];  then awk "BEGIN{printf \"%.1f MB\", $n/1048576}"
    else                                awk "BEGIN{printf \"%.2f GB\", $n/1073741824}"
    fi
}

# ---------- Notifikasi ----------
notify() {
    local title="$1" content="$2"
    command -v termux-notification >/dev/null 2>&1 || return 0
    termux-notification \
        --title "$title" \
        --content "$content" \
        --priority high \
        --sound \
        2>/dev/null || true
}

# ---------- Auto-Install Dependensi ----------
ensure_pkg() {
    local cmd="$1" pkgname="$2"
    if command -v "$cmd" >/dev/null 2>&1; then
        log "  ✓ $cmd ditemukan"
        return 0
    fi
    log_warn "  ✗ '$cmd' tidak ada, memasang paket '$pkgname' ..."
    if ! command -v pkg >/dev/null 2>&1; then
        log_err "  'pkg' tidak tersedia. Pasang manual '$cmd' (paket: $pkgname)."
        return 1
    fi
    pkg install -y "$pkgname" >/dev/null 2>&1 || {
        pkg update -y >/dev/null 2>&1 || true
        pkg install -y "$pkgname" >/dev/null 2>&1 || true
    }
    if ! command -v "$cmd" >/dev/null 2>&1; then
        log_err "  Gagal memasang '$cmd' (paket: $pkgname)."
        return 1
    fi
    log_ok "  ✓ $cmd terpasang"
}

check_dependencies() {
    local compressor="$1"
    log_step "Cek Dependensi (kompresor: $compressor)"
    ensure_pkg openssl   openssl-tool
    ensure_pkg tar       tar
    ensure_pkg base64    coreutils
    ensure_pkg head      coreutils
    ensure_pkg tail      coreutils
    ensure_pkg tr        coreutils
    ensure_pkg cut       coreutils
    ensure_pkg dirname   coreutils
    ensure_pkg basename  coreutils
    ensure_pkg awk       gawk
    ensure_pkg find      findutils
    ensure_pkg wc        coreutils
    case "$compressor" in
        xz)    ensure_pkg xz    xz-utils ;;
        zstd)  ensure_pkg zstd  zstd ;;
        gzip)  ensure_pkg gzip  gzip ;;
        bzip2) ensure_pkg bzip2 bzip2 ;;
    esac
    if command -v termux-notification >/dev/null 2>&1; then
        log "  ✓ termux-notification ditemukan (notifikasi aktif)"
    else
        log "  ! termux-notification tidak ada (opsional, notifikasi dimatikan)"
    fi
}

usage() {
    cat <<EOF
Usage:
  $0 -compress <file|folder> [password] [compressor] [-h] [--no-verify]
  $0 -extrack  <file${MAGIC_EXT}>    [password]

Flag:
  -h           HAPUS source otomatis setelah kompresi + verifikasi sukses.
  --no-verify  Lewati verifikasi integritas (lebih cepat).
  --help       Tampilkan bantuan ini.

Kompresor (arg ke-4, default: ${DEFAULT_COMPRESSOR}):
  xz      → xz -9e    (ULTRA, paling kecil, lambat)   ⭐ default
  zstd    → zstd -22  (ultra, cepat, hampir sekecil xz)
  bzip2   → bzip2 -9  (sedang)
  gzip    → gzip -9   (paling cepat, ukuran besar)

Password default: "${DEFAULT_PASSWORD}"

Alur kompresi:
  1. Kompresi + enkripsi
  2. Verifikasi integritas (decrypt + decompress + tar test)
  3. Jika sukses & -h → hapus source
  4. Exit

Contoh:
  $0 -compress /sdcard/folder
  $0 -compress /sdcard/folder -h
  $0 -compress /sdcard/folder "passkhusus" zstd -h
  $0 -compress /sdcard/folder --no-verify
  $0 -extrack  /sdcard/abc123${MAGIC_EXT}
EOF
    exit 1
}

# ---------- Wrapper Kompresor ----------
compress_stream() {
    case "$1" in
        xz)    xz -9e ;;
        zstd)  zstd --ultra -22 --long=27 -q -c ;;
        gzip)  gzip -9 -c ;;
        bzip2) bzip2 -9 -c ;;
        *) log_err "Kompresor tidak dikenal: $1"; exit 1 ;;
    esac
}

decompress_stream() {
    case "$1" in
        xz)    xz -d -c ;;
        zstd)  zstd -d -q -c ;;
        gzip)  gzip -d -c ;;
        bzip2) bzip2 -d -c ;;
        *) log_err "Kompresor tidak dikenal: $1"; exit 1 ;;
    esac
}

# ---------- Verifikasi Integritas ----------
verify_archive() {
    local archive="$1" password="$2" compressor="$3"
    local V_START=$SECONDS

    log_step "Verifikasi Integritas Arsip"
    log_warn "Proses ini membaca ulang seluruh arsip (bisa memakan waktu)."

    if [ ! -f "$archive" ]; then
        log_err "✗ Arsip tidak ada: $archive"
        return 1
    fi

    local arc_size
    arc_size=$(wc -c < "$archive" 2>/dev/null || echo 0)
    if [ "$arc_size" -lt "$MIN_VERIFY_SIZE" ]; then
        log_err "✗ Arsip terlalu kecil (${arc_size} byte) — curiga korup"
        return 1
    fi
    log "  Ukuran arsip : $(humanize "$arc_size") ($arc_size byte)"

    local first_line
    first_line=$(head -n 1 "$archive")
    if [[ "$first_line" != "$MAGIC_V1" && "$first_line" != "$MAGIC_V2 "* ]]; then
        log_err "✗ Header tidak valid: '$first_line'"
        return 1
    fi
    log_ok "  ✓ Header valid"

    log "  Menguji dekripsi + dekompresi + listing tar..."

    local file_count=0
    local pipe_ok=false

    if file_count=$(tail -n +2 "$archive" \
        | openssl enc -d -"$CIPHER" -pbkdf2 -salt -pass pass:"$password" 2>/dev/null \
        | decompress_stream "$compressor" 2>/dev/null \
        | tar -tf - 2>/dev/null \
        | wc -l); then
        pipe_ok=true
    fi

    if [ "$pipe_ok" != true ]; then
        log_err "✗ Verifikasi GAGAL — arsip korup atau password salah"
        return 1
    fi

    file_count=$(echo "$file_count" | tr -d ' \n')
    if [ -z "$file_count" ] || [ "$file_count" -eq 0 ]; then
        log_err "✗ Verifikasi GAGAL — tidak ada entri dalam arsip"
        return 1
    fi

    local V_ELAPSED=$((SECONDS - V_START))
    log_ok "✓ Verifikasi OK — $file_count entri tervalidasi (${V_ELAPSED} detik)"
    return 0
}

# ---------- Hapus Source (safety) ----------
delete_source() {
    local src="$1" archive="$2"

    log_step "Hapus Source (-h aktif)"

    if [ ! -e "$src" ]; then
        log_warn "Source sudah tidak ada, skip."
        return 0
    fi
    if [ ! -f "$archive" ] || [ ! -s "$archive" ]; then
        log_err "Arsip tidak valid/kosong → BATAL hapus source."
        return 1
    fi
    if [ "$(cd "$(dirname "$src")" && pwd)/$(basename "$src")" = "$archive" ]; then
        log_err "Source = arsip, BATAL hapus."
        return 1
    fi
    case "$archive" in
        "$src"/*)
            log_err "Arsip berada di dalam source ($src) → BATAL hapus."
            return 1
            ;;
    esac
    if [ "$(wc -c < "$archive")" -lt "$MIN_VERIFY_SIZE" ]; then
        log_err "Arsip < ${MIN_VERIFY_SIZE} byte → BATAL hapus source."
        return 1
    fi

    log_warn "Menghapus source: $src"
    if rm -rf -- "$src"; then
        log_ok "✓ Source berhasil dihapus."
        return 0
    else
        log_err "Gagal menghapus source (permission?)."
        return 1
    fi
}

# ---------- Kompresi ----------
do_compress() {
    local input="$1" password="$2" compressor="$3"
    local delete_mode="$4" verify_mode="$5"
    local START=$SECONDS

    log_step "Mulai Kompresi (ULTRA)"
    log_info "Target       : $input"
    if [ "$password" = "$DEFAULT_PASSWORD" ]; then
        log "Password     : (default)"
    else
        log "Password     : (custom)"
    fi
    log "Kompresor    : $compressor"
    if [ "$delete_mode" = true ]; then
        log_warn "Mode hapus   : AKTIF"
    else
        log "Mode hapus   : (nonaktif)"
    fi
    if [ "$verify_mode" = true ]; then
        log "Mode verify  : AKTIF"
    else
        log_warn "Mode verify  : DILEWATI (--no-verify)"
    fi

    if [[ ! -e "$input" ]]; then
        log_err "Target tidak ditemukan: $input"
        exit 1
    fi

    local abs_input input_dir base_name
    abs_input="$(cd "$(dirname "$input")" && pwd)/$(basename "$input")"
    input_dir="$(dirname "$abs_input")"
    base_name="$(basename "$abs_input")"

    # --- Analisis target ---
    log_step "Analisis Target"
    local size_bytes file_count="-"
    if [ -d "$abs_input" ]; then
        log "Tipe         : Direktori"
        file_count=$(find "$abs_input" -type f 2>/dev/null | wc -l | tr -d ' ')
        size_bytes=$(du -sk "$abs_input" 2>/dev/null | awk '{print $1*1024}')
    else
        log "Tipe         : File biasa"
        size_bytes=$(wc -c < "$abs_input" 2>/dev/null || echo 0)
    fi
    [ -z "$size_bytes" ] && size_bytes=0
    log "Jumlah file  : $file_count"
    log "Total ukuran : $(humanize "$size_bytes") ($size_bytes byte)"

    # --- Nama output terenkripsi ---
    log_step "Membuat Nama Output Terenkripsi"
    local encrypted_name
    encrypted_name=$(printf '%s' "$base_name" \
        | openssl enc -"$CIPHER" -pbkdf2 -salt -pass pass:"$password" -base64 \
        | tr -d '\n' | tr '/+' '_-' | cut -c1-40)
    local output_file="${input_dir}/${encrypted_name}${MAGIC_EXT}"
    log "Output       : $output_file"

    # --- Kompresi + Enkripsi ---
    log_step "Kompresi ULTRA ($compressor) + Enkripsi ($CIPHER)"
    log_warn "Mode ultra = file paling kecil tapi LAMBAT. Sabar ya..."
    log "Daftar file yang dikompres:"
    log "----------------------------------------"

    # Catatan: stderr tar tidak di-pipe agar Ctrl+C berfungsi
    {
        echo "${MAGIC_V2} ${compressor}"
        tar -cvf - -C "$input_dir" "$base_name" \
            | compress_stream "$compressor" \
            | openssl enc -"$CIPHER" -pbkdf2 -salt -pass pass:"$password"
    } > "$output_file"

    log "----------------------------------------"
    log_ok "Stream kompresi + enkripsi selesai"

    # --- Hasil ---
    log_step "Hasil Kompresi"
    local out_size elapsed ratio=""
    out_size=$(wc -c < "$output_file" 2>/dev/null || echo 0)
    elapsed=$((SECONDS - START))
    if [ "$size_bytes" -gt 0 ]; then
        ratio=$(awk "BEGIN{printf \"%.1f%%\", 100 - ($out_size*100/$size_bytes)}")
    fi
    log_ok "✓ Arsip dibuat : $output_file"
    log "  Ukuran asli  : $(humanize "$size_bytes")"
    log "  Ukuran arsip : $(humanize "$out_size") ($out_size byte)"
    [ -n "$ratio" ] && log "  Kompresi     : hemat $ratio"
    log "  Waktu        : ${elapsed} detik"
    log "  Kompresor    : $compressor"

    # --- Verifikasi ---
    local verify_status="(dilewati)"
    if [ "$verify_mode" = true ]; then
        if verify_archive "$output_file" "$password" "$compressor"; then
            verify_status="OK ✓"
        else
            verify_status="GAGAL ✗"
            log_err "════════════════════════════════════════════"
            log_err " VERIFIKASI GAGAL — ARSIP KORUP!"
            log_err " Source TIDAK dihapus (aman)."
            log_err " Arsip bermasalah: $output_file"
            log_err "════════════════════════════════════════════"
            notify "encrypt.sh: VERIFIKASI GAGAL ✗" \
                   "Arsip $(basename "$output_file") korup! Source aman (tidak dihapus)."
            exit 1
        fi
    else
        log_warn "Verifikasi dilewati (--no-verify)"
    fi

    # --- Hapus source ---
    local delete_status="(nonaktif)"
    if [ "$delete_mode" = true ]; then
        if [ "$verify_mode" = true ]; then
            if delete_source "$abs_input" "$output_file"; then
                delete_status="source dihapus ✓"
            else
                delete_status="GAGAL hapus source ✗"
            fi
        else
            log_warn "Source TIDAK dihapus karena verifikasi dilewati (--no-verify)"
            delete_status="dilewati (verify off)"
        fi
    fi

    # --- Ringkasan akhir ---
    log_step "Ringkasan Akhir"
    log_ok "✓ Kompresi selesai"
    log "  Arsip        : $output_file"
    log "  Verifikasi   : $verify_status"
    log "  Hapus source : $delete_status"
    log "  Total waktu  : $((SECONDS - START)) detik"

    notify "encrypt.sh: SUKSES ✓" \
           "Kompresi: $(basename "$output_file") ($(humanize "$out_size"), hemat ${ratio:-0%}) | verify: $verify_status | source: $delete_status"

    exit 0
}

# ---------- Ekstraksi ----------
do_extract() {
    local input="$1" password="$2"
    local START=$SECONDS

    log_step "Mulai Ekstraksi"
    log_info "Target   : $input"
    if [ "$password" = "$DEFAULT_PASSWORD" ]; then
        log "Password : (default)"
    else
        log "Password : (custom)"
    fi

    if [[ ! -f "$input" ]]; then
        log_err "File tidak ditemukan: $input"
        exit 1
    fi

    local abs_input input_dir
    abs_input="$(cd "$(dirname "$input")" && pwd)/$(basename "$input")"
    input_dir="$(dirname "$abs_input")"

    log_step "Info Arsip"
    local arc_size
    arc_size=$(wc -c < "$abs_input" 2>/dev/null || echo 0)
    log "Ukuran arsip : $(humanize "$arc_size") ($arc_size byte)"
    log "Output dir   : $input_dir"

    log_step "Validasi Header & Deteksi Kompresor"
    local first_line compressor
    first_line=$(head -n 1 "$abs_input")
    if [[ "$first_line" == "$MAGIC_V1" ]]; then
        compressor="gzip"
        log_ok "✓ Format V1 (legacy) → kompresor: gzip"
    elif [[ "$first_line" == "$MAGIC_V2 "* ]]; then
        compressor="${first_line#"$MAGIC_V2 "}"
        case "$compressor" in
            xz|zstd|gzip|bzip2) log_ok "✓ Format V2 → kompresor: $compressor" ;;
            *) log_err "Kompresor tidak dikenal di header: '$compressor'"; exit 1 ;;
        esac
    else
        log_err "Header tidak cocok: '$first_line'"
        log_err "File ini bukan arsip yang dibuat oleh script ini."
        exit 1
    fi

    check_dependencies "$compressor"

    log_step "Dekripsi ($CIPHER) + Dekompresi ($compressor) + Ekstraksi"
    log "Daftar file yang diekstrak:"
    log "----------------------------------------"

    # stderr tar langsung ke terminal (Ctrl+C berfungsi)
    tail -n +2 "$abs_input" \
        | openssl enc -d -"$CIPHER" -pbkdf2 -salt -pass pass:"$password" \
        | decompress_stream "$compressor" \
        | tar -xvf - -C "$input_dir"

    log "----------------------------------------"
    log_ok "Stream dekripsi + ekstraksi selesai"

    local elapsed=$((SECONDS - START))
    log_step "Hasil Akhir"
    log_ok "✓ Ekstraksi selesai"
    log "  Lokasi       : $input_dir"
    log "  Waktu total  : ${elapsed} detik"
    log_ok "Selesai."

    notify "encrypt.sh: SUKSES ✓" \
           "Ekstraksi selesai: $(basename "$abs_input") → $input_dir (${elapsed}s)"

    exit 0
}

# ---------- Trap (Ctrl+C & error) ----------
on_interrupt() {
    trap - INT TERM EXIT
    echo >&2
    log_warn "Dihentikan oleh user (Ctrl+C)."
    notify "encrypt.sh: DIBATALKAN" "Proses dihentikan oleh user (Ctrl+C)."
    exit 130
}

on_exit() {
    local ec=$?
    trap - EXIT INT TERM
    if [ "$ec" -ne 0 ] && [ "$ec" -ne 130 ] && [ "$ec" -ne 143 ]; then
        notify "encrypt.sh: GAGAL ✗" "Exit code $ec"
    fi
    exit "$ec"
}

# ---------- Main ----------
main() {
    local -a positional=()
    local delete_mode=false
    local verify_mode=true
    local i=1
    while [ $i -le $# ]; do
        local arg="${!i}"
        case "$arg" in
            --help)      usage ;;
            -h)          delete_mode=true ;;
            --no-verify) verify_mode=false ;;
            *)           positional+=("$arg") ;;
        esac
        i=$((i+1))
    done

    if [ ${#positional[@]} -lt 2 ]; then
        usage
    fi

    local mode="${positional[0]}"
    local target="${positional[1]}"
    local password="${positional[2]:-$DEFAULT_PASSWORD}"
    local compressor="${positional[3]:-$DEFAULT_COMPRESSOR}"

    log_info "encrypt.sh - Secure Archive v8"
    log_info "Mode: $mode | Target: $target"

    trap on_interrupt INT TERM
    trap on_exit EXIT

    case "$mode" in
        -compress)
            case "$compressor" in
                xz|zstd|gzip|bzip2) ;;
                *) log_err "Kompresor tidak valid: $compressor (pilih: xz|zstd|gzip|bzip2)"; exit 1 ;;
            esac
            check_dependencies "$compressor"
            do_compress "$target" "$password" "$compressor" "$delete_mode" "$verify_mode"
            ;;
        -extrack)
            if [ "$delete_mode" = true ]; then
                log_warn "-h diabaikan (hanya berlaku untuk -compress)"
            fi
            do_extract "$target" "$password"
            ;;
        *)
            usage
            ;;
    esac
}

main "$@"