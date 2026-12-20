// Thin metal face plate for the egg's draft door, cut from sheet (laser or waterjet).
// The nozzle screws straight into it: the hole is just bigger than the nozzle's neck
// between the ridges, and a slit off the hole lets the two edges spread one thread apart,
// so the plate's edge winds into the groove between the ridges like a single thread turn.
// Thin enough to bend by hand to the egg's curve.
//
// Sheet: 5052 aluminium 0.040 in (1.0 mm), or 304 stainless 0.036-0.040 in. Anything up to
// about 1.5 mm still fits the 1.8 mm groove between the ridges, but bends less easily.
// Export the outline for the cutter:  openscad -o face_plate.dxf face_plate.scad

w        = 3.5 * 25.4;   // 88.9 mm wide
h        = 2.5 * 25.4;   // 63.5 mm tall
corner_r = 6;
hole_d   = 32.2;         // nozzle neck between the ridges is 31.75 mm; ridges are 34.93 mm across
hole_x   = 0;            // hole centre from the plate's centre
hole_y   = 0;
slit_w   = 1.0;          // a laser can cut this in 1 mm sheet; the edges spread apart along the axis, not sideways
slit_len = 10;           // how far the slit runs past the hole's edge; longer = easier to thread on
slit_ang = 90;           // straight up from the hole
relief_d = 2.5;          // round end stops the slit tearing further

$fn = 128;

module face_plate2d() difference() {
    offset(r = corner_r) offset(delta = -corner_r) square([w, h], center = true);
    translate([hole_x, hole_y]) {
        circle(d = hole_d);
        rotate(slit_ang) {
            translate([0, -slit_w/2]) square([hole_d/2 + slit_len, slit_w]);
            translate([hole_d/2 + slit_len, 0]) circle(d = relief_d);
        }
    }
}

face_plate2d();
