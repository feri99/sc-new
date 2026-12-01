#!/bin/bash
# filepath: apply-exp-warning-update.sh

# Color definitions
green="\e[38;5;82m"
red="\e[38;5;196m"
blue="\e[38;5;39m"
yellow="\e[38;5;226m"
neutral="\e[0m"
bold="\e[1m"

# GitHub repository info
GITHUB_BASE="https://raw.githubusercontent.com/feri99/sc-new/refs/heads/main"

echo -e "${blue}${bold}═══════════════════════════════════════════════════════════════════════${neutral}"
echo -e "${blue}${bold}             MENERAPKAN UPDATE TERBARU DARI GITHUB           ${neutral}"
echo -e "${blue}${bold}═══════════════════════════════════════════════════════════════════════${neutral}"
echo ""

# Function untuk logging
log_action() {
    echo -e "${green}[$(date '+%H:%M:%S')]${neutral} $1"
}

log_error() {
    echo -e "${red}[ERROR]${neutral} $1"
}

log_warning() {
    echo -e "${yellow}[WARNING]${neutral} $1"
}

# Pastikan script dijalankan sebagai root
if [[ $EUID -ne 0 ]]; then
   log_error "Script ini harus dijalankan sebagai root!"
   exit 1
fi

# Cek koneksi internet
log_action "Memeriksa koneksi internet..."
if ! curl -fsSL --connect-timeout 10 https://github.com >/dev/null 2>&1; then
    log_error "Tidak ada koneksi internet atau GitHub tidak dapat diakses!"
    exit 1
fi
log_action "✓ Koneksi internet tersedia"

echo -e "${yellow}Memulai download dan update file dari GitHub...${neutral}"
echo ""

python3 -c "import waitress" 2>/dev/null && echo "[OK] Waitress sudah terinstal, skip." || { echo "[INSTALL] Waitress belum terinstal, menginstal..."; apt install -y python3-waitress; }

# Download ke file sementara dulu: file lama hanya diganti bila download berhasil,
# jadi file yang sedang terpasang tidak rusak/ kosong bila koneksi gagal di tengah.
update_file() {
    local url=$1 dest=$2 tmp
    tmp=$(mktemp)
    if curl -fsSL -o "$tmp" "$url" && [[ -s "$tmp" ]]; then
        cat "$tmp" > "$dest"
        chmod +x "$dest"
        rm -f "$tmp"
        return 0
    fi
    rm -f "$tmp"
    return 1
}

# Semua perintah di /usr/bin (sumber: project/<nama>, sama seperti daftar di menu.sh)
USR_BIN_FILES=(
    addshadowsocks addssh addtrojan addvless addvmess
    autokill autofix backuprestore backuprestore.js
    checkshadowsocks checkssh checktrojan checkvless checkvmess
    dellshadowsocks dellssh delltrojan dellvless dellvmess
    exp exp-warning features fst
    limitip limitipssh logclear
    menu menushadowsocks menussh menutrojan menuvless menuvmess
    quota
    renewssh renewtrojan renewvless renewvmess
    trialshadowsocks trialssh trialtrojan trialvless trialvmess
)

log_action "Memperbarui perintah /usr/bin (${#USR_BIN_FILES[@]} file)..."
for name in "${USR_BIN_FILES[@]}"; do
    if update_file "${GITHUB_BASE}/project/${name}" "/usr/bin/${name}"; then
        log_action "✓ ${name} berhasil diperbarui"
    else
        log_error "Gagal memperbarui ${name}"
    fi
done

# Helper panel di /usr/local/bin (sumber project/, nama tujuan memakai tanda hubung,
# sama seperti daftar di package-gohide.sh)
declare -A USR_LOCAL_BIN_FILES=(
    [add-vmess]="addvmess"
    [add-vless]="addvless"
    [add-trojan]="addtrojan"
    [add-shadowsocks]="addshadowsocks"
    [add-ssh]="addssh"
    [del-vmess]="dellaccvmess.sh"
    [del-trojan]="dellacctrojan.sh"
    [del-vless]="dellaccvless.sh"
    [del-shadowsocks]="dellaccshadowsocks.sh"
    [del-ssh]="dellaccssh.sh"
    [check-vmess]="checkuservmess.sh"
    [check-vless]="checkuservless.sh"
    [check-trojan]="checkusertrojan.sh"
    [check-shadowsocks]="checkusershadowsocks.sh"
    [check-ssh]="checkuserssh.sh"
    [renew-vmess]="renewaccvmess.sh"
    [renew-ssh]="renewaccssh.sh"
    [renew-vless]="renewaccvless.sh"
    [renew-trojan]="renewacctrojan.sh"
    [renew-shadowsocks]="renewshadowsocks.sh"
)

