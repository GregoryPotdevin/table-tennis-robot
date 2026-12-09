#!/bin/sh
# Tests de la logique pure avec g++ seul (sans PlatformIO).
# ArduinoJson (en-têtes seuls) : chemin donné par ARDUINOJSON, sinon cloné
# dans un dossier temporaire.
set -e
ICI=$(cd "$(dirname "$0")" && pwd)
FW=$(cd "$ICI/../.." && pwd)
if [ -z "$ARDUINOJSON" ]; then
  ARDUINOJSON=${TMPDIR:-/tmp}/ArduinoJson-7.2.1
  [ -d "$ARDUINOJSON" ] || git clone -q --depth 1 --branch v7.2.1 https://github.com/bblanchon/ArduinoJson.git "$ARDUINOJSON"
fi
python3 "$FW/scripts/gen_exercices.py"
OUT=${TMPDIR:-/tmp}/robot_tests
g++ -std=gnu++17 -Wall -Wextra -Wno-maybe-uninitialized -O1 -g -fsanitize=address,undefined \
  -I"$ICI" -I"$FW/include" -I"$FW/lib/robot_core" -isystem "$ARDUINOJSON/src" \
  "$FW"/lib/robot_core/*.cpp "$FW/test/test_core/test_main.cpp" "$ICI/unity_main.cpp" -o "$OUT"
"$OUT"
