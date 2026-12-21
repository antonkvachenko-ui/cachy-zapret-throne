#!/usr/bin/env bash
set -e

GREEN="\033[1;32m"
CYAN="\033[1;36m"
YELLOW="\033[1;33m"
BOLD="\033[1m"
NC="\033[0m"

step() {
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}${GREEN}▶ $1${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

clear
echo -e "${BOLD}${CYAN}"
echo "  ╔══════════════════════════════════════════════════════════╗"
echo "  ║     CachyOS: Установка Throne VPN + Zapret + Sync        ║"
echo "  ╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"

sudo -v

step "1/3. Установка Throne VPN"
sudo pacman -Sy --needed --noconfirm curl git base-devel
AUR_HELPER=$(command -v paru || command -v yay)
$AUR_HELPER -S --needed --noconfirm throne-bin xcb-util-image xcb-util-keysyms xcb-util-renderutil xcb-util-wm

step "2/3. Установка Zapret"
echo -e "${YELLOW}Скачиваем и запускаем установщик Zapret...${NC}"
curl -fsSL https://raw.githubusercontent.com/keift/zapret/refs/heads/main/src/install.sh -o /tmp/zapret-install.sh
sudo bash /tmp/zapret-install.sh
rm -f /tmp/zapret-install.sh

echo -e "${YELLOW}Применяем рабочую стратегию обхода DPI (YouTube + Discord)...${NC}"
sudo python3 -c '
import re
with open("/opt/zapret/config", "r") as f:
    cfg = f.read()

new_opt = """NFQWS_OPT="
--filter-tcp=80 --dpi-desync=fake,multisplit --dpi-desync-split-pos=method+sni --dpi-desync-fooling=md5sig --new
--filter-tcp=443 --dpi-desync=fake,multidisorder --dpi-desync-split-pos=1,midsld --dpi-desync-repeats=6 --dpi-desync-fooling=badseq --dpi-desync-badseq-increment=10000000 --dpi-desync-fake-tls=/opt/zapret/files/fake/tls_clienthello_www_google_com.bin --new
--filter-udp=443 --dpi-desync=fake --dpi-desync-repeats=6 --dpi-desync-fake-quic=/opt/zapret/files/fake/quic_initial_www_google_com.bin --new
--filter-udp=50000-50099 --filter-l7=discord,stun --dpi-desync=fake --dpi-desync-repeats=6
""""

cfg = re.sub(r"NFQWS_OPT=".*?"", new_opt, cfg, flags=re.S)
cfg = re.sub(r"MODE_FILTER=.*", "MODE_FILTER=none", cfg)

with open("/opt/zapret/config", "w") as f:
    f.write(cfg)
'
sudo systemctl restart zapret.service


step "3/3. Установка скрипта синхронизации (Throne ↔ Zapret)"
sudo tee /usr/local/bin/zapret-throne-sync.sh > /dev/null << 'EOF'
#!/bin/bash
VPN_IFACE="throne-tun"
ZAPRET_SVC="zapret.service"

check_and_toggle() {
    if ip link show "$VPN_IFACE" > /dev/null 2>&1; then
        if systemctl is-active --quiet "$ZAPRET_SVC"; then
            systemctl stop "$ZAPRET_SVC"
        fi
    else
        if ! systemctl is-active --quiet "$ZAPRET_SVC"; then
            systemctl start "$ZAPRET_SVC"
        fi
    fi
}

check_and_toggle

ip monitor link | while read -r _; do
    check_and_toggle
done
EOF

sudo chmod +x /usr/local/bin/zapret-throne-sync.sh

sudo tee /etc/systemd/system/zapret-throne-sync.service > /dev/null << 'EOF'
[Unit]
Description=Auto toggle Zapret when Throne VPN is active
After=network.target zapret.service

[Service]
Type=simple
ExecStart=/usr/local/bin/zapret-throne-sync.sh
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now zapret-throne-sync.service

echo -e "\n${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  ВСЁ ГОТОВО! Throne, Zapret и синхронизация установлены. ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}\n"
