// Electronics box that sits behind the fan, for the custom board (pcb/) and the blue four-pin
// 0.96 in OLED module. Goes with the one-piece funnel. Stack, grill side first:
//   one-piece funnel -> 120 mm fan -> four 15 mm spacers (air gap) -> this box
// Four M4 x 50 bolts go through all of it, heads on the funnel's flange, nuts in pockets in the
// box's ears. The fan pulls its air in through the gap round the box.
//
//  * The board stands upright on the back cover, parts facing the fan.
//  * The display lies in the top face, looking up. It is pushed up into the top from inside the
//    box until two spring tabs click under its board; its wires stay inside, to the Qwiic socket.
//  * The fan's lead comes in through a hole in the front face, hidden in the gap.
//  * 12 V and USB come out of one side, the probe wires out of the other, through a clamp on the
//    cover (probe_block + probe_bar, three M3 x 12 screws) so a tug never reaches the terminals.
//
// UNTESTED DRAFT: nothing here has been printed.
//   part = shell (print front face down) | cover (print outer face down) | probe_bar | spacer (x4, upright)
//        | assembly | box_demo | check (must come out empty)

use <egg_controller.scad>        // pcb_mock(), og_mock(): the board and display as drawn for the old case
use <one_piece_funnel.scad>      // one_piece(), for the assembly picture
use <flames.scad>                // badge2d(): J1mTronic and flames for the cover

part = "assembly";

$fn = 64;
eps = 0.01;

// ---- shared with egg_controller.scad: keep these in step
fan_size       = 120;
fan_hole_pitch = 105;
fan_thk        = 25;
fan_bore       = 116;
bolt_d         = 4.5;
pilot_d        = 2.6;
fc_lift        = 5;      // board posts
fc_thk         = 1.6;
pb_holes       = [[3.5, 3.5], [76.5, 3.5], [3.5, 54.5], [76.5, 54.5]];
// The box is qw wider than the old case on the right (terminal / Qwiic) side: the Qwiic plug goes in
// from the board's edge and its wires need room to leave it and bend up toward the cable clips.
qw             = 8;
pb_in          = [[-0.6, -8], [80.6 + qw, -8], [80.6 + qw, 66], [-0.6, 66]];          // inside of the box, board coordinates
pb_out         = [[-3, -10.4], [83 + qw, -10.4], [83 + qw, 68.4], [-3, 68.4]];        // outside
pb_screws      = [[3, -4.4], [77 + qw, -4.4], [77 + qw, 62.4], [3, 62.4]];            // cover screws
og_pcb         = [27.3, 27.8];
og_top         = 4.7;
og_lit_top     = 6.8;
og_view        = [24.5, 13.5];
og_fit         = 0.4;

/* [Box] */
// Box coordinates: x, y as on the board (looking at its parts side, fan header at the bottom),
// z = 0 the cover's outer face, rising toward the fan.
cov   = 2.4;     // cover thickness
wall  = 2.4;
depth = 35.8;    // cover face to front face: room for the fan plug and the display lying across
round_r = 6;     // corner radius, seen from behind
gap   = 15;      // air gap between the fan and the box (the spacers' length)
ear_t = 5;
nut_af = 7.3;    // M4 nut across flats, with play
nut_h  = 3.3;

/* [Cover art] */
art_depth = 0.2;   // one first layer: the badge is inlaid in the cover's outer (bed) face only; cover_art fills it in a second colour

/* [Display] */
disp_x  = 40 + qw/2;       // centre of the module across the box (the box's centre line)
disp_z1 = depth - wall - 1.6;   // its header (pin) edge, toward the fan
fit     = og_fit;
snap_len = 14;   // spring tab length
snap_t   = 1.2;
snap_hook = 1.0; // how far the hook reaches in under the module's board (0.6 past its edge)

// ---------------------------------------------------------------- derived
top_in  = pb_in[2][1];                    // inside face of the top wall
yb      = top_in - 0.1 - 1.7 - 0.15 - 1.6;   // underside of the display's board (og_mock's layout)
zc      = disp_z1 - og_pcb[1]/2;          // centre of the module along z
zf      = depth;                          // front face
bc      = [(pb_out[0][0] + pb_out[1][0])/2, (pb_out[0][1] + pb_out[2][1])/2];   // box centre = fan axis
bolts   = [for (sx = [-1, 1], sy = [-1, 1]) [bc[0] + sx*fan_hole_pitch/2, bc[1] + sy*fan_hole_pitch/2]];
xl = disp_x - og_pcb[0]/2 - fit;          // module's sides, with play
xr = disp_x + og_pcb[0]/2 + fit;

module rounded(r) offset(r = r) offset(delta = -r) children();
module outline() rounded(round_r) polygon(pb_out);

