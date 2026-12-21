// Thin metal face plate for the egg's draft door, cut from sheet (laser or waterjet).
// The nozzle screws straight into it: the hole is just bigger than the nozzle's neck
// between the ridges, and a short slit off the hole: bend the edge on one side of the slit
// out and the other slightly in, and the plate's edge winds into the groove between the
// ridges like a single thread turn.
// Thin enough to bend by hand to the egg's curve.
//
// Sheet: 304 stainless, 0.8 mm (about 0.031 in). Stainless is nearly three times as stiff as
// aluminium, so 0.8 mm bends about as easily as 1 mm aluminium would. The nozzle screws in until
// its 45 degree shoulder meets the hole, so the slack between the sheet and the 1.8 mm groove
// doesn't matter. Up to about 1.2 mm still works, but is hard to bend by hand.
// Export the outline for the cutter:  openscad -o face_plate.dxf face_plate.scad

w        = 3.5 * 25.4;   // 88.9 mm wide
h        = 2.5 * 25.4;   // 63.5 mm tall
corner_r = 6;
hole_d   = 32.2;         // nozzle neck between the ridges is 31.75 mm; ridges are 34.93 mm across
hole_x   = 0;            // hole centre from the plate's centre
hole_y   = 0;
slit_w   = 0.5;          // just a cut: the edges are bent apart along the axis, not opened sideways
slit_len = 4;            // past the hole's edge: a little deeper than the 1.6 mm ridge
slit_ang = 90;           // straight up from the hole
relief_d = 0;            // optional round end, e.g. 1.5, if the sheet starts to tear

$fn = 128;

module face_plate2d() difference() {
    offset(r = corner_r) offset(delta = -corner_r) square([w, h], center = true);
    translate([hole_x, hole_y]) {
        circle(d = hole_d);
        rotate(slit_ang) {
            translate([0, -slit_w/2]) square([hole_d/2 + slit_len, slit_w]);
            if (relief_d > 0) translate([hole_d/2 + slit_len, 0]) circle(d = relief_d);
        }
    }
}

face_plate2d();
