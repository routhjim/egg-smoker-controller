// OPTIONAL UPGRADE: mount for a 97 x 95 x 33 mm 12 V 4-pin PWM centrifugal blower (GDSTIME 9733 class,
// ~36 CFM, 2 in H2O) in place of the 120 mm PC fan + funnel. The PC fan stays the standard build.
// Same electronics box (rear_box.scad), same stainless parts on the grill (1" NPT nipple in the
// stainless face plate). Grill side first:
//   face plate -> nipple -> blower_duct (socket, slide damper, duct) -> blower
//                                    \-> blower_plate (blower bolted on one face, box on four posts behind)
//
//  * blower_plate: flat. The blower's closed back lies on its front face, two M4 x 40 through the
//    blower's ears, nuts in pockets at the back. Four 15 mm posts on the back hold the box (the same
//    air gap as behind the PC fan): M4 x 16 from behind through the box's ears (head in the ear's hex
//    pocket) into a nut slid into each post's side slot. The blower lead goes through the slot under
//    the blower and up the gap to the box's fan-lead hole.
//  * blower_duct: rectangle at the blower's outlet -> round, a slide damper, then the same socket as
//    the funnel's nipple mode (threaded, 16 mm onto the nipple, two M3 x 8 lock screws). An ear on its
//    back lies under the plate, two M3 x 8 screws. Seal the outlet face with 1-2 mm foam tape.
//  * blower_gate: the damper. Slides in a slot across the duct, pushed down = shut. Lock it at any
//    opening with an M3 x 10 thumbscrew in the sleeve. Ticks every 5 mm on its face.
//  * The blower draws 1.5 A at full speed; the board's fuse holds about 1.1 A. Set Fan maximum to
//    about 50 % before plugging it in, and use a 12 V adapter of 2 A or more.
//
// UNTESTED DRAFT. The blower's dimensions come from the seller's drawing, not the part: print
// fit_test first (a thin template with both ear holes and the outlet outline) and check it against
// the real blower before printing the rest.
//   part = plate (front face down) | duct (socket end down) | gate (flat) | fit_test (flat)
//        | assembly | installed | exploded | check (must come out empty)

use <npt.scad>            // the nipple's thread
use <rear_box.scad>       // box_demo(), shell(), cover()

part = "assembly";
$fn = 72;
eps = 0.01;

// ---------------------------------------------------------------- the blower (seller's drawing)
// Blower frame: looking at its intake (label) side, x right, y up, z out of its closed back (z = 0)
// toward the intake face (z = bl_t). Outlet on the right face (x = bl_w), at the top.
bl_w     = 97;
bl_h     = 95;
bl_t     = 33;
bl_ears  = [[8, 83], [78, 14]];  // 4.5 mm holes, 70 mm apart across, ~69-71 up
bl_ear_d = 4.5;
out_h    = 57;          // outlet opening, from the top down
out_wall = 1.5;         // the housing's wall round the opening (guess)
out_in   = [[bl_h - out_h + out_wall, bl_h - out_wall], [out_wall, bl_t - out_wall]];   // inside of the opening: [y range], [z range]
lead_xy  = [47, 0];     // the lead leaves the hub toward the bottom edge here

// ---------------------------------------------------------------- the plate
pl_t   = 5;             // plate: z = -pl_t .. 0
gap    = 15;            // air gap to the box (= rear_box spacers)
pitch  = 105;           // the box's bolt square (rear_box fan_hole_pitch)
cx     = 38.5;          // the box's centre = centre of the bolt square, blower frame
cy     = 40;
posts  = [for (sx = [-1, 1], sy = [-1, 1]) [cx + sx*pitch/2, cy + sy*pitch/2]];
post_d = 12;
m4     = 4.5;
nut_af = 7.3;
nut_h  = 3.3;
nslot_z = 7;            // post's nut slot: this far below the post's end (M4 x 16 reaches 14 mm in)
pl_x1  = 97;            // the plate stops at the blower's outlet face
lead_hole = [[40, -10], [54, -2]];   // the blower lead to the back

