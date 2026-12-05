#!/bin/bash
# Підрахунок звичайних файлів у каталозі з конфігурації
CONF=/etc/count-files/count-files.conf
TARGET_DIR=/etc
[ -r "$CONF" ] && . "$CONF"
echo "Каталог: $TARGET_DIR"
echo "Звичайних файлів: $(find "$TARGET_DIR" -type f 2>/dev/null | wc -l)"
