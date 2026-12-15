#!/usr/bin/env bash
set -e

# Цвета и оформление для красивого вывода в ролике
GREEN='\033[1;32m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

step() {
    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}${GREEN}▶ $1${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

clear
echo -e "${BOLD}${CYAN}"
echo "  ╔══════════════════════════════════════════════════════════╗"
echo "  ║     CachyOS: Автоустановка Throne VPN + Zapret Sync      ║"
echo "  ╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Запрашиваем права sudo один раз в самом начале
sudo -v

step "1/4. Установка Throne VPN и базовых утилит из AUR"
# В CachyOS предустановлен paru (или yay)
AUR_HELPER=$(command -v paru || command -v yay)
if [ -z "$AUR_HELPER" ]; then
    sudo pacman -S --needed --noconfirm base-devel git
    git clone https://archlinux.org /tmp/yay-bin
    (cd /tmp/yay-bin && makepkg -si --noconfirm)
    rm -rf /tmp/yay-bin
    AUR_HELPER="yay"
fi

# Ставим бинарную сборку Throne + зависимости для X11/Wayland
$AUR_HELPER -S --needed --noconfirm throne-bin xcb-util-image xcb-util-keysyms xcb-util-renderutil xcb-util-wm curl

step "2/4. Установка Zapret (автоподбор стратегии для провайдера)"
echo -e "${YELLOW}Сейчас запустится мастер Zapret — просто подтверди установку службы systemd.${NC}"
curl -fsSL https://raw.github.com/keift/zapret/refs/heads/main/src/install.sh | sudo bash

step "3/4. Создание демона синхронизации Throne ↔ Zapret"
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

step "4/4. Активация фоновой службы"
sudo systemctl daemon-reload
sudo systemctl enable --now zapret-throne-sync.service

echo -e "\n${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  ВСЁ ГОТОВО! Система настроена полностью автоматически.  ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${NC}  1. Открой ${BOLD}Throne${NC} из меню приложений."
echo -e "  2. Вставь ссылку на свою подписку и включи режим ${BOLD}Tun${NC}."
echo -e "  3. При включении VPN ${BOLD}Zapret${NC} выключится сам, а при"
echo -e "     отключении VPN — мгновенно вернётся в работу."
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}\n"