// ---------------------------------------------------------------- the duct (built in its print frame: axis = z, socket mouth on z = 0)
np_od   = 33.4;  np_id = 26.6;  np_len = 46;   // the hex nipple bought: 46 long, ~17.5 thread each end
sock_od = 39.6;  sock_in = 16;  npt_clr = 0.3;   // as one_piece_funnel's nipple mode
lock_z  = 8.5;   lock_r = 24;  lock_pilot = 2.6;
tube_id = 30;    tube_od = 36;
z_tube  = sock_in + 3;          // socket ledge -> tube
z_gate  = 27;                   // damper slot centre
z_tr    = 33;                   // tube -> transition
L       = 61;                   // mouth (blower outlet face) at z = L
mouth_gap = 0.3;                // between the duct's face and the blower's
gate_t  = 2.4;  slot_t = 3.0;   // damper plate and its slot
slot_w  = tube_id/2 + 0.8;      // half width of the slot (across the duct)
sleeve_top = 38;                // the guide sleeve reaches this far from the axis
gate_len = 61.5;
// The rectangle, in print coordinates (X = blower y - yc, Y = zc - blower z)
yc = (out_in[0][0] + out_in[0][1])/2;
zc = (out_in[1][0] + out_in[1][1])/2;
rect_in = [out_in[0][1] - out_in[0][0], out_in[1][1] - out_in[1][0]];
wall = 3;
// The ear under the plate (print coordinates)
ear_t   = 4;
ear_Y   = [zc + pl_t, zc + pl_t + ear_t];     // = blower z -pl_t-ear_t .. -pl_t
ear_X   = [48 - yc, 85 - yc];
ear_top = L + mouth_gap + 17;                  // ear reaches back to blower x = 80
ear_scr = [for (x = [-12, 12]) [x, L + mouth_gap + 10]];
x_mouth = bl_w + mouth_gap + L;                // blower x of the socket mouth

// print frame -> blower frame
module to_blower() multmatrix([[0, 0, -1, x_mouth], [1, 0, 0, yc], [0, -1, 0, zc], [0, 0, 0, 1]]) children();

// ================================================================ plate
module plate2d() difference() {
    intersection() {
        hull() {
            translate([0, 0]) square([bl_w, bl_h]);
            for (p = posts) translate(p) circle(d = post_d);
        }
        translate([-100, -100]) square([pl_x1 + 100, 400]);
    }
    translate(lead_hole[0]) square(lead_hole[1] - lead_hole[0]);
}
module plate() difference() {
    union() {
        translate([0, 0, -pl_t]) linear_extrude(pl_t) plate2d();
        for (p = posts) translate([p[0], p[1], -pl_t - gap]) cylinder(d = post_d, h = gap + eps);
    }
    // blower: M4 through, nut pocket at the back
    for (e = bl_ears) translate(e) {
        translate([0, 0, -pl_t - 1]) cylinder(d = m4, h = pl_t + 2, $fn = 32);
        translate([0, 0, -pl_t - eps]) cylinder(d = nut_af/cos(30), h = nut_h, $fn = 6);
    }
    // box posts: blind M4 hole, nut slot open to the outside
    for (p = posts) translate([p[0], p[1], -pl_t - gap]) {
        translate([0, 0, -1]) cylinder(d = m4, h = gap + 3 + 1, $fn = 32);
        out = [sign(p[0] - cx), sign(p[1] - cy)];
        translate([0, 0, nslot_z - nut_h/2 - 0.2]) rotate(atan2(out[1], out[0])) {
            cylinder(d = nut_af/cos(30) + 0.2, h = nut_h + 0.4, $fn = 6);
            translate([0, -(nut_af + 0.2)/2, 0]) cube([post_d, nut_af + 0.2, nut_h + 0.4]);
        }
    }
    // duct ear screws: M3 pilots from the back
    for (s = ear_scr) to_blower() translate([s[0], ear_Y[0] - 4.5, s[1]]) rotate([-90, 0, 0]) cylinder(d = 2.6, h = 4.5 + 1, $fn = 20);
}

// ================================================================ duct (print frame)
module rect_slab(z, grow) translate([0, 0, z]) linear_extrude(eps) offset(delta = grow) square([rect_in[0], rect_in[1]], center = true);
module round_slab(z, d) translate([0, 0, z]) cylinder(d = d, h = eps);
module teardrop_x(d, h) rotate([0, 90, 0]) linear_extrude(h) rotate(180) hull() {    // along +x, point toward +z (up in print)
    circle(d = d, $fn = 20);
    translate([d/2*sqrt(2), 0]) square(0.01, center = true);
}
module teardrop_y(d, h) rotate([0, 0, 90]) teardrop_x(d, h);

