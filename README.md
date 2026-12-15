# 🚀 CachyOS: Zapret + Throne VPN

![OS](https://shields.io)
![Shell](https://shields.io)
![Systemd](https://shields.io)

Автоматическая установка и связка **Zapret** и **Throne VPN** для CachyOS и Arch Linux.

## ⚡ Как это работает
Скрипт ставит оба инструмента и запускает фоновый сервис `systemd`, который отслеживает сетевой интерфейс `throne-tun` без нагрузки на процессор:
- 🛑 **Включаешь Throne VPN** — служба `zapret.service` мгновенно останавливается.
- 🟢 **Выключаешь Throne VPN** — служба `zapret.service` запускается обратно.

## 📦 Установка одной командой

```bash
bash <(curl -fsSL https://githubusercontent.com)
```

## 🎯 После установки
1. Открой **Throne** из меню приложений.
2. Добавь ссылку на подписку и включи режим **Tun**.
