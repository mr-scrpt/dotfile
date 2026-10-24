# Lian Li — полный сетап (Arch + Hyprland)

Всё управление железом Lian Li: подсветка, вентиляторы, помпа, LCD-экраны.
Софт: [lianli-linux](https://github.com/sgtaziz/lian-li-linux) (AUR
`lianli-linux-git`) + OpenRGB (мать/RAM/GPU) + свои сервисы.

Правило: всё, что умеет сам lianli-linux, делается его средствами. Свой код
остаётся только там, где у демона аналога нет (пинг, мост в Home Assistant,
Runway на устройствах без такого эффекта, переприменение RGB после загрузки).

## Состав

```
.config/lianli/              # конфиги демона lianli
  media/                     #   фоны (космос) и белые трафареты экранов
  scripts/rgb_profile.sh     #   профили Cyan/White из меню Omarchy
  presets/lcds-backup.json   #   бэкап LCD-настроек для пресета "LCD On"
.config/OpenRGB/             # OpenRGB 1.1: Configuration.json (размеры ARGB-зон),
                             # profiles/cyan.json (мать/RAM/GPU), отключённые детекторы Lian Li
.config/systemd/user/
  lianli-sensor-service.service   # пинг (+ температуры для HA) в /tmp/lianli-sensors/
  lianli-ha-bridge.service        # ПК -> Home Assistant по MQTT
  openrgb-profile.service         # OpenRGB SDK-сервер + профиль cyan
  rgb-runway.service              # бегущий белый по кольцам/RAM + перезаливка
  lianli-rgb-apply.service        # переприменение RGB после загрузки
.local/bin/lianli-state      # копирует config.json / lcd_templates.json между репо и ~/.config/lianli
.local/share/lianli-presets/ # preset.py (light/lcd on/off), apply_rgb.py (apply/reset), ha_bridge.py
.local/share/rgb-runway/     # runway_extra.py (стример эффекта)
.local/share/applications/   # 5 пунктов меню: Light On/Off, LCD On/Off, Reset
.local/share/fonts/bebas_neue/ # шрифт для шаблонов
```

Рядом в репо: `lianli-state/` — `config.json` (устройства, экраны, AIO) и
`lcd_templates.json` (5 шаблонов кулеров + шаблоны 8.8"); демон пишет их
атомарно и не принимает симлинки, поэтому копия через `lianli-state`.
`lianli-src/` — исходники `lianli-sensor-service` (Rust).

## Датчики на экранах

Шаблоны берут значения из встроенных источников демона (`nvidia_gpu`,
`cpu_usage`, `hwmon k10temp temp1`, `mem_used`/`mem_usage`, `network_rx wlp7s0`),
опрос 500 мс. Источник `command` (`cat /tmp/lianli-sensors/...`) в lianli-linux 1.x
стоит ~26 мс на чтение и выполняется в цикле отрисовки: с пятью такими датчиками
8.8" падал с 30 до 12 кадров/с. Через `command` остался только пинг (опрос 1000 мс) —
встроенного источника для него нет.

Сеть: встроенный источник считает только входящий трафик и только в МБ/с.

## Развёртывание на чистой системе

```bash
omarchy pkg add openrgb i2c-tools
omarchy pkg aur add lianli-linux-git      # 1.2.3+: лимит видео из #207 снят
omarchy install dev-env rust
cd ~/Hellkitchen/dotfile
stow -t ~ lianli
lianli-state install                      # config.json + lcd_templates.json (демон не принимает симлинки)
(cd lianli-src && cargo build --release && install -Dm755 target/release/lianli-sensor-service ~/.local/bin/)
fc-cache -f                               # Bebas Neue для шаблонов
uv venv ~/.local/share/lianli-venv && uv pip install --python ~/.local/share/lianli-venv/bin/python openrgb-python
systemctl --user daemon-reload
systemctl --user disable --now lianli-session   # desktop-capture для 8.8" не используем
systemctl --user enable --now lianli-daemon lianli-sensor-service lianli-ha-bridge openrgb-profile rgb-runway lianli-rgb-apply
```

После правок в lianli-gui: `lianli-state save` и коммит.

`hardware_video` выключен: NVENC экономит ~8 п.п. CPU, но переводит RTX 5080
из P8 (~16 Вт) в P1 (~55 Вт).

Профиль OpenRGB пересохранять так (Runway на время останавливается, иначе в
профиль попадёт кадр анимации RAM):

```bash
systemctl --user stop rgb-runway
openrgb --client 127.0.0.1:6742 -m static -c 00D7FF --save-profile cyan
systemctl --user start rgb-runway
```

После обновления OpenRGB проверь, что названия зон в профиле совпадают с живыми
(`openrgb --client 127.0.0.1:6742 -l`): профиль применяется к устройству только
при полном совпадении, иначе мать и ARGB остаются тёмными.

Цвет: циан #00D7FF (0,215,255), бегунок белый. Runway на Strimer: цвета
в конфиге [белый, циан] — у него первый цвет это бегунок.
