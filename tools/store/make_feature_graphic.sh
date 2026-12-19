#!/usr/bin/env bash
# Builds the 1024x500 Google Play feature graphic (ImageMagick 7).
# usage: make_feature_graphic.sh <icon.png> <shot-left.png> <shot-right.png> <title> <tagline> <out.png>
set -euo pipefail
icon="$1"; left="$2"; right="$3"; title="$4"; tagline="$5"; out="$6"
font_bold=/usr/share/fonts/noto/NotoSans-Bold.ttf
font_reg=/usr/share/fonts/noto/NotoSans-Regular.ttf
tmp="$(mktemp -d)"; trap 'rm -r "$tmp"' EXIT

phone() { # <shot> <out> <angle>: rounded, white-framed, tilted
  magick "$1" -resize 236x420! \
    \( -size 236x420 xc:black -fill white -draw "roundrectangle 0,0 235,419 26,26" \) \
    -alpha off -compose CopyOpacity -composite "$tmp/round.png"
  magick -size 252x436 xc:none -fill white -draw "roundrectangle 0,0 251,435 32,32" \
    "$tmp/round.png" -geometry +8+8 -compose Over -composite \
    -background none -rotate "$3" "$2"
}
phone "$left" "$tmp/l.png" -7
phone "$right" "$tmp/r.png" 6

magick -size 1024x500 gradient:'#2468D8-#143E94' \
  \( -size 700x700 xc:none -fill 'rgba(255,255,255,0.07)' -draw "circle 350,350 350,0" \) -geometry +560-120 -composite \
  \( -size 162x162 xc:none -fill white -draw "roundrectangle 0,0 161,161 38,38" \
     \( "$icon" -resize 150x150 \) -geometry +6+6 -composite \) -geometry +64+82 -composite \
  -font "$font_bold" -fill white -pointsize 48 -annotate +64+318 "$title" \
  -font "$font_reg" -fill 'rgba(255,255,255,0.92)' -pointsize 24 -annotate +64+366 "$tagline" \
  "$tmp/l.png" -geometry +590+70 -composite \
  "$tmp/r.png" -geometry +800+110 -composite \
  -alpha off "PNG24:$out"
