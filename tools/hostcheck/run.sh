#!/usr/bin/env bash
# Compile the sketch for the desktop in every configuration and run it against the
# simulated smoker. Needs only g++ and python3. This does not replace a real build
# for the ESP32 - it checks logic, not the board support package.
set -euo pipefail
cd "$(dirname "$0")"
FW=../../firmware/egg_controller
OUT=${TMPDIR:-/tmp}/eggsim
mkdir -p "$OUT"
build() { # name, extra flags
    g++ -std=c++17 -O1 -Wall -Wextra -Wno-unused-function -x c++ -Istubs -I"$FW" "${@:2}" firmware_sim.cpp -o "$OUT/$1"
}
# The custom board (BOARD=2) is the default in config.h; v3_board is built with no BOARD flag
# so that the default itself is what gets tested. BOARD=1 is the plug-together alternative.
echo "== compile: custom board, as config.h ships (core 3.x), and again for core 2.x"
build v3_board -DESP_ARDUINO_VERSION_MAJOR=3
build v2_board -DESP_ARDUINO_VERSION_MAJOR=2 -DBOARD=2
echo "== compile: custom board with the display option"
build v3_board_oled -DESP_ARDUINO_VERSION_MAJOR=3 -DBOARD=2 -DUSE_OLED=1
echo "== compile: plug-together boards (core 3.x and 2.x)"
build v3_def -DESP_ARDUINO_VERSION_MAJOR=3 -DBOARD=1
build v2_def -DESP_ARDUINO_VERSION_MAJOR=2 -DBOARD=1
echo "== compile: plug-together boards with a second reader for the food probe, and with the display"
build v3_food -DESP_ARDUINO_VERSION_MAJOR=3 -DBOARD=1 -DUSE_FOOD_PROBE=1
build v3_oled -DESP_ARDUINO_VERSION_MAJOR=3 -DBOARD=1 -DUSE_OLED=1
run() { # binary, label, env...
    echo "== run $1 ($2)"
    (cd "$OUT" && env "${@:3}" ./$1 "$1.csv")
    python3 -c "import json,sys; h=json.load(open('$OUT/history.json')); s=json.load(open('$OUT/status.json')); n=len(h['t']); assert n==len(h['sp'])==len(h['o'])>0; print('   JSON ok:', n, 'history samples; status keys', len(s))"
}
run v3_board "custom board, default build" EGG_FAN_PORT=0
run v2_board "custom board, core 2.x" EGG_FAN_PORT=0
run v3_board_oled "custom board + display at 0x3C" EGG_FAN_PORT=0 EGG_OLED_ADDR=0x3C
run v3_def "plug-together, fan on header 2" EGG_FAN_PORT=1
run v2_def "plug-together, fan on header 4" EGG_FAN_PORT=3
run v3_food "plug-together, fan on header 1, food probe" EGG_FAN_PORT=0
run v3_oled "plug-together + display at 0x3D" EGG_FAN_PORT=2 EGG_OLED_ADDR=0x3D
echo "== replay of the 23 Dec 2026 test cook (control.h alone)"
g++ -std=c++17 -O2 -Wall -Wextra -I"$FW" approach_check.cpp -o "$OUT/approach_check"
"$OUT/approach_check"
echo "CSV traces are in $OUT"
