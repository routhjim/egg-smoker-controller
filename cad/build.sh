#!/usr/bin/env bash
# Export every printable part to ../stl and render preview images to ../docs.
# The pictures show the custom-board build (deep box, lid for the four-pin display).
# Extra arguments are passed to openscad, e.g.  ./build.sh -D vent_w=150 -D vent_h=70
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p ../stl ../docs
for p in spacer damper_plate shutter_disc funnel vent_plate vent_fit_test coupler nozzle_adapter nozzle_test nozzle_test_set bolt_set stack_bolt stack_nut nut_fit_test nut_m4_set clamp_set clamp_top clamp_bottom clamp_wedge stack_pin_top stack_pin_bottom box lid lid_oled fit_test box_pcb box_pcb_deep lid_pcb lid_pcb_oled lid_pcb_oled_generic; do
    echo "== $p"
    openscad -q -D "part=\"$p\"" "$@" --export-format binstl -o "../stl/$p.stl" egg_controller.scad
done
if command -v xvfb-run >/dev/null; then X="xvfb-run -a"; else X=""; fi
$X openscad -q -D 'part="assembly"' "$@" --imgsize=1600,1200 --camera=0,0,0,68,0,35,500 --viewall --autocenter \
    --colorscheme=Tomorrow -o ../docs/assembly.png egg_controller.scad
$X openscad -q -D 'part="exploded"' "$@" --imgsize=1800,1200 --camera=0,0,0,68,0,35,500 --viewall --autocenter \
    --colorscheme=Tomorrow -o ../docs/exploded.png egg_controller.scad
$X openscad -q -D 'part="box_pcb_deep_filled"' "$@" --imgsize=1500,1100 --camera=0,0,0,50,0,25,300 --viewall --autocenter \
    --colorscheme=Tomorrow -o ../docs/box_layout.png egg_controller.scad
$X openscad -q -D 'part="clamp_demo"' "$@" --imgsize=1500,1100 --camera=0,0,0,62,0,205,400 --viewall --autocenter \
    --colorscheme=Tomorrow -o ../docs/clamps.png egg_controller.scad
