# The app's own launcher icon (240 x 160), drawn here: ./build.sh runs it as "tools/icon.sh" in its image.
set -e
F=/repo/app/fonts/PixelifySans.ttf
convert -size 240x160 radial-gradient:'#5a0a0a'-'#140202' \
  -fill none -stroke '#ff4a3a60' -strokewidth 2 -draw 'circle 120,92 120,32' -draw 'circle 120,92 120,56' \
  -draw 'line 50,92 190,92' -draw 'line 120,24 120,156' \
  -stroke none -fill '#ff4a3a40' -draw 'path "M 120,92 L 176,62 A 64,64 0 0,1 184,92 Z"' \
  -fill '#ffd23a' -draw 'circle 150,70 150,74' -draw 'circle 92,112 92,115' -fill '#ff4a3a' -draw 'circle 160,110 160,113' \
  -fill white -font $F -pointsize 30 -gravity north -annotate +0+4 'Red Alert' \
  -strip -depth 8 PNG24:/repo/app/icon.png