// ---------------------------------------------------------------- display holder (hangs under the top wall)
module display_holder() {
    // end stops in front of and behind the module, down to just above its board
    for (z = [disp_z1 + fit, disp_z1 - og_pcb[1] - fit - 1.2])
        translate([xl - 1.2, yb + 0.2, z]) cube([xr - xl + 2.4, top_in - yb - 0.2 + eps, 1.2]);
    // spring tabs along both sides: rooted to a post near the front, free toward the back,
    // a hook at the free end that clicks under the module's board
    for (s = [-1, 1]) {
        x0 = s < 0 ? xl - snap_t : xr;              // the tab's outer...inner span
        zr = disp_z1 - 4;                           // root
        translate([s < 0 ? xl - snap_t - 2 : xr, yb - 1.1, zr]) cube([snap_t + 2, top_in - yb + 1.1 + eps, depth - wall - zr + eps]);   // post, down to the front wall
        translate([x0, yb - 1.1, zr - snap_len]) cube([snap_t, top_in - 0.6 - (yb - 1.1), snap_len + eps]);    // tab, clear of the top wall
        // hook: flat top 0.1 under the board, 45 degree lead-in below it
        translate([0, 0, zr - snap_len]) linear_extrude(5) polygon(s < 0
            ? [[xl - eps, yb - 0.1], [xl + snap_hook, yb - 0.1], [xl - eps, yb - 1.1]]
            : [[xr + eps, yb - 0.1], [xr - snap_hook, yb - 0.1], [xr + eps, yb - 1.1]]);
    }
}

module display_window() {
    zl = disp_z1 - og_lit_top - 10.9/2;      // centre of the lit area
    translate([disp_x, 0, zl]) hull() {
        translate([0, top_in - eps, 0]) cube([og_view[0], eps, og_view[1]], center = true);
        translate([0, pb_out[2][1] + eps, 0]) cube([og_view[0] + 3, eps, og_view[1] + 3], center = true);
    }
}

// ---------------------------------------------------------------- shell: four sides and the front, open at the back
module ears() {
    for (b = bolts) hull() {
        translate([b[0], b[1], zf - ear_t]) cylinder(d = 11, h = ear_t);
        translate([b[0] < bc[0] ? pb_out[0][0] + round_r : pb_out[1][0] - round_r,
                   b[1] < bc[1] ? pb_out[0][1] + round_r : pb_out[2][1] - round_r, zf - ear_t]) cylinder(r = round_r, h = ear_t);
    }
}

module shell() {
    top = cov + fc_lift + fc_thk;            // the board's parts side
    difference() {
        union() {
            translate([0, 0, cov]) linear_extrude(depth - cov) outline();
            ears();
        }
        translate([0, 0, cov - 1]) linear_extrude(depth - cov - wall + 1) rounded(round_r - wall) polygon(pb_in);
        display_window();
        // slots open to the back edge, so the board on its cover drops in past them
        translate([pb_out[0][0] - eps, 19.0 - 6.75, cov - 1]) cube([wall + 2*eps, 13.5, top + 13.4 - cov + 1]);   // 12 V jack
        translate([pb_out[0][0] - eps, 34.5, cov - 1]) cube([wall + 2*eps, 13, top + 6 - cov + 1]);             // USB-C
        for (y = [41.2, 25.2]) translate([pb_in[1][0] - eps, y, cov - 1]) cube([wall + 2*eps, 8, top + 6 - cov + 1]);   // probe wires
        translate([33, -1.5, zf - wall - 1]) cube([14, 10, wall + 2]);                                         // fan lead, through the front
        for (b = bolts) {
            translate([b[0], b[1], zf - ear_t - 1]) cylinder(d = bolt_d, h = ear_t + 2, $fn = 32);
            translate([b[0], b[1], zf - ear_t - eps]) cylinder(d = nut_af/cos(30), h = nut_h, $fn = 6);
        }
    }
    // screw posts for the cover
    for (p = pb_screws) translate([p[0], p[1], cov]) difference() {
        cylinder(d = 7.2, h = depth - cov - wall + eps);
        translate([0, 0, -eps]) cylinder(d = pilot_d, h = 12);
    }
    display_holder();
    cable_clips();
}