module duct_solid() {
    // socket, with the lock collar
    cylinder(d = sock_od, h = z_tube + eps);
    hull() {
        translate([0, 0, lock_z - 4 - (lock_r - sock_od/2)]) cylinder(d = sock_od, h = eps);
        translate([0, 0, lock_z - 4]) cylinder(r = lock_r, h = 8);
        translate([0, 0, lock_z + 4 + (lock_r - sock_od/2)]) cylinder(d = sock_od, h = eps);
    }
    // socket -> tube shoulder (45 degrees), tube
    hull() { round_slab(z_tube - eps, sock_od); round_slab(z_tube + (sock_od - tube_od)/2, tube_od); }
    cylinder(d = tube_od, h = z_tr + eps);
    // transition to the rectangle
    hull() { round_slab(z_tr, tube_od); rect_slab(L - 3, wall); }
    hull() { rect_slab(L - 3, wall); translate([0, 0, L]) rect_slab(-eps, wall); }
    // damper sleeve above the duct (+X = up on the grill), with a 45 degree skirt under it so it prints
    hull() {
        translate([0, -(slot_w + 2.5), z_gate - slot_t/2 - 2]) cube([sleeve_top, 2*(slot_w + 2.5), slot_t + 4]);
        translate([tube_od/2 - 2, -(slot_w + 2.5), z_gate - slot_t/2 - 2 - (sleeve_top - tube_od/2 + 2)]) cube([eps, 2*(slot_w + 2.5), eps]);
    }
    // thumbscrew boss on the sleeve's side
    translate([30, slot_w + 2.5 - eps, z_gate]) rotate([-90, 0, 0]) cylinder(d = 9, h = 3);
    hull() {    // its support, 45 degrees
        translate([30, slot_w + 2.5 - eps, z_gate]) rotate([-90, 0, 0]) cylinder(d = 9, h = 3);
        translate([30, slot_w + 2.5 - eps, z_gate - 4.5 - 3]) cube([eps, eps, eps], center = true);
    }
    // ear under the plate, and the 45 degree web that joins it to the duct's mouth
    translate([ear_X[0], ear_Y[0], L - 3]) cube([ear_X[1] - ear_X[0], ear_t, ear_top - (L - 3)]);
    hull() {
        translate([ear_X[0], rect_in[1]/2 + wall - eps, L - 3]) cube([ear_X[1] - ear_X[0], ear_Y[1] - rect_in[1]/2 - wall, 3]);
        translate([ear_X[0], rect_in[1]/2 + wall - eps, L - 3 - (ear_Y[1] - rect_in[1]/2 - wall)]) cube([ear_X[1] - ear_X[0], eps, eps]);
    }
}
module duct_void() {
    translate([0, 0, sock_in]) rotate([180, 0, 0]) npt_cut(sock_in, npt_clr);           // threaded socket, mouth on the bed
    // the thread ends in a 28 mm throat the nipple stops against, 45 degrees both ways
    hull() { round_slab(sock_in - 0.02, 31); round_slab(sock_in + 1.5, 28); }
    cylinder(d = 28, h = z_tr);
    hull() { round_slab(sock_in + 2, 28); round_slab(sock_in + 3, tube_id); }
    translate([0, 0, sock_in + 3]) cylinder(d = tube_id, h = z_tr + 1 - sock_in - 3);
    hull() { round_slab(z_tr, tube_id); rect_slab(L - 3, 0); }
    hull() { rect_slab(L - 3, 0); translate([0, 0, L + 1]) rect_slab(-eps, 0); }
    // lock screw pilots, two, on the lower side
    for (a = [180 - 60, 180 + 60]) rotate(a) translate([14, 0, lock_z]) teardrop_x(lock_pilot, lock_r - 13);
    // damper slot: from the far wall (seat) up through the sleeve
    translate([-tube_id/2 - 0.8, -slot_w, z_gate - slot_t/2]) cube([tube_id/2 + 0.8 + sleeve_top + 1, 2*slot_w, slot_t]);
    // thumbscrew pilot
    translate([30, 0, z_gate]) teardrop_y(2.6, slot_w + 2.5 + 3 + 1);
    // ear screws
    for (s = ear_scr) translate([s[0], ear_Y[0] - 1, s[1]]) rotate([-90, 0, 0]) cylinder(d = 3.4, h = ear_t + 2, $fn = 20);
}
module duct() difference() { intersection() { duct_solid(); translate([-200, -200, 0]) cube(400); } duct_void(); }