log_action "Memperbarui helper panel /usr/local/bin (${#USR_LOCAL_BIN_FILES[@]} file)..."
for cfg in /etc/nginx/nginx.conf /etc/nginx/conf.d/xray.conf /etc/haproxy/haproxy.cfg /usr/bin/ws.py; do
    if [[ -s "$cfg" ]]; then
        log_action "✓ $cfg: OK"
    else
        log_error "✗ $cfg: MISSING"
    fi
done

for dest in "${!USR_LOCAL_BIN_FILES[@]}"; do
    if update_file "${GITHUB_BASE}/project/${USR_LOCAL_BIN_FILES[$dest]}" "/usr/local/bin/${dest}"; then
        log_action "✓ ${dest} berhasil diperbarui"
    else
        log_error "Gagal memperbarui ${dest}"
    fi
done

# Update fst-api panel
log_action "Mengunduh dan memperbarui file api..."
if curl -fsSL -o /usr/local/fst-panel/fst-api.py "${GITHUB_BASE}/fodder/fst-api.py"; then
    log_action "✓ api berhasil diperbarui"
else
    log_error "Gagal memperbarui fst-api"
fi
systemctl daemon-reload
systemctl restart fst-api

# Update config nginx, haproxy, dan ws.py (patch path / dsb untuk install lama)
# Config lama selalu dibackup dulu (.<nama>.bak-update-<waktu>); hasil download
# dites dulu — kalau gagal tes, config lama dipulihkan, layanan tidak dibiarkan mati.
TS_BAK=$(date +%Y%m%d%H%M%S)
update_config() {
    local url=$1 dest=$2 tes=$3 svc=$4 tmp
    tmp=$(mktemp)
    if ! curl -fsSL -o "$tmp" "$url" || [[ ! -s "$tmp" ]]; then
        rm -f "$tmp"
        log_error "Gagal mengunduh config $dest"
        return 1
    fi
    [ -f "$dest" ] && cp -a "$dest" "$dest.bak-update-$TS_BAK"
    cat "$tmp" > "$dest"
    chmod +x "$dest"
    rm -f "$tmp"
    if [ -n "$tes" ] && ! eval "$tes" >/dev/null 2>&1; then
        [ -f "$dest.bak-update-$TS_BAK" ] && cp -a "$dest.bak-update-$TS_BAK" "$dest"
        log_error "Config $dest GAGAL tes — config lama dipulihkan"
        return 1
    fi
    log_action "✓ config $dest berhasil diperbarui (backup: $dest.bak-update-$TS_BAK)"
    [ -n "$svc" ] && systemctl restart "$svc"
    return 0
}

update_config "${GITHUB_BASE}/fodder/nginx/nginx.conf" "/etc/nginx/nginx.conf" "" ""
update_config "${GITHUB_BASE}/fodder/nginx/xray.conf" "/etc/nginx/conf.d/xray.conf" "nginx -t" "nginx"
update_config "${GITHUB_BASE}/fodder/websocket/ws.py" "/usr/bin/ws.py" "python3 -m py_compile /usr/bin/ws.py" "ws"
update_config "${GITHUB_BASE}/fodder/Haproxy/haproxy.cfg" "/etc/haproxy/haproxy.cfg" "haproxy -c -f /etc/haproxy/haproxy.cfg" "haproxy"

# Verifikasi semua file hasil update
for name in "${USR_BIN_FILES[@]}"; do
    if [[ -s "/usr/bin/${name}" ]]; then
        log_action "✓ ${name}: OK"
    else
        log_error "✗ ${name}: MISSING"
    fi
done
for dest in "${!USR_LOCAL_BIN_FILES[@]}"; do
    if [[ -s "/usr/local/bin/${dest}" ]]; then
        log_action "✓ ${dest}: OK"
    else
        log_error "✗ ${dest}: MISSING"
    fi
done

rm update.sh


echo ""
echo -e "${green}${bold}═══════════════════════════════════════════════════════════════════════${neutral}"
echo -e "${green}${bold}                    UPDATE LENGKAP BERHASIL DITERAPKAN!                ${neutral}"
echo -e "${green}${bold}═══════════════════════════════════════════════════════════════════════${neutral}"
echo ""
echo -e "${yellow}Silakan jalankan perintah ${bold}menu${neutral}${yellow} untuk mengakses menu utama.${neutral}"
echo ""
echo -e "${yellow}Terima kasih telah menggunakan layanan kami!${neutral}"
echo ""