// ---------------------------------------------------------------- display cable
// The display's cable runs down the inside of the right wall to the Qwiic socket beside the probe
// terminals. Two clips hold it there, in front of the terminals: posts hanging from the front
// wall with a 6 mm channel behind them, open toward the cover, so the cable presses in from the back.
clip_y  = [24, 50];
clip_x  = pb_in[1][0] - 7.2;     // post's inner face
module cable_clips() for (y = clip_y) translate([0, y - 0.8, 0]) {
    translate([clip_x, 0, 20]) cube([1.2, 1.6, depth - wall - 20 + eps]);                  // post
    translate([clip_x, 0, depth - wall - 2]) cube([pb_in[1][0] - clip_x + eps, 1.6, 2 + eps]);   // joined to the side wall at the front
}
// The Qwiic plug goes into the socket's side from the board's edge (+x); the wires leave it there,
// bend up toward the fan and run along the right wall, through the clips, to the display.
q_plug = [[78.65, 8.6, 9.3], [84, 14.4, 12.3]];     // plug body and the start of its wires, box coordinates
cable_path = [[disp_x, 40, 22], [64, 46, 26], [pb_in[1][0] - 3.3, 44, 26], [pb_in[1][0] - 3.3, 24, 26],
              [pb_in[1][0] - 2.6, 13, 20], [pb_in[1][0] - 2.6, 11.5, 13.5], [85, 11.5, 11]];   // ends at the plug
module cable_mock() color("gold") {
    for (i = [0 : len(cable_path) - 2])
        hull() { translate(cable_path[i]) sphere(d = 4, $fn = 16); translate(cable_path[i + 1]) sphere(d = 4, $fn = 16); }
    translate(q_plug[0]) cube(q_plug[1] - q_plug[0]);
}

// ---------------------------------------------------------------- back cover, with the board's posts
// the badge as it sits on the cover's outer face. Seen from behind the box, x runs the other way, so it is mirrored.
module cover_art2d() translate(bc) mirror([1, 0]) badge2d();
module cover_art() translate([0, 0, -eps]) linear_extrude(art_depth + eps) cover_art2d();

module cover() {
    difference() {
        hull() {                                   // soft back edge
            linear_extrude(cov) offset(delta = -1.2) outline();
            translate([0, 0, 1.2]) linear_extrude(cov - 1.2) outline();
        }
        for (p = pb_screws) translate([p[0], p[1], 0]) {
            translate([0, 0, -eps]) cylinder(d = 3.4, h = cov + 2*eps);
            translate([0, 0, -eps]) cylinder(d1 = 6.6, d2 = 3.4, h = 1.6);     // countersunk, from outside
        }
        cover_art();
    }
    for (h = pb_holes) translate([h[0], h[1], cov - eps]) difference() {
        cylinder(d = 7, h = fc_lift + eps);
        translate([0, 0, 1]) cylinder(d = pilot_d, h = fc_lift + 1);
    }
    probe_block();
}

// ---------------------------------------------------------------- probe cable clamp
// A block on the cover between the screw terminals and the probe-side wall, and a bar screwed down
// on it with three M3 x 12 screws: it pinches both probe leads, so a tug on a probe pulls on the
// cover, not on the terminals or the thin wire ends. Ribs in the grooves grip anything from the
// flat glass-braid thermocouple pair (~1.5 mm) to a round 4 mm probe lead.
pc_y   = [29.2, 45.2];                         // the two leads, centred on the terminals' wire holes
pc_x   = [82.0, 87.6];                         // along the leads: clear of the terminals and the wall
pc_ys  = [22.8, 51.6];
pc_top = cov + fc_lift + fc_thk + 3.3;         // block's top face, just under the leads' centre line
pc_scr = [25.0, 37.2, 49.4];
pc_bar = 3.5;
module pc_grooves(z0, dir) for (y = pc_y) {
    translate([pc_x[0] - 1, y, z0 + dir*1.0]) rotate([0, 90, 0]) cylinder(r = 2.2, h = pc_x[1] - pc_x[0] + 2, $fn = 32);
}
module pc_ribs(z0, dir) for (y = pc_y, x = [pc_x[0] + 1.4, pc_x[1] - 1.4])       // two ribs across each groove
    intersection() {
        translate([x - 0.4, y - 2.3, z0 - 3]) cube([0.8, 4.6, 6]);
        translate([pc_x[0], y, z0 + dir*1.0]) rotate([0, 90, 0]) cylinder(r = 2.21, h = pc_x[1] - pc_x[0], $fn = 32);
        translate([0, 0, dir > 0 ? z0 - 3 : z0 - 0.4 - 3]) cube([200, 200, 3.4 + 0.01]);
    }
module probe_block() {
    difference() {
        translate([pc_x[0], pc_ys[0], cov - eps]) cube([pc_x[1] - pc_x[0], pc_ys[1] - pc_ys[0], pc_top - cov + eps]);
        pc_grooves(pc_top, 1);
        for (y = pc_scr) translate([(pc_x[0] + pc_x[1])/2, y, pc_top - 8]) cylinder(d = pilot_d, h = 9);
    }
    // ribs standing up in the block's grooves, 0.4 short of its top
    intersection() { pc_ribs(pc_top, 1); translate([0, 0, -50]) cube([200, 200, 50 + pc_top - 0.4]); }
}
// the bar, drawn where it sits on 3.5 mm leads (1.1 mm above the block); print it grooves up
pc_lift = 1.1;
module probe_bar() {
    z0 = pc_top + pc_lift;
    difference() {
        translate([pc_x[0], pc_ys[0], z0]) cube([pc_x[1] - pc_x[0], pc_ys[1] - pc_ys[0], pc_bar]);
        pc_grooves(z0, -1);
        for (y = pc_scr) translate([(pc_x[0] + pc_x[1])/2, y, z0 - 1]) cylinder(d = 3.4, h = pc_bar + 2);
    }
    intersection() { pc_ribs(z0, -1); translate([0, 0, z0 + 0.4]) cube([200, 200, 50]); }
}