// ================================================================ damper gate (drawn shut, in the print frame)
module gate2d() difference() {
    union() {
        hull() {
            translate([-tube_id/2 - 0.3 + slot_w - 0.3, 0]) circle(r = slot_w - 0.3);    // round end fills the bore
            translate([gate_len - tube_id/2 - 0.3 - 1, -(slot_w - 0.3)]) square([1, 2*(slot_w - 0.3)]);
        }
        translate([gate_len - tube_id/2 - 0.3 - 6, -slot_w - 6]) square([6, 2*slot_w + 12]);   // handle bar
    }
}
module gate() difference() {
    translate([0, 0, z_gate - gate_t/2]) linear_extrude(gate_t) gate2d();
    // ticks every 5 mm on the top face, read at the sleeve's mouth
    for (i = [0 : 6]) translate([sleeve_top + 2 + i*5 - 31 + 31, -slot_w + 1, z_gate + gate_t/2 - 0.4]) cube([0.8, 5 + (i % 2 == 0 ? 3 : 0), 1]);
}

// ================================================================ fit test: lay the blower on it
module fit_test() linear_extrude(1.2) difference() {
    offset(3) polygon([[0, 0], [bl_w, 0], [bl_w, bl_h], [0, bl_h]]);
    offset(-6) square([bl_w, bl_h]);
    for (e = bl_ears) translate(e) circle(d = bl_ear_d);
}
module fit_test_outlet() translate([bl_w + 3, 0, 0]) linear_extrude(1.2) difference() {     // the outlet's opening as the duct sees it
    translate([0, out_in[0][0] - wall]) square([out_in[1][1] - out_in[1][0] + 2*wall, rect_in[0] + 2*wall]);
    translate([wall, out_in[0][0]]) square([out_in[1][1] - out_in[1][0], rect_in[0]]);
}

// ================================================================ mocks
module blower_mock() color("#222") difference() {
    hull() {
        translate([bl_w/2 - 3, bl_h/2 - 6, 0]) cylinder(d = 84, h = bl_t);
        translate([bl_w/2, bl_h - 1, 0]) cube([bl_w/2, 1, bl_t]);
        translate([bl_w - 1, bl_h - out_h - 10, 0]) cube([1, out_h + 10, bl_t]);
    }
    for (e = bl_ears) translate([e[0], e[1], -1]) cylinder(d = bl_ear_d, h = bl_t + 2);
    translate([bl_w - 10, out_in[0][0], out_in[1][0]]) cube([11, rect_in[0], rect_in[1]]);
}
// the electronics box, from rear_box's frame: its front face (with the ears) toward the plate
box_bc = [44, 29];  box_depth = 35.8;
module to_box() translate([cx - box_bc[0], cy - box_bc[1], -pl_t - gap - box_depth]) children();
module nipple_mock() to_blower() translate([0, 0, -(np_len - sock_in)]) color("silver") difference() {
    union() { cylinder(d = np_od, h = np_len - 17); translate([0, 0, np_len]) rotate([180, 0, 0]) npt_solid(0, 17.01); }
    translate([0, 0, -1]) cylinder(d = np_id, h = np_len + 2);
}

// ================================================================ parts
if (part == "plate") translate([0, 0, 0]) rotate([180, 0, 0]) plate();          // front face down, posts up
else if (part == "duct") duct();
else if (part == "gate") translate([0, 0, -(z_gate - gate_t/2)]) gate();
else if (part == "fit_test") { fit_test(); fit_test_outlet(); }
else if (part == "assembly") {
    color("steelblue") plate();
    color("orange") to_blower() duct();
    color("gold") to_blower() gate();
    blower_mock();
    nipple_mock();
    to_box() box_demo();
}
else if (part == "installed") rotate([0, 0, 0]) {
    color("steelblue") plate();
    color("orange") to_blower() duct();
    color("gold") to_blower() gate();
    blower_mock();
    nipple_mock();
    to_box() { color("dimgray") cover(); color("steelblue") shell(); }
}
else if (part == "duct_section") intersection() { union() { color("orange") duct(); color("gold") gate(); } translate([-100, 0, -50]) cube([200, 100, 200]); }
else if (part == "check") {      // must be empty (touching faces aside)
    intersection() { plate(); to_blower() duct(); }
    intersection() { plate(); blower_mock(); }
    intersection() { to_blower() duct(); blower_mock(); }
    intersection() { to_blower() duct(); to_blower() gate(); }
    intersection() { union() { plate(); to_blower() duct(); blower_mock(); } to_box() union() { shell(); cover(); } }
    intersection() { to_blower() duct(); nipple_mock(); }
}
