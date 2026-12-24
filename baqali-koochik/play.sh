#!/bin/bash
# اجرای «بقالی کوچیک» با Godot در لینوکس/مک
DIR="$(cd "$(dirname "$0")" && pwd)"
for bin in godot godot4 godot4.8; do
  if command -v "$bin" >/dev/null 2>&1; then
    exec "$bin" --path "$DIR"
  fi
done
echo "Godot پیدا نشد! آن را نصب کن یا از داخل Godot ایمپورت کن (F5)."