module spacer() difference() { cylinder(d = 9, h = gap); translate([0, 0, -1]) cylinder(d = bolt_d, h = gap + 2, $fn = 32); }

// ---------------------------------------------------------------- pictures and checks
// the display module and its wires, from og_mock: its face up the box's y, its pin edge toward the fan
module display_mock() multmatrix([[1, 0, 0, disp_x], [0, 0, 1, top_in], [0, 1, 0, zc], [0, 0, 0, 1]]) og_mock([0, 0]);
module board_mock() translate([0, 0, cov]) pcb_mock(usb = false);

module box_demo(open = false) {
    color("dimgray") cover();
    board_mock();
    display_mock();
    cable_mock();
    if (!open) color("steelblue", 0.9) shell();
    else color("steelblue") cable_clips();
}

// box coordinates -> fan coordinates (fan axis = z, funnel flange on z = 0, box behind at negative z)
module to_fan() translate([-bc[0], -bc[1], -fan_thk - gap - depth]) children();

module fan_mock() color("#333") translate([0, 0, -fan_thk]) difference() {
    linear_extrude(fan_thk) offset(7.5) offset(delta = -7.5) square(fan_size, center = true);
    translate([0, 0, -1]) cylinder(d = fan_bore, h = fan_thk + 2);
    for (x = [-1, 1], y = [-1, 1]) translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -1]) cylinder(d = bolt_d, h = fan_thk + 2);
}

if (part == "shell") translate([0, 0, zf]) rotate([180, 0, 0]) shell();
else if (part == "cover") cover();
else if (part == "cover_art") linear_extrude(art_depth) cover_art2d();     // second colour: load with cover.stl as one object
else if (part == "cover_back") rotate([0, 180, 0]) { color("dimgray") cover(); color("orangered") cover_art(); }   // picture: seen from behind
else if (part == "spacer") spacer();
else if (part == "probe_bar") translate([0, 0, pc_top + pc_lift + pc_bar]) rotate([180, 0, 0]) translate([-pc_x[0], -pc_ys[0], 0]) probe_bar();   // grooves up
else if (part == "probe_clamp_view") { color("dimgray") cover(); board_mock(); color("orange") probe_bar(); }
else if (part == "box_demo") box_demo();
else if (part == "box_open") box_demo(true);
else if (part == "assembly") {
    color("silver") one_piece();
    fan_mock();
    for (x = [-1, 1], y = [-1, 1]) color("orange") translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -fan_thk - gap]) spacer();
    to_fan() box_demo();
}
else if (part == "installed") rotate([90, 0, 0]) {   // as it hangs on the grill: air toward -y in the picture, display face up
    color("silver") one_piece();
    fan_mock();
    for (x = [-1, 1], y = [-1, 1]) color("orange") translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -fan_thk - gap]) spacer();
    to_fan() { color("dimgray") cover(); color("steelblue") shell(); }
}
else if (part == "exploded") rotate([90, 0, 0]) {    // same as installed, pulled apart along the bolts
    e = 45;
    color("silver") one_piece();
    translate([0, 0, -e]) fan_mock();
    for (x = [-1, 1], y = [-1, 1]) {
        color("orange") translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -fan_thk - gap - 2*e]) spacer();
        color("gold") translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -fan_thk - gap - ear_t - 3*e]) cylinder(d = 4, h = fan_thk + gap + ear_t + 3*e + 5);   // bolt line
    }
    translate([0, 0, -3*e]) to_fan() { color("steelblue") shell(); display_mock(); }
    translate([0, 0, -4*e]) to_fan() board_mock();
    translate([0, 0, -4.5*e]) to_fan() color("dimgray") cover();
}
else if (part == "check") {      // must be empty: board, plugs, display and its wires clear the box
    intersection() { union() { shell(); cover(); } board_mock(); }
    intersection() { union() { shell(); cover(); } display_mock(); }
    intersection() { union() { shell(); cover(); board_mock(); } cable_mock(); }
    intersection() { shell(); probe_bar(); }
    intersection() { union() { probe_bar(); cover(); } cable_mock(); }
}
