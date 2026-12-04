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

echo -e "${blue}${bold}=======================================================================${neutral}"
echo -e "${blue}${bold}             MENERAPKAN UPDATE TERBARU DARI GITHUB           ${neutral}"
echo -e "${blue}${bold}=======================================================================${neutral}"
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

# Animasi loading: spinner + progress bar selama download file.
# Hanya tampil bila output terminal (TTY); selain itu log biasa per file.
PUTARAN=('|' '/' '-' '\')
progres() {
    local lebar=28 isi persen bar
    isi=$(( $1 * lebar / $2 ))
    persen=$(( $1 * 100 / $2 ))
    bar=$(printf '%*s' "$isi" '' | tr ' ' '#')$(printf '%*s' $((lebar - isi)) '' | tr ' ' '-')
    printf '\r\e[K  %s [%s] %3d%% (%d/%d) %s' "${PUTARAN[$(( $1 % ${#PUTARAN[@]} ))]}" "$bar" "$persen" "$1" "$2" "$3"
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
no=0; GAGAL=()
for name in "${USR_BIN_FILES[@]}"; do
    no=$((no + 1))
    if update_file "${GITHUB_BASE}/project/${name}" "/usr/bin/${name}"; then
        if [[ -t 1 ]]; then progres "$no" "${#USR_BIN_FILES[@]}" "$name"; else log_action "✓ ${name} berhasil diperbarui"; fi
    else
        GAGAL+=("$name")
        if [[ ! -t 1 ]]; then log_error "Gagal memperbarui ${name}"; fi
    fi
done
if [[ -t 1 ]]; then
    printf '\n'
    if [[ ${#GAGAL[@]} -gt 0 ]]; then
        for g in "${GAGAL[@]}"; do log_error "Gagal memperbarui ${g}"; done
    else
        log_action "✓ Semua ${#USR_BIN_FILES[@]} file /usr/bin berhasil diperbarui"
    fi
fi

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
    [fst-ovpn.py]="fst-ovpn.py"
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

no=0; GAGAL=()
for dest in "${!USR_LOCAL_BIN_FILES[@]}"; do
    no=$((no + 1))
    if update_file "${GITHUB_BASE}/project/${USR_LOCAL_BIN_FILES[$dest]}" "/usr/local/bin/${dest}"; then
        if [[ -t 1 ]]; then progres "$no" "${#USR_LOCAL_BIN_FILES[@]}" "$dest"; else log_action "✓ ${dest} berhasil diperbarui"; fi
    else
        GAGAL+=("$dest")
        if [[ ! -t 1 ]]; then log_error "Gagal memperbarui ${dest}"; fi
    fi
done
if [[ -t 1 ]]; then
    printf '\n'
    if [[ ${#GAGAL[@]} -gt 0 ]]; then
        for g in "${GAGAL[@]}"; do log_error "Gagal memperbarui ${g}"; done
    else
        log_action "✓ Semua ${#USR_LOCAL_BIN_FILES[@]} file /usr/local/bin berhasil diperbarui"
    fi
fi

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

# Dependensi tampilan menu (rich/dialog/gum/php) untuk server yang
# terpasang sebelum fitur ini ada. Menu tetap jalan dengan tampilan
# bash bila ada dependensi yang gagal dipasang.
log_action "Memeriksa dependensi tampilan menu..."
# python3-rich ada di repo universe (Ubuntu); aktifkan bila belum ada,
# lalu segarkan daftar paket apt lebih dulu.
apt-get update -qq > /dev/null 2>&1 || true
if grep -q "^ID=ubuntu" /etc/os-release 2>/dev/null && ! grep -rqs "universe" /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null; then
    apt-get install -y software-properties-common > /dev/null 2>&1 || true
    add-apt-repository -y universe > /dev/null 2>&1 || true
    apt-get update -qq > /dev/null 2>&1 || true
fi
# Pasang satu per satu: satu paket gagal tidak menggagalkan yang lain.
for pkg in whiptail php-cli python3-rich; do
    dpkg -s "$pkg" > /dev/null 2>&1 || apt-get install -y "$pkg" > /dev/null 2>&1 || log_warning "Paket $pkg gagal dipasang"
done
# rich tetap belum bisa diimpor -> coba pasang lewat pip.
if ! python3 -c "import rich" > /dev/null 2>&1; then
    dpkg -s python3-pip > /dev/null 2>&1 || apt-get install -y python3-pip > /dev/null 2>&1 || true
    pip3 install --break-system-packages rich > /dev/null 2>&1 || pip3 install rich > /dev/null 2>&1 || true
fi
if ! command -v gum > /dev/null 2>&1; then
    curl -fsSL https://github.com/charmbracelet/gum/releases/download/v2.0.2/gum_2.0.2_Linux_x86_64.tar.gz -o /tmp/gum.tar.gz > /dev/null 2>&1 && \
    tar -xzf /tmp/gum.tar.gz -C /tmp > /dev/null 2>&1 && \
    install -m 755 /tmp/gum_2.0.2_Linux_x86_64/gum /usr/local/bin/gum > /dev/null 2>&1 || true
    rm -rf /tmp/gum.tar.gz /tmp/gum_2.0.2_Linux_x86_64
fi
# Laporkan hasil akhir per dependensi.
dep_ok=1
python3 -c "import rich" > /dev/null 2>&1 || { dep_ok=0; log_warning "rich belum tersedia"; }
command -v whiptail > /dev/null 2>&1 || { dep_ok=0; log_warning "whiptail belum tersedia"; }
command -v gum > /dev/null 2>&1 || { dep_ok=0; log_warning "gum belum tersedia"; }
command -v php > /dev/null 2>&1 || { dep_ok=0; log_warning "php belum tersedia"; }
if [[ $dep_ok -eq 1 ]]; then
    log_action "✓ Dependensi tampilan menu siap"
else
    log_warning "Sebagian dependensi belum terpasang; menu tetap jalan dengan tampilan bash"
fi

# Verifikasi semua file hasil update
HILANG=()
for name in "${USR_BIN_FILES[@]}"; do
    [[ -s "/usr/bin/${name}" ]] || HILANG+=("/usr/bin/${name}")
done
for dest in "${!USR_LOCAL_BIN_FILES[@]}"; do
    [[ -s "/usr/local/bin/${dest}" ]] || HILANG+=("/usr/local/bin/${dest}")
done
if [[ ${#HILANG[@]} -gt 0 ]]; then
    for h in "${HILANG[@]}"; do log_error "✗ ${h}: MISSING"; done
else
    log_action "✓ Verifikasi: semua file hasil update lengkap"
fi

rm -f update.sh


echo ""
echo -e "${green}${bold}=======================================================================${neutral}"
echo -e "${green}${bold}                    UPDATE LENGKAP BERHASIL DITERAPKAN!                ${neutral}"
echo -e "${green}${bold}=======================================================================${neutral}"
echo ""
echo -e "${yellow}Silakan jalankan perintah ${bold}menu${neutral}${yellow} untuk mengakses menu utama.${neutral}"
echo ""
echo -e "${yellow}Terima kasih telah menggunakan layanan kami!${neutral}"
echo ""
