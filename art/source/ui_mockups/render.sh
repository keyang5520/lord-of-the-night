#!/bin/sh
# 시안 HTML → PNG (2배). 쓰는 법: sh render.sh 01_quest_box 760 520
cd "$(dirname "$0")"
CH="/c/Program Files/Google/Chrome/Application/chrome.exe"
D=$(cygpath -w "$(pwd)")
"$CH" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
  --allow-file-access-from-files --window-size=$2,$3 \
  --screenshot="$D\\$1.png" "file:///$(cygpath -m "$(pwd)")/src/$1.html" 2>/dev/null
ls -la "$1.png"
