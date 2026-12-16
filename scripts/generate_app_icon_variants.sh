#!/usr/bin/env bash
# 从 design/app-icon/<id>.svg 生成可切换应用图标的 Android 启动器图标和应用内预览图。
# 依赖 macOS 自带的 sips 与本机 Google Chrome（无头模式渲染 SVG）。
# 用法：scripts/generate_app_icon_variants.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
ids=(wave vinyl headphones nas wing mascot)
densities=(mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192)
preview_size=256

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$root/assets/icon/variants"

for id in "${ids[@]}"; do
  source_svg="$root/design/app-icon/$id.svg"
  rendered="$work/$id.png"
  "$chrome" --headless=new --disable-gpu --hide-scrollbars \
    --allow-file-access-from-files --default-background-color=00000000 \
    --window-size=1024,1024 --screenshot="$rendered" "file://$source_svg" \
    >/dev/null 2>&1
  for entry in "${densities[@]}"; do
    sips -z "${entry#*:}" "${entry#*:}" "$rendered" \
      --out "$root/android/app/src/main/res/mipmap-${entry%%:*}/ic_launcher_$id.png" >/dev/null
  done
  sips -z "$preview_size" "$preview_size" "$rendered" \
    --out "$root/assets/icon/variants/$id.png" >/dev/null
  echo "generated $id"
done
