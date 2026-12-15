// Kamado / egg smoker temperature controller - printable housing
// One file, all parts. Pick a part with `part = "..."` or from the command line:
//   openscad -D 'part="funnel"' -o funnel.stl egg_controller.scad
//
// Air path (left to right):
//   120 mm fan -> spacer (holds the hand-set shutter disc) -> damper plate -> funnel -> hose/coupler -> vent plate -> egg
//
// Print everything in PETG or ASA/ABS. The vent plate touches the grill: ASA/ABS preferred, never PLA.

check_th = 0;   // disc angle for check_damper, 0 (open) .. lever_travel (shut)
part = "assembly"; // spacer | damper_plate | shutter_disc | funnel | vent_plate | vent_fit_test | coupler | nozzle_adapter | nozzle_test | nozzle_test_set | bolt_set | stack_bolt | stack_nut | clamp_set | clamp_top | clamp_bottom | clamp_wedge | stack_pin_top | stack_pin_bottom | box_pcb | box_pcb_deep | lid_pcb | lid_pcb_oled | lid_pcb_oled_generic | assembly
                   // (box | lid | lid_oled | fit_test are the case for the two bought boards, see docs/plug-together.md)

$fn = 96;
eps = 0.01;

/* [Fan] */
fan_size       = 120;   // frame width
fan_hole_pitch = 105;   // mounting hole spacing
fan_thk        = 25;    // frame depth (only used in the assembly preview)
fan_bore       = 116;   // air opening diameter
bolt_d         = 4.5;   // clearance for M4
corner_r       = 7.5;

/* [Damper: set by hand] */
spacer_thk = 6.5;   // gap between fan and damper plate
spacer_lip = 3.0;   // lower part of the spacer: a lip that keeps the disc against the plate, and the lever's shelf
plate_thk  = 3.0;
disc_thk   = 3.2;
disc_gap   = 0.4;   // radial clearance between disc and its pocket in the spacer
win_r_in   = 42;    // shutter windows sit in the outer blade sweep, where the fan moves the air.
win_r_out  = 54;    // Kept small on purpose: full-open area is about 1.7x the hose bore, so the
                    // damper has fine control at the small openings a 225 F cook actually uses.
win_n      = 4;     // number of windows
win_angle  = 38;    // width of each; must stay under 180/win_n or the damper cannot close
win_corner = 2;
lever_travel = 45;  // degrees from wide open to shut (180/win_n)
lever_w      = 11;
click_step   = 2.5; // degrees between detent clicks
click_r      = 70;  // radius of the detent ridges
ridge_h      = 1.0;
finger_thk   = 1.2; // the springy finger in the lever that carries the click pip
shelf_r      = 79;  // outer radius of the shelf the lever clicks along (sticks out 19 mm beyond the fan)

/* [Funnel and hose] */
flange_thk = 4;
cone_h     = 55;
funnel_wall= 2.4;
stub_od    = 38.0;  // fits 1.5 in (38 mm) ID hose; change to suit your hose
stub_id    = 33.6;
stub_len   = 28;

/* [Vent plate: slides into the egg's draft door track, beside the door] */
// Sized like the fan adapter plates sold for a Large / Medium Big Green Egg: Flame Boss lists
// its Large plate as 3-5/8 in wide x 3 in high (92 x 76 mm) and Auber's is 77 mm high for an
// "80 mm tall sliding damper". Those are sheet metal, so the edges that ride in the track are
// kept thin here and only the middle is thickened. Not measured on a grill: print vent_fit_test
// first, and if it does not fit, measure the stock door's height and thickness and change these.
vent_w        = 92;     // width along the track; the door closes up against one end
vent_h        = 76.5;   // height: must match the track
vent_t        = 1.6;    // thickness of the edges that ride in the track
vent_edge     = 10;     // how far in from each edge the plate stays that thin
vent_pad_t    = 3.2;    // thickness of the middle, for stiffness (flat plate only)
vent_corner   = 3;
vent_stub_len = 30;
vent_curve_r  = 0;    // 0 = flat (flexes into a curved track). Otherwise radius of the door track in mm.

/* [Coupler: joins funnel stub straight to vent plate stub, no hose] */
coupler_len  = 46;
coupler_wall = 2.4;
coupler_fit  = 0.35; // diametral clearance on the stubs

/* [Printed clamps: hold the stack together without bolts] */
// Four C-shaped clips slide onto the corners of the stack from the sides. A wedge pushed in
// through a window in each clip, between the clip and the funnel's flange, tightens it. Four
// plain pins in the bolt holes keep the layers lined up. The two top corners are thicker than
// the bottom two (the case's ears are there), so there are two lengths of clip and of pin.
clamp_w      = 16;    // width of a clip, along the edge of the stack
clamp_reach  = 14;    // how far its jaws reach in from the edge
clamp_spine  = 7;
clamp_jaw    = 5;
clamp_fit    = 0.4;   // gap between the clip's spine and the edge of the stack
clamp_play   = 0.3;   // slack on the fan side before the wedge goes in
wedge_taper  = 8;     // the wedge thickens 1 mm in this many
wedge_tip    = 1.6;
wedge_w      = 8.4;
wedge_lead   = 6;     // how far the wedge's tip passes the jaw when everything is nominal
wedge_spare  = 5;     // extra length before the head, for a stack thinner than drawn
pin_d        = 4.0;   // alignment pins for the 4.5 mm bolt holes

/* [Nozzle adapter: screws into the metal fan adapter already on the grill] */
// Copies the threaded neck of the old blower, so the metal adapter that screwed onto that
// blower screws onto this instead. The other end sleeves over the funnel's stub.
// Measured on the old unit with a ruler: 1.25 in across the plain part, 1.375 in across the
// threads, a thread every 1/8 in, each about 1/16 in thick. Ruler figures: print nozzle_test first.
nozzle_root_d   = 31.75;  // across the neck between the threads
nozzle_thread_d = 34.93;  // across the thread crests
nozzle_pitch    = 3.175;  // distance from one ridge to the next
nozzle_turns    = 3.5;
nozzle_lead     = 3;      // plain length at the tip, before the thread starts
nozzle_shrink   = 0.3;    // taken off both diameters: printed outside threads come out a little large
nozzle_crest    = 0.9;    // width of the flat top of the ridge; with its sloping sides it averages about 1.4 mm thick
nozzle_sleeve   = 24;     // length of the end that slides over the funnel's stub

/* [Printed bolts and nuts for the stack] */
// A 4 mm rod is too thin for a normal printed thread, so this one is a rounded single ridge
// (a circle turned off-centre as it rises), which prints cleanly at this size. The bolt prints
// lying down, so its layers run along it and it is strong in tension; the nut prints flat.
bolt_r      = 1.55;   // radius of the rod's round section
bolt_e      = 0.45;   // how far off-centre it turns: the rod is 2*(bolt_r + bolt_e) = 4.0 mm across the thread
bolt_pitch  = 1.6;
bolt_fit    = 0.4;    // clearance in the nut, on the radius. Raise it if the nut is tight, lower it if it rattles.
                      // (0.2 was too tight when printed.)
bolt_len    = 54;     // length under the head: the thicker corners of the stack are 41.5 mm
bolt_thread = 20;     // only this much at the end is threaded; the rest is a plain 4 mm shank. The nut
                      // stops where the thread ends, 34 mm from the head, and the thinner corners are 38.5 mm
nut_phase   = 0;      // only for check_bolt_nut: turns the nut to where it would sit on the thread
bolt_flat   = 1.55;   // the rod is trimmed flat this far above and below its centre, to sit on the bed
nut_d       = 14;
nut_h       = 7;

/* [Electronics case] */
// This first case is for the plug-together alternative (two purchased boards). The case for the
// custom board is further down, under "case for the custom board". All positions below are in "board coordinates": millimetres
// from the bottom-left corner of the fan controller board, looking into the open case with the
// fan headers along the bottom edge. Board dimensions are from the makers' published design files.
case_depth = 27;    // inside depth: room for the fan plug and the bend in its cable
case_wall  = 2.4;
case_floor = 3;
lid_thk    = 2.4;
ear_w      = 20;    // mounting ears that share the fan's two top bolts
ear_h      = 17;
pilot_d    = 2.6;   // M3 screw cutting its own thread
// Arthofer / Elecrow WiFi Fancontroller rev 3.x: 70 x 45 mm, M3 holes 5 mm in from each corner
fc_pcb     = [70, 45];
fc_holes   = [[5, 5], [65, 5], [5, 40], [65, 40]];
fc_lift    = 5;     // posts under it: its connector pins stick out 2.3 mm underneath
fc_thk     = 1.6;
// SparkFun Qwiic Thermocouple Amplifier, MCP9600, PCC connector: 39.4 x 25.4 mm, lying with its
// socket (which is on the underside and overhangs the end by 3 mm) pointing out of the left wall
tc_pcb      = [39.37, 25.4];
tc_corner   = [28.4, 56];  // bottom-right corner of the reader board
tc_socket_h = 8.0;         // height of the thermocouple socket under the board. Measure yours.
tc_lift     = tc_socket_h + 0.5;
tc_holes    = [[-19.05, 2.54], [-19.05, 22.86]];   // from tc_corner
// the cavity and the outer wall, as outlines. The cut-away bottom-left corner is where the
// 12 V plug reaches the board's jack.
case_in  = [[-0.5, -8], [71.1, -8], [71.1, 89.5], [-11, 89.5], [-11, 25.5], [-0.5, 25.5]];
case_out = [[-2.9, -10.4], [73.5, -10.4], [73.5, 91.9], [-14, 91.9], [-14, 23.1], [-2.9, 23.1]];
case_o   = [-29.75, 10.4];  // where board coordinates sit in the box part: body centred, bottom edge at y = 0
lid_screws = [[3.1, -4.4], [67.5, -4.4], [67.5, 85.9], [-7.4, 85.9]];

// ---------------------------------------------------------------- derived
pocket_r = fan_bore/2;                 // the disc turns in a pocket in the spacer
disc_r   = pocket_r - disc_gap;
slot_half = lever_travel/2 + asin(lever_w/2/pocket_r) + 0.4;   // half-angle of the lever's slot; its ends are the stops
funnel_r0 = fan_bore/2 - 2;
assert(win_angle <= 180/win_n - 4, "windows too wide: the damper would not close");
assert(spacer_thk - spacer_lip >= disc_thk + 0.25, "disc pocket too shallow");

// ---------------------------------------------------------------- helpers
module rsq(size, r) {
    s = is_list(size) ? size : [size, size];
    offset(r) square([s[0] - 2*r, s[1] - 2*r], center = true);
}

module bolt_holes(h, d = bolt_d) {
    for (x = [-1, 1], y = [-1, 1])
        translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -eps]) cylinder(d = d, h = h + 2*eps);
}

module sector2d(r_in, r_out, a0, a1) {
    n = ceil((a1 - a0)/2);
    polygon(concat(
        [for (i = [0:n])     let(a = a0 + (a1 - a0)*i/n) [r_out*cos(a), r_out*sin(a)]],
        [for (i = [n:-1:0])  let(a = a0 + (a1 - a0)*i/n) [r_in*cos(a),  r_in*sin(a)]]));
}

// the shutter windows, evenly spaced, the first centred half a pitch from +X
module windows(h) {
    translate([0, 0, -eps]) linear_extrude(h + 2*eps)
        for (i = [0 : win_n - 1]) let(c = (i + 0.5)*360/win_n)
            offset(win_corner) offset(delta = -win_corner)
                sector2d(win_r_in, win_r_out, c - win_angle/2, c + win_angle/2);
}

// ---------------------------------------------------------------- parts
// Spacer between fan and damper plate. Print flat, fan side down, no supports.
// The disc drops into its pocket from the plate side; the lever comes out through the slot
// on the +X side and clicks along the shelf.
module spacer() {
    difference() {
        union() {
            linear_extrude(spacer_thk) rsq(fan_size, corner_r);
            linear_extrude(spacer_lip) sector2d(fan_bore/2 - 6, shelf_r, -slot_half - 4, slot_half + 4);   // shelf
        }
        translate([0, 0, -eps]) cylinder(r = disc_r - 2, h = spacer_thk + 2*eps);                 // air opening, leaves the lip
        translate([0, 0, spacer_lip]) cylinder(r = pocket_r, h = spacer_thk);                     // disc pocket
        translate([0, 0, spacer_lip]) linear_extrude(spacer_thk)                                  // lever slot
            sector2d(pocket_r - 1, shelf_r + 20, -slot_half, slot_half);
        bolt_holes(spacer_thk);
    }
    // detent ridges: the lever's pip drops between two of them every click_step degrees
    n = round(lever_travel/click_step);
    for (j = [0 : n + 1]) rotate(-lever_travel/2 - click_step/2 + j*click_step)
        translate([click_r, 0, spacer_lip - eps]) rotate([90, 0, 90]) translate([0, 0, -2.5])
            linear_extrude(5) polygon([[-1.4, 0], [1.4, 0], [0, ridge_h + eps]]);
    // "more air" wedge: thin at the shut end, thick at the open end
    translate([0, 0, spacer_lip - eps]) linear_extrude(0.6 + eps) polygon(concat(
        [for (a = [-lever_travel/2 : 2.5 : lever_travel/2]) [74.5*cos(a), 74.5*sin(a)]],
        [for (a = [lever_travel/2 : -2.5 : -lever_travel/2])
            let(r = 75.1 + 2.9*(lever_travel/2 - a)/lever_travel) [r*cos(a), r*sin(a)]]));
}

// Fixed half of the shutter. Print flat; the face on the bed is the sealing face (it meets the disc).
module damper_plate() {
    difference() {
        linear_extrude(plate_thk) rsq(fan_size, corner_r);
        bolt_holes(plate_thk);
        windows(plate_thk);
    }
}

// Rotating half of the shutter, with its lever. Print with the plain face on the bed (that face
// seals against the plate); the lever's pip and grip face up. In this drawing the disc is wide
// open (windows lined up with the plate's) and the lever sits at the "open" end of its slot.
module shutter_disc(body = true, pip = true) {
    a0 = -lever_travel/2;
    if (body) difference() {
        cylinder(r = disc_r, h = disc_thk);
        windows(disc_thk);
    }
    // Lever. z = 0 is the face against the plate; the shelf it clicks along is disc_thk + 0.3 above that.
    zs = spacer_thk - spacer_lip;          // where the shelf surface is, in these coordinates
    w = lever_w/2;
    if (body) rotate(a0) {
        translate([disc_r - 3, -w, 0]) cube([pocket_r + 1.5 - (disc_r - 3), lever_w, disc_thk]);     // root, through the slot
        for (sy = [-1, 1]) translate([pocket_r + 1.4, sy > 0 ? 3.1 : -w, 0])                         // two stiff rails
            cube([80.6 - pocket_r - 1.4, w - 3.1, 2.0]);
        translate([80.5, -7, 0]) cube([9.5, 14, 6]);                                                 // grip
        // spring finger between the rails, fixed at the grip, free at the inner end
        translate([click_r - 1.7, -2.5, 0]) cube([80.6 - (click_r - 1.7), 5, finger_thk]);
    }
    // pip: a V that sits between two ridges, 0.3 clear of the shelf; the finger presses it there
    if (pip) rotate(a0) {
        translate([click_r, 0, 0]) rotate([90, 0, 90]) translate([0, 0, -1.5]) linear_extrude(3)
            polygon([[-1.43, finger_thk - eps], [1.43, finger_thk - eps], [1.43, zs - ridge_h],
                     [0.45, zs - 0.3], [-0.45, zs - 0.3], [-1.43, zs - ridge_h]]);
    }
}

// Reducer from the fan bore to the hose stub. Print flange-down, no supports.
module funnel() {
    z1 = flange_thk + cone_h;
    difference() {
        union() {
            linear_extrude(flange_thk) rsq(fan_size, corner_r);
            cylinder(r1 = funnel_r0 + funnel_wall, r2 = stub_od/2, h = z1);
            translate([0, 0, z1 - eps]) cylinder(d = stub_od, h = stub_len - 1);
            translate([0, 0, z1 + stub_len - 1 - eps]) cylinder(d1 = stub_od, d2 = stub_od - 1.2, h = 1);
        }
        translate([0, 0, -eps]) cylinder(r1 = funnel_r0, r2 = stub_id/2, h = z1 + eps);
        translate([0, 0, z1 - eps]) cylinder(d = stub_id, h = stub_len + 1);
        bolt_holes(flange_thk);
    }
}

module vent_plate_blank() {
    if (vent_curve_r <= 0) {
        linear_extrude(vent_t) rsq([vent_w, vent_h], vent_corner);
    } else {
        sag = vent_curve_r - sqrt(vent_curve_r*vent_curve_r - vent_w*vent_w/4);
        intersection() {
            translate([0, 0, -vent_curve_r]) rotate([90, 0, 0])
                difference() {
                    cylinder(r = vent_curve_r + vent_t, h = vent_h + 2, center = true, $fn = 360);
                    cylinder(r = vent_curve_r, h = vent_h + 4, center = true, $fn = 360);
                }
            translate([0, 0, -sag - 1]) linear_extrude(sag + vent_t + 2) rsq([vent_w, vent_h], vent_corner);
        }
    }
}

// Plate that sits in the egg's draft door track, stub pointing out.
// Flat version: print plate-down. Curved version: print standing on a long edge.
module vent_plate() {
    difference() {
        union() {
            vent_plate_blank();
            if (vent_curve_r <= 0 && vent_pad_t > vent_t)
                linear_extrude(vent_pad_t) rsq([vent_w - 2*vent_edge, vent_h - 2*vent_edge], vent_corner);
            cylinder(d1 = stub_od + 10, d2 = stub_od, h = vent_t + 5);
            cylinder(d = stub_od, h = vent_t + vent_stub_len - 1);
            translate([0, 0, vent_t + vent_stub_len - 1 - eps]) cylinder(d1 = stub_od, d2 = stub_od - 1.2, h = 1);
        }
        translate([0, 0, -vent_w]) cylinder(d = stub_id, h = 2*vent_w);
    }
}

// A thin outline of the vent plate: a few minutes' print to try in the track before the real one.
module vent_fit_test() {
    linear_extrude(vent_t) difference() {
        rsq([vent_w, vent_h], vent_corner);
        rsq([vent_w - 14, vent_h - 14], vent_corner);
    }
}

// Sleeve with a centre stop. Print upright.
module coupler() {
    ri = (stub_od + coupler_fit)/2;
    ro = ri + coupler_wall;
    rs = stub_id/2;
    m  = coupler_len/2;
    d  = ri - rs;
    rotate_extrude() polygon([
        [ri, 0], [ro, 0], [ro, coupler_len], [ri, coupler_len],
        [ri, m + d + 0.75], [rs, m + 0.75], [rs, m - 0.75], [ri, m - d - 0.75]]);
}

module rounded(r) { offset(r = r) offset(delta = -r) children(); }

// Floor outline in box coordinates: the case body above y = 0, a foot as wide as the fan, and
// two ears hanging below it onto the fan's top corners.
module box_outline() {
    translate(case_o) rounded(2) polygon(case_out);
    translate([0, 4]) rsq([fan_size, 8], 3);
    for (s = [-1, 1]) hull() {
        translate([s*(fan_size/2 - ear_w/2), 2]) square([ear_w, 4], center = true);
        translate([s*(fan_size/2 - corner_r), -ear_h + corner_r]) circle(r = corner_r);
        translate([s*(fan_size/2 - ear_w + 2), -ear_h + 2]) circle(r = 2);
    }
}

// Screw posts for the two boards, in board coordinates, standing on z = 0.
module board_posts() {
    for (h = fc_holes) translate([h[0], h[1], 0]) difference() {
        cylinder(d = 7, h = fc_lift);
        translate([0, 0, -2]) cylinder(d = pilot_d, h = fc_lift + 2 + eps);
    }
    for (h = tc_holes) translate([tc_corner[0] + h[0], tc_corner[1] + h[1], 0]) difference() {
        cylinder(d = 5.6, h = tc_lift);
        translate([0, 0, tc_lift - 7]) cylinder(d = pilot_d, h = 7 + eps);
    }
}

// Electronics case. Print floor-down. The ears take the fan's two top bolts and the case
// stands above the fan.
module box() {
    zt = case_floor + case_depth;
    fc_top = case_floor + fc_lift + fc_thk;      // top face of the fan controller board
    difference() {
        union() {
            linear_extrude(case_floor) box_outline();
            translate(case_o) linear_extrude(zt) rounded(2) polygon(case_out);
        }
        translate(case_o) {
            // cavity
            translate([0, 0, case_floor]) linear_extrude(case_depth + eps) rounded(1) polygon(case_in);
            // pilot holes of the fan board's posts run on into the floor
            for (h = fc_holes) translate([h[0], h[1], 1]) cylinder(d = pilot_d, h = case_floor);
            // 12 V jack: it pokes through the wall, so its opening runs to the top and the board drops in
            translate([-2.9 - eps, 10.6, fc_top - 0.5]) cube([2.4 + 2*eps, 10.5, zt]);
            // USB-C, right wall
            translate([71.1 - eps, 21.5, fc_top + 1.3 - 4]) cube([case_wall + 2*eps, 13, 8]);
            // fan lead: a notch in the bottom wall, open to the lid
            translate([28, -10.4 - eps, zt - 8]) cube([14, case_wall + 2*eps, 8 + eps]);
            // thermocouple socket, left wall
            translate([-14 - eps, tc_corner[1] + 4.5, case_floor - eps]) cube([3 + 2*eps, 16.4, tc_lift + 0.4]);
        }
        // ear bolt holes
        for (s = [-1, 1]) translate([s*fan_hole_pitch/2, -(fan_size - fan_hole_pitch)/2, -eps])
            cylinder(d = bolt_d, h = case_floor + 2*eps);
    }
    translate([case_o[0], case_o[1], case_floor - eps]) {
        board_posts();
        for (p = lid_screws) translate([p[0], p[1], 0]) difference() {   // lid screw bosses
            cylinder(d = 7.2, h = case_depth);
            translate([0, 0, case_depth - 12]) cylinder(d = pilot_d, h = 12 + eps);
        }
    }
}

// Optional display: Adafruit 0.96 in 128x64 OLED, STEMMA QT version (product 326). It hangs
// from the inside of the lid, screen against a window. Dimensions from Adafruit's board file.
oled_pcb   = [29.21, 31.75];
oled_hole  = [12.065, 13.335];   // its four 2.5 mm holes, from the board centre
oled_view  = [23.5, 12.5];       // window: the lit area plus a little
oled_view_dy = 3.5;              // the lit area sits this far above the board centre
oled_glass = 1.6;                // thickness of the screen on the board
oled_at     = [48, 72.5];        // board centre, two-board case
oled_at_pcb = [45, 42];          // board centre, custom-board case

module oled_window(c) {          // cut from the lid
    translate([c[0], c[1] + oled_view_dy, 0]) hull() {
        translate([0, 0, -eps]) linear_extrude(eps) square(oled_view, center = true);
        translate([0, 0, lid_thk]) linear_extrude(eps) square([oled_view[0] + 3, oled_view[1] + 3], center = true);
    }
}
module oled_pegs(c) {            // added under the lid: the board pushes onto these; a dab of hot glue keeps it
    for (sx = [-1, 1], sy = [-1, 1]) translate([c[0] + sx*oled_hole[0], c[1] + sy*oled_hole[1], 0]) mirror([0, 0, 1]) {
        cylinder(d = 3.6, h = oled_glass + 0.3);
        cylinder(d = 2.2, h = oled_glass + 0.3 + 3.2);
    }
}
module oled_mock(c) {            // the display and the room its plugs need, hanging under the lid
    zb = -(oled_glass + 0.3) - 1.6;
    translate([c[0], c[1], 0]) {
        color("black") translate([-oled_pcb[0]/2, -oled_pcb[1]/2, zb + 0.05]) difference() {
            cube([oled_pcb[0], oled_pcb[1], 1.5]);
            for (sx = [-1, 1], sy = [-1, 1]) translate([oled_pcb[0]/2 + sx*oled_hole[0], oled_pcb[1]/2 + sy*oled_hole[1], -1]) cylinder(d = 2.5, h = 4);
        }
        color("midnightblue") translate([-13.35, -8.2, -oled_glass - 0.2]) cube([26.7, 19.26, oled_glass]);       // the screen
        color("dimgray") translate([-oled_pcb[0]/2 + 4.5, -oled_pcb[1]/2 + 4.5, zb - 3.2]) cube([oled_pcb[0] - 9, oled_pcb[1] - 9, 3.2]);   // parts on the back
        color("red") for (s = [-1, 1]) translate([s > 0 ? oled_pcb[0]/2 - 5 : -oled_pcb[0]/2 - 8, 0.635 - 3, zb - 3.2]) cube([13, 6, 3.2]);   // Qwiic sockets, plugs and cable starts
    }
}

// The other display: the common blue four-pin 0.96 in SSD1306 module (pins labelled GND VCC SCL SDA
// along its top edge, as sold in multi-packs). Sizes are the usual ones for this module, not
// measured from a part in hand: check the first three against yours before printing.
og_pcb     = [27.3, 27.8];   // board, width x height
og_top     = 4.7;            // from the board's top edge down to the top of the glass
og_lit_top = 6.8;            // from the board's top edge down to the top of the lit area
og_view    = [24.5, 13.5];   // window: the lit area (21.7 x 10.9) plus a margin for boards that differ
og_glass   = 1.7;            // how far the screen stands above the board
og_fit     = 0.4;            // play between the board and its frame, each side

module og_window(c) {
    cy = c[1] + og_pcb[1]/2 - og_lit_top - 10.9/2;       // centre of the lit area
    translate([c[0], cy, 0]) hull() {
        translate([0, 0, -eps]) linear_extrude(eps) square(og_view, center = true);
        translate([0, 0, lid_thk]) linear_extrude(eps) square([og_view[0] + 3, og_view[1] + 3], center = true);
    }
}
module og_frame(c) {             // four corner guides under the lid; the board drops between them, screen to the window
    h = og_glass + 1.6 + 0.9; t = 1.6; leg = 5;
    w = og_pcb[0] + 2*og_fit; d = og_pcb[1] + 2*og_fit;
    translate([c[0] - w/2, c[1] - d/2, 0]) mirror([0, 0, 1])
        for (cx = [0, 1], cy = [0, 1]) translate([cx*w, cy*d, -eps]) mirror([cx, 0, 0]) mirror([0, cy, 0])
            linear_extrude(h + eps) difference() {
                translate([-t, -t]) square([leg + t, leg + t]);
                square([leg + 1, leg + 1]);
            }
}
module og_mock(c) {              // the module, the sockets pushed onto its pins, and the first bend of their wires
    zb = -og_glass - 0.15 - 1.6;
    translate([c[0], c[1], 0]) {
        color("royalblue") translate([-og_pcb[0]/2, -og_pcb[1]/2, zb]) cube([og_pcb[0], og_pcb[1], 1.6]);
        color("black") translate([-13.35, og_pcb[1]/2 - og_top - 19.26, -og_glass - 0.1]) cube([26.7, 19.26, og_glass]);
        color("dimgray") translate([-5.2, og_pcb[1]/2 - 3.9, zb - 2.5]) cube([10.4, 2.6, 2.5]);        // pin strip
        color("red") translate([-5.4, og_pcb[1]/2 - 4.1, zb - 2.5 - 14]) cube([10.8, 3.0, 14]);       // jumper sockets
        color("red") translate([-5.4, og_pcb[1]/2 - 12, zb - 2.5 - 14 - 5]) cube([10.8, 11, 5]);      // wires turning away
    }
}

// Lid, modelled outer face up. Print it flipped (outer face on the bed).
module lid(oled = false) {
    if (oled) translate(case_o) oled_pegs(oled_at);
    translate(case_o) {
        difference() {
            linear_extrude(lid_thk) rounded(2) polygon(case_out);
            if (oled) oled_window(oled_at);
            for (p = lid_screws) translate([p[0], p[1], 0]) {
                translate([0, 0, -eps]) cylinder(d = 3.4, h = lid_thk + 2*eps);
                translate([0, 0, lid_thk - 1.2]) cylinder(d1 = 3.4, d2 = 6.4, h = 1.2 + 2*eps);
            }
        }
        // tongue that fills the wall slot above the 12 V jack
        tongue = case_depth - (fc_lift + fc_thk + 10.8) - 0.8;
        translate([-2.7, 10.9, -tongue]) cube([2.0, 9.9, tongue + eps]);
    }
}

// A thin plate carrying the screw posts for both boards. Print this first (a few minutes)
// and check that each board's holes line up before committing to the full case.
module fit_test() {
    linear_extrude(1.2) rounded(1) polygon(case_in);
    translate([0, 0, 1.2 - eps]) board_posts();
}

// Stand-ins for the purchased boards at nominal size, with the room their plugs and cables
// need. Board coordinates, z = 0 on the inside floor. For the pictures and the clash checks only.
module part_mocks(which = -1) {
    g = 0.05;   // boards rest on their posts; the gap keeps "touching" from reading as a clash
    if (which < 0 || which == 0) translate([0, 0, fc_lift + g]) {           // fan controller
        t = fc_thk;
        color("seagreen") cube([fc_pcb[0], fc_pcb[1], t]);
        color("silver") {
            translate([-3.05, 11.2, t]) cube([14.45, 9.3, 10.8]);                           // 12 V jack
            translate([0.5, 11.5, -2.3]) cube([10.5, 8.7, 2.3 - g]);                        // its pins
            translate([63, 23.45, t - 0.8]) cube([7.9, 9.1, 4.2]);                           // USB-C
            translate([28, 25.2, t]) cube([14, 13.6, 2.5]);                                   // radio module
            for (h = fc_holes) translate([h[0], h[1], t]) cylinder(d = 6, h = 2.6);           // screw heads
        }
        color("dimgray") for (x = [10.85, 23.55, 36.25, 48.95]) {                             // fan headers
            translate([x, 0.91, t]) cube([10.2, 5.84, 10.1]);
            translate([x + 1, 2.3, -1.9]) cube([8.2, 2.5, 1.9 - g]);
        }
        color("black") translate([35.6, 0.4, t + 10.1]) cube([11.5, 6.9, 10]);               // fan plug and cable bend, third header
        color("ivory") translate([0.75, 26.5, t]) cube([4.95, 6, 3]);                         // Qwiic socket
        color("red") translate([-7.5, 26.7, t + 0.3]) cube([8.25, 5.6, 2.6]);                 // Qwiic plug and the start of its cable
        color("black") {                                                                      // plugs outside the case
            translate([-3.05, 15.85, t + 6.5]) rotate([0, -90, 0]) cylinder(d = 12, h = 40);  // 12 V plug
            translate([70.9, 22.3, t + 1.3 - 3.3]) cube([30, 11.4, 6.6]);                     // USB-C plug
        }
    }
    if (which < 0 || which == 1) translate([tc_corner[0], tc_corner[1], tc_lift + g]) {      // thermocouple reader
        color("firebrick") translate([-tc_pcb[0], 0, 0]) cube([tc_pcb[0], tc_pcb[1], 1.6]);
        color("gold") translate([-42.42, 4.95, -tc_socket_h]) cube([20.83, 15.5, tc_socket_h - g]);   // socket, underneath
        color("ivory") for (y = [0.4, tc_pcb[1] - 5.0]) translate([-12.065 - 3, y, 1.6]) cube([6, 4.6, 3]);   // Qwiic sockets
        color("red") translate([-12.065 - 2.8, -8, 1.9]) cube([5.6, 8.4, 2.6]);               // Qwiic plug, lower socket
        color("silver") for (h = tc_holes) translate([h[0], h[1], 1.6]) cylinder(d = 6, h = 2.6);
        color("gold") translate([-42.42 - 22, 12.7 - 8, -tc_socket_h - 0.2]) cube([22, 16, 8.2]);   // thermocouple plug, outside
    }
}

// ---------------------------------------------------------------- case for the custom board (pcb/)
// Same idea as the case above, for the single 80 x 58 mm board. Board coordinates again:
// millimetres from the board's bottom-left corner, fan header along the bottom edge.
case_depth_deep = 37;   // inside depth of box_pcb_deep
pb       = [80, 58];
pb_holes = [[3.5, 3.5], [76.5, 3.5], [3.5, 54.5], [76.5, 54.5]];
pb_in    = [[-0.6, -8], [80.6, -8], [80.6, 66], [-0.6, 66]];
pb_out   = [[-3, -10.4], [83, -10.4], [83, 68.4], [-3, 68.4]];
pb_o     = [-40, 10.4];
pb_lid_screws = [[3, -4.4], [77, -4.4], [77, 62.4], [3, 62.4]];

module pcb_posts() {
    for (h = pb_holes) translate([h[0], h[1], 0]) difference() {
        cylinder(d = 7, h = fc_lift);
        translate([0, 0, -2]) cylinder(d = pilot_d, h = fc_lift + 2 + eps);
    }
}

// d = inside depth. The standard 27 mm suits the board alone or with a side-plugged display;
// a display with pins and jumper sockets sticking out of its back needs the deeper one.
module pcb_box(d = case_depth) {
    zt = case_floor + d;
    top = case_floor + fc_lift + fc_thk;         // top face of the board
    difference() {
        union() {
            linear_extrude(case_floor) {
                translate(pb_o) rounded(2) polygon(pb_out);
                translate([0, 4]) rsq([fan_size, 8], 3);
                for (s = [-1, 1]) hull() {
                    translate([s*(fan_size/2 - ear_w/2), 2]) square([ear_w, 4], center = true);
                    translate([s*(fan_size/2 - corner_r), -ear_h + corner_r]) circle(r = corner_r);
                    translate([s*(fan_size/2 - ear_w + 2), -ear_h + 2]) circle(r = 2);
                }
            }
            translate(pb_o) linear_extrude(zt) rounded(2) polygon(pb_out);
        }
        translate(pb_o) {
            translate([0, 0, case_floor]) linear_extrude(d + eps) rounded(1) polygon(pb_in);
            for (h = pb_holes) translate([h[0], h[1], 1]) cylinder(d = pilot_d, h = case_floor);
            // 12 V jack (DC-005: 9 mm wide, barrel axis on its pin line, 6.5 mm above the board) and the body of its plug
            translate([-3 - eps, 19.0 - 6.75, top - 0.4]) cube([2.4 + 2*eps, 13.5, 13.4]);
            translate([-3 - eps, 34.5, top + 1.6 - 4]) cube([2.4 + 2*eps, 13, 8]);           // USB-C, left wall
            translate([33, -10.4 - eps, zt - 8]) cube([14, case_wall + 2*eps, 8 + eps]);     // fan lead
            translate([51.5, -10.4 - eps, zt - 8]) cube([8, case_wall + 2*eps, 8 + eps]);    // servo lead
            for (y = [41.2, 25.2]) translate([80.6 - eps, y, top + 1]) cube([case_wall + 2*eps, 8, zt]);   // thermocouple wires, right wall
            translate([80.6 - eps, 8, top + 0.5]) cube([case_wall + 2*eps, 7, zt]);          // Qwiic cable, if a display hangs outside
        }
        for (s = [-1, 1]) translate([s*fan_hole_pitch/2, -(fan_size - fan_hole_pitch)/2, -eps])
            cylinder(d = bolt_d, h = case_floor + 2*eps);
    }
    translate([pb_o[0], pb_o[1], case_floor - eps]) {
        pcb_posts();
        for (p = pb_lid_screws) translate([p[0], p[1], 0]) difference() {
            cylinder(d = 7.2, h = d);
            translate([0, 0, d - 12]) cylinder(d = pilot_d, h = 12 + eps);
        }
    }
}

// oled: false = plain lid, true = Adafruit 326 on pegs, "generic" = the blue four-pin module in a frame
module pcb_lid(oled = false) {
    if (oled == true) translate(pb_o) oled_pegs(oled_at_pcb);
    if (oled == "generic") translate(pb_o) og_frame(oled_at_pcb);
    translate(pb_o) difference() {
        linear_extrude(lid_thk) rounded(2) polygon(pb_out);
        if (oled == true) oled_window(oled_at_pcb);
        if (oled == "generic") og_window(oled_at_pcb);
        if (oled == false) translate([57, 48, -eps]) cylinder(d = 3, h = lid_thk + 2*eps);     // the status light shows through here
        for (p = pb_lid_screws) translate([p[0], p[1], 0]) {
            translate([0, 0, -eps]) cylinder(d = 3.4, h = lid_thk + 2*eps);
            translate([0, 0, lid_thk - 1.2]) cylinder(d1 = 3.4, d2 = 6.4, h = 1.2 + 2*eps);
        }
    }
}

// The custom board with its tall parts, plugs and wires. For the picture and the clash check.
// usb = false leaves out the USB plug, which is only there while loading firmware.
module pcb_mock(usb = true) {
    g = 0.05; t = fc_thk;
    translate([0, 0, fc_lift + g]) {
        color("seagreen") cube([pb[0], pb[1], t]);
        color("silver") {
            translate([-0.2, 14.5, t]) cube([14.2, 9, 11]);                       // 12 V jack, DC-005
            translate([0.5, 13, -2.3]) cube([14, 10, 2.3 - g]);
            translate([-0.47, 35.66, t]) cube([9.5, 10.68, 3.3]);                 // USB-C
            translate([31, 32.5, t]) cube([18, 25.5, 3.3]);                       // radio module
            for (h = pb_holes) translate([h[0], h[1], t]) cylinder(d = 6, h = 2.6);
        }
        color("dimgray") {
            translate([34.2, 0.7, t]) cube([11.2, 7, 10.1]);                      // fan header
            translate([35, 2.5, -1.9]) cube([9.6, 2.5, 1.9 - g]);
            translate([51.2, 1.7, t]) cube([8.7, 3.6, 8.6]);                      // servo header
        }
        color("black") {
            translate([34.2, 0.4, t + 10.1]) cube([11.5, 7.3, 10]);               // fan plug and cable bend
            translate([-0.2, 19.0, t + 6.5]) rotate([0, -90, 0]) cylinder(d = 12, h = 40);        // 12 V plug
            if (usb) translate([-0.47 - 30, 35.3, t + 1.6 - 3.3]) cube([30, 11.4, 6.6]);   // USB-C plug
        }
        color("green") for (y = [41, 25]) {                                       // screw terminals and their wires
            translate([71.4, y, t]) cube([8.7, 8.4, 9]);
            translate([73, y + 1, -3]) cube([4, 6, 3 - g]);
            color("gold") translate([80, y + 2.2, t + 2]) cube([14, 4, 3]);
        }
        color("ivory") translate([72.6, 7.6, t]) cube([6, 7.8, 3]);               // Qwiic socket
    }
}

// ---------------------------------------------------------------- printed clamps
stack_bottom = fan_thk + spacer_thk + plate_thk + flange_thk;   // fan's intake face to the funnel flange's top face
stack_top    = stack_bottom + case_floor;                       // the same where the case's ears sit on the fan
clamp_yc     = fan_size/2 - clamp_w/2;                          // clips sit right at the corners, clear of the lever's shelf
function wedge_h(u) = wedge_tip + (clamp_reach + wedge_lead - u)/wedge_taper;   // wedge thickness, u mm in from the stack's edge

// Clip profile. u = distance in from the stack's edge, v = distance from the fan-side face.
module clamp_profile(T) {
    c = clamp_fit; S = clamp_spine; J = clamp_jaw; R = clamp_reach;
    top = T + wedge_h(-c) + J;
    offset(r = -1) offset(r = 1) polygon([
        [-c - S, -clamp_play - J], [R, -clamp_play - J], [R, -clamp_play], [-c, -clamp_play],
        [-c, T + wedge_h(-c)], [R, T + wedge_h(R)], [R, top], [-c - S, top]]);
}

// One clip for a stack T thick. Print as exported: lying on its side, no supports.
module clamp(T) {
    c = clamp_fit; S = clamp_spine;
    difference() {
        linear_extrude(clamp_w) clamp_profile(T);
        // window through the spine for the wedge; its roof follows the wedge's slope
        translate([0, 0, (clamp_w - wedge_w - 0.6)/2]) linear_extrude(wedge_w + 0.6) polygon([
            [-c - S - 1, T - 0.4], [-c + 1.5, T - 0.4],
            [-c + 1.5, T + wedge_h(-c + 1.5) + 0.4], [-c - S - 1, T + wedge_h(-c - S - 1) + 0.4]]);
    }
}

// The wedge. Print as exported: on its side, so both sliding faces come out smooth.
module clamp_wedge() {
    L = clamp_reach + wedge_lead + clamp_fit + clamp_spine + wedge_spare;   // tip to head
    linear_extrude(wedge_w) polygon([
        [0, 0], [L + 6, 0], [L + 6, 9], [L, 9], [L, wedge_tip + L/wedge_taper], [0, wedge_tip]]);
}

// Alignment pin for a stack T thick: 1 mm shorter than the stack, flat underneath so it prints lying down.
module stack_pin(T) {
    L = T - 1;
    intersection() {
        rotate([0, 90, 0]) hull() {
            translate([0, 0, 0.6]) cylinder(d = pin_d, h = L - 1.2, $fn = 32);
            cylinder(d = pin_d - 1.2, h = L, $fn = 32);
        }
        translate([-1, -pin_d, -pin_d/2 + 0.5]) cube([L + 2, 2*pin_d, pin_d]);
    }
}

// Everything for one unit, laid out to print in one go.
module clamp_set() {
    y0 = clamp_play + clamp_jaw;
    for (i = [0, 1]) {
        translate([i*30, y0, 0]) clamp(stack_top);
        translate([60 + i*30, y0, 0]) clamp(stack_bottom);
    }
    for (i = [0 : 3]) translate([-7, -14 - i*13, 0]) clamp_wedge();
    for (i = [0, 1]) {
        translate([52, -12 - i*9, pin_d/2 - 0.5]) stack_pin(stack_top);
        translate([52, -32 - i*9, pin_d/2 - 0.5]) stack_pin(stack_bottom);
    }
}

// The clamps as they sit on the assembled stack (assembly coordinates: z = 0 is the damper plate's fan-side face).
// back = how far each wedge is drawn short of fully home; the clash check uses a little, so that
// faces which touch in use do not count as a clash.
module placed_clamps(back = 0, pins = true, wedges_only = false, clips_only = false) {
    zt = plate_thk + flange_thk;                                // top face of the funnel flange
    for (sx = [-1, 1], sy = [-1, 1]) {
        T = sy > 0 ? stack_top : stack_bottom;
        yc = sy*clamp_yc;
        color("crimson") if (!wedges_only) multmatrix([[-sx, 0, 0, sx*fan_size/2], [0, 0, 1, yc - clamp_w/2], [0, 1, 0, zt - T], [0, 0, 0, 1]]) clamp(T);
        ut = clamp_reach + wedge_lead - back;                   // where the wedge's tip is
        color("gold") if (!clips_only) multmatrix([[sx, 0, 0, sx*(fan_size/2 - ut)], [0, 0, 1, yc - wedge_w/2], [0, 1, 0, zt + (back > 0 ? 0.02 : 0)], [0, 0, 0, 1]])
            clamp_wedge();
        if (pins) color("white") translate([sx*fan_hole_pitch/2, sy*fan_hole_pitch/2, zt - T + 0.5]) rotate([0, -90, 0]) stack_pin(T);
    }
}

// ---------------------------------------------------------------- nozzle adapter
// One ridge wound round the neck. Its underside (as printed, sleeve end down) slopes, steeply,
// so it prints without supports; its top side is nearly square, like the original's fins.
module nozzle_ridge(len, pitch) {
    rr = (nozzle_root_d - nozzle_shrink)/2; rc = (nozzle_thread_d - nozzle_shrink)/2; d = rc - rr;
    lo = 0.8; up = 0.2; n = 90;
    function rad(a) = a < lo ? rr + d*a/lo : a < lo + nozzle_crest ? rc
                    : a < lo + nozzle_crest + up ? rc - d*(a - lo - nozzle_crest)/up
                    : rr - 0.4;                      // between ridges this stays inside the neck's wall, so the two join cleanly
    linear_extrude(height = len, twist = -360*len/pitch, slices = ceil(len/0.2), convexity = 6)
        polygon([for (i = [0 : n - 1]) let(a = pitch*i/n, t = -360*i/n) [rad(a)*cos(t), rad(a)*sin(t)]]);
}

// sl = length of the sleeve end; pitch = thread pitch. Print sleeve end down, no supports.
module nozzle_body(sl, pitch) {
    ri = (stub_od + coupler_fit)/2; ro = ri + coupler_wall;
    rn = (nozzle_root_d - nozzle_shrink)/2; rb = rn - funnel_wall;
    zc = sl + (ro - rn);                                   // where the cone ends and the neck begins
    zt = zc + nozzle_turns*pitch + nozzle_lead;
    d  = (nozzle_thread_d - nozzle_root_d)/2;
    difference() {
        union() {
            rotate_extrude() polygon([[0, 0], [ro, 0], [ro, sl], [rn, zc], [rn, zt - 0.8], [rn - 0.8, zt], [0, zt]]);
            translate([0, 0, zc - d - 0.7]) nozzle_ridge(nozzle_turns*pitch + d + 0.7, pitch);   // starts buried in the cone, so it has no overhang
        }
        // the hollow: socket for the funnel's stub, a 45 degree seat, then the bore
        rotate_extrude() polygon([[0, -1], [ri, -1], [ri, sl], [rb, sl + (ri - rb)], [rb, zt + 1], [0, zt + 1]]);
    }
}

module nozzle_adapter() { nozzle_body(nozzle_sleeve, nozzle_pitch); }

// Just the threaded neck on a short ring: a quick print to try in the metal adapter first.
module nozzle_test() { nozzle_body(3, nozzle_pitch); }

// Three of those with different thread spacings, to find which one the metal adapter takes.
// Notches in the base ring say which is which: one notch = the first spacing, and so on.
nozzle_test_pitches = [3.175, 3.969, 4.763];   // 1/8, 5/32 and 3/16 in
module nozzle_test_set() {
    ro = (stub_od + coupler_fit)/2 + coupler_wall;
    for (i = [0 : len(nozzle_test_pitches) - 1]) translate([i*48, 0, 0]) difference() {
        nozzle_body(3, nozzle_test_pitches[i]);
        for (k = [0 : i]) rotate(k*22) translate([ro + 0.3, 0, -1]) cylinder(d = 3.2, h = 3.6, $fn = 20);
    }
}

// ---------------------------------------------------------------- printed bolts and nuts
module lobe_thread(len, r) {
    linear_extrude(height = len, twist = -360*len/bolt_pitch, slices = ceil(len/0.2), convexity = 6)
        translate([bolt_e, 0]) circle(r = r, $fn = 24);
}

// Bolt with a flat head, drawn lying along +X as it prints. No supports.
module stack_bolt() {
    intersection() {
        union() {
            rotate([0, 90, 0]) cylinder(r = bolt_r + bolt_e, h = bolt_len - bolt_thread + eps, $fn = 36);      // plain shank
            translate([bolt_len - bolt_thread, 0, 0]) rotate([0, 90, 0]) lobe_thread(bolt_thread - 2, bolt_r);    // threaded end
            translate([bolt_len - 2 - eps, 0, 0]) rotate([0, 90, 0])                    // plain lead-in so the nut starts easily
                cylinder(r1 = bolt_r - bolt_e, r2 = bolt_r - bolt_e - 0.5, h = 2, $fn = 36);
            translate([-3, 0, -bolt_flat]) linear_extrude(2*bolt_flat) hull()            // head
                for (y = [-4, 4]) translate([1.5, y]) circle(d = 3, $fn = 24);
        }
        translate([-4, -10, -bolt_flat]) cube([bolt_len + 8, 20, 2*bolt_flat]);
    }
}

// Thumb nut. Print flat. fit = clearance on the bolt's radius; pips = dots on the top face, to tell test nuts apart.
module stack_nut(fit = bolt_fit, pips = 0) {
    difference() {
        linear_extrude(nut_h) difference() {
            circle(d = nut_d);
            for (i = [0 : 5]) rotate(i*60) translate([nut_d/2 + 1.2, 0]) circle(d = 4.4, $fn = 24);   // finger scallops
        }
        translate([0, 0, -1]) lobe_thread(nut_h + 2, bolt_r + fit);
        if (pips > 0) for (k = [0 : pips - 1]) rotate(30 + k*60) translate([5.2, 0, nut_h - 0.6]) cylinder(d = 1.4, h = 1, $fn = 16);
        translate([0, 0, -eps]) cylinder(r1 = bolt_r + bolt_e + 0.7, r2 = bolt_r + bolt_e, h = 0.8, $fn = 36);
        translate([0, 0, nut_h - 0.8 + eps]) cylinder(r1 = bolt_r + bolt_e, r2 = bolt_r + bolt_e + 0.7, h = 0.8, $fn = 36);
    }
}

// The same thumb nut with a plain hole for a metal M4 screw or threaded rod: tap it M4, or let the
// screw cut its own thread. 3.3 mm is the M4 tap drill; small holes print a little undersize, hence the allowance.
m4_pilot_d = 3.5;
module stack_nut_m4() {
    difference() {
        linear_extrude(nut_h) difference() {
            circle(d = nut_d);
            for (i = [0 : 5]) rotate(i*60) translate([nut_d/2 + 1.2, 0]) circle(d = 4.4, $fn = 24);
        }
        translate([0, 0, -1]) cylinder(d = m4_pilot_d, h = nut_h + 2, $fn = 32);
        translate([0, 0, -eps]) cylinder(d1 = 4.6, d2 = m4_pilot_d, h = 0.8, $fn = 32);
    }
}

// Four nuts with more and more clearance, marked with one to four dots: find the one that turns
// freely on a printed bolt without wobbling, then set bolt_fit to its value.
nut_test_fits = [0.3, 0.4, 0.5, 0.6];
module nut_fit_test() {
    for (i = [0 : len(nut_test_fits) - 1]) translate([i*17, 0, 0]) stack_nut(nut_test_fits[i], i + 1);
}

// Four bolts and four nuts, laid out to print in one go.
module bolt_set() {
    for (i = [0 : 3]) {
        translate([0, i*14, bolt_flat]) stack_bolt();
        translate([bolt_len + 14, i*17 + 1, 0]) stack_nut();
    }
}

// Bolts and nuts as fitted: heads on the funnel's flange, nuts on the fan side.
module placed_bolts() {
    zt = plate_thk + flange_thk;
    for (sx = [-1, 1], sy = [-1, 1]) translate([sx*fan_hole_pitch/2, sy*fan_hole_pitch/2, 0]) {
        T = sy > 0 ? stack_top : stack_bottom;
        color("white") translate([0, 0, zt + 0.02]) rotate(atan2(-sx, -sy)) rotate([0, 90, 0]) stack_bolt();   // head lies across the corner, clear of the cone
        color("gold") translate([0, 0, zt - T - nut_h - 0.02]) stack_nut();
    }
}

// ---------------------------------------------------------------- preview
module fan_mock() {
    color("dimgray") difference() {
        linear_extrude(fan_thk) rsq(fan_size, corner_r);
        translate([0, 0, -eps]) cylinder(d = fan_bore, h = fan_thk + 2*eps);
        bolt_holes(fan_thk);
    }
    color("gray") cylinder(d = 42, h = fan_thk);
    color("gray") for (i = [0:6]) rotate(i*360/7) translate([20, -1, 4]) rotate([25, 0, 0]) cube([36, 2, 18]);
}

// The disc as it sits in the stack, turned th degrees from wide open (0) toward shut (lever_travel).
module placed_disc(th, body = true, pip = true) { rotate(th) mirror([0, 0, 1]) shutter_disc(body, pip); }

// two_board = true shows the case for the plug-together alternative instead of the custom board's.
// grill_end = "nozzle": the threaded adapter for a metal fan adapter on the grill; "plate": coupler and vent plate.
module assembly(explode = 0, two_board = false, clamps = true, grill_end = "nozzle") {
    e = explode;
    if (clamps && e == 0) placed_clamps(pins = false);
    translate([0, 0, -spacer_thk - fan_thk - e]) fan_mock();
    color("orange") translate([0, 0, -spacer_thk - 0.5*e]) spacer();
    color("gold") translate([0, 0, -0.2*e]) placed_disc(lever_travel/2);
    color("orange") translate([0, 0, 0.4*e]) damper_plate();
    color("darkorange", 0.9) translate([0, 0, plate_thk + 1.2*e]) funnel();
    zf = plate_thk + flange_thk + cone_h + stub_len + 1.8*e;
    if (grill_end == "plate") {
        color("teal") translate([0, 0, zf - coupler_len/2 + 1]) coupler();
        color("teal") translate([0, 0, zf + vent_t + vent_stub_len + 2 + 0.6*e]) mirror([0, 0, 1]) vent_plate();
    } else color("teal") translate([0, 0, zf - nozzle_sleeve + 0.3 + 0.6*e]) nozzle_adapter();
    // box stands above the fan, floor against the intake face, opening toward the user
    zb = -spacer_thk - fan_thk - 2*e;
    translate([0, fan_size/2, zb]) mirror([0, 0, 1]) {
        if (two_board) {
            color("steelblue") box();
            translate([case_o[0], case_o[1], case_floor]) part_mocks();
            color("lightsteelblue", 0.6) translate([0, 0, case_floor + case_depth + 0.8*e]) lid();
        } else {                                  // custom board, deep box, lid with the four-pin display
            d = case_depth_deep;
            color("steelblue") pcb_box(d);
            translate([pb_o[0], pb_o[1], case_floor]) pcb_mock(usb = false);
            translate([0, 0, case_floor + d + 0.8*e]) {
                translate(pb_o) og_mock(oled_at_pcb);
                color("lightsteelblue", 0.6) pcb_lid("generic");
            }
        }
    }
}

// ---------------------------------------------------------------- dispatch
if (part == "spacer") spacer();
else if (part == "damper_plate") damper_plate();
else if (part == "shutter_disc") shutter_disc();
else if (part == "funnel") funnel();
else if (part == "vent_plate") vent_plate();
else if (part == "vent_fit_test") vent_fit_test();
else if (part == "clamp_top") clamp(stack_top);
else if (part == "clamp_bottom") clamp(stack_bottom);
else if (part == "clamp_wedge") clamp_wedge();
else if (part == "stack_pin_top") translate([0, 0, pin_d/2 - 0.5]) stack_pin(stack_top);
else if (part == "stack_pin_bottom") translate([0, 0, pin_d/2 - 0.5]) stack_pin(stack_bottom);
else if (part == "clamp_set") clamp_set();
else if (part == "nozzle_adapter") nozzle_adapter();
else if (part == "nozzle_test") nozzle_test();
else if (part == "nozzle_test_set") nozzle_test_set();
else if (part == "stack_bolt") translate([0, 0, bolt_flat]) stack_bolt();
else if (part == "stack_nut") stack_nut();
else if (part == "nut_fit_test") nut_fit_test();
else if (part == "stack_nut_m4") stack_nut_m4();
else if (part == "nut_m4_set") for (i = [0 : 3]) translate([i*17, 0, 0]) stack_nut_m4();
else if (part == "bolt_set") bolt_set();
else if (part == "bolt_demo") {                                    // picture only
    color("dimgray") translate([0, 0, -spacer_thk - fan_thk]) difference() {
        linear_extrude(fan_thk) rsq(fan_size, corner_r); translate([0, 0, -1]) cylinder(d = fan_bore, h = fan_thk + 2); bolt_holes(fan_thk); }
    color("orange") translate([0, 0, -spacer_thk]) spacer();
    color("orange") damper_plate();
    color("darkorange") translate([0, 0, plate_thk]) funnel();
    color("steelblue") translate([0, fan_size/2, -spacer_thk - fan_thk]) mirror([0, 0, 1]) pcb_box(case_depth_deep);
    placed_bolts();
}
else if (part == "check_bolts") intersection() {                   // must be empty: printed bolts and nuts touch nothing they should not
    placed_bolts();
    union() {
        translate([0, 0, -spacer_thk - fan_thk]) difference() {
            linear_extrude(fan_thk) rsq(fan_size, corner_r);
            translate([0, 0, -1]) cylinder(d = fan_bore, h = fan_thk + 2);
            bolt_holes(fan_thk, 4.3);                               // a fan's holes are a little smaller than the printed parts'
        }
        translate([0, 0, -spacer_thk]) spacer();
        damper_plate();
        translate([0, 0, plate_thk]) funnel();
        translate([0, fan_size/2, -spacer_thk - fan_thk]) mirror([0, 0, 1]) {
            pcb_box(case_depth_deep);
            translate([pb_o[0], pb_o[1], case_floor]) pcb_mock();
        }
    }
}
else if (part == "check_bolt_nut") intersection() {                // must be empty: the nut turns on the bolt with clearance all round
    rotate([0, -90, 0]) stack_bolt();
    translate([0, 0, bolt_len - bolt_thread + 6]) rotate(nut_phase) stack_nut();   // nut_phase = 45 puts it in step with the thread here
}
else if (part == "clamp_demo") {                                   // picture only: one corner, clip and wedge
    color("dimgray") translate([0, 0, -spacer_thk - fan_thk]) difference() {
        linear_extrude(fan_thk) rsq(fan_size, corner_r); translate([0, 0, -1]) cylinder(d = fan_bore, h = fan_thk + 2); bolt_holes(fan_thk); }
    color("orange") translate([0, 0, -spacer_thk]) spacer();
    color("orange") damper_plate();
    color("darkorange") translate([0, 0, plate_thk]) funnel();
    color("steelblue") translate([0, fan_size/2, -spacer_thk - fan_thk]) mirror([0, 0, 1]) pcb_box(case_depth_deep);
    placed_clamps();
}
else if (part == "check_clamps") intersection() {                  // must be empty: clips, wedges and pins touch nothing they should not
    placed_clamps(back = 0.5);
    union() {
        translate([0, 0, -spacer_thk - fan_thk]) difference() {     // fan frame as a solid block with its bore and holes
            linear_extrude(fan_thk) rsq(fan_size, corner_r);
            translate([0, 0, -1]) cylinder(d = fan_bore, h = fan_thk + 2);
            bolt_holes(fan_thk);
        }
        translate([0, 0, -spacer_thk]) spacer();
        for (th = [0, lever_travel/2, lever_travel]) placed_disc(th);
        damper_plate();
        translate([0, 0, plate_thk]) funnel();
        translate([0, fan_size/2, -spacer_thk - fan_thk]) mirror([0, 0, 1]) {
            pcb_box(case_depth_deep);
            translate([pb_o[0], pb_o[1], case_floor]) pcb_mock();
        }
    }
}
else if (part == "coupler") coupler();
else if (part == "box") box();
else if (part == "lid") translate([0, 0, lid_thk]) rotate([180, 0, 0]) lid();
else if (part == "assembly") rotate([90, 0, 0]) assembly(0);     // as used: fan axis horizontal, box on top
else if (part == "exploded") rotate([90, 0, 0]) assembly(40);
else if (part == "assembly_vent_plate") rotate([90, 0, 0]) assembly(0, grill_end = "plate");
else if (part == "check_nozzle") intersection() {                  // must be empty: the adapter slides over the funnel's stub
    translate([0, 0, flange_thk + cone_h + stub_len - nozzle_sleeve + 0.3]) nozzle_adapter();
    funnel();
}
else if (part == "assembly_two_board") rotate([90, 0, 0]) assembly(0, true);
else if (part == "exploded_two_board") rotate([90, 0, 0]) assembly(40, true);
else if (part == "fit_test") fit_test();
else if (part == "lid_oled") translate([0, 0, lid_thk]) rotate([180, 0, 0]) lid(true);
else if (part == "lid_pcb_oled") translate([0, 0, lid_thk]) rotate([180, 0, 0]) pcb_lid(true);
else if (part == "check_oled") intersection() {                    // must be empty: the display clears the two-board case and its contents
    translate([case_o[0], case_o[1], case_floor + case_depth]) oled_mock(oled_at);
    union() { box(); translate([0, 0, case_floor + case_depth]) lid(true); translate([case_o[0], case_o[1], case_floor]) part_mocks(); }
}
else if (part == "check_oled_pcb") intersection() {                // must be empty: likewise in the custom-board case
    translate([pb_o[0], pb_o[1], case_floor + case_depth]) oled_mock(oled_at_pcb);
    union() { pcb_box(); translate([0, 0, case_floor + case_depth]) pcb_lid(true); translate([pb_o[0], pb_o[1], case_floor]) pcb_mock(); }
}
else if (part == "lid_oled_demo") { color("lightsteelblue") lid(true); translate(case_o) oled_mock(oled_at); }   // picture only
else if (part == "lid_pcb_oled_generic") translate([0, 0, lid_thk]) rotate([180, 0, 0]) pcb_lid("generic");
else if (part == "check_oled_generic") intersection() {            // must be empty: the generic display, its sockets and wires clear the deep box
    translate([pb_o[0], pb_o[1], case_floor + case_depth_deep]) og_mock(oled_at_pcb);
    union() { pcb_box(case_depth_deep); translate([0, 0, case_floor + case_depth_deep]) pcb_lid("generic");
              translate([pb_o[0], pb_o[1], case_floor]) pcb_mock(); }
}
else if (part == "lid_generic_demo") { color("lightsteelblue") pcb_lid("generic"); translate(pb_o) og_mock(oled_at_pcb); }   // picture only
else if (part == "box_pcb") pcb_box();
else if (part == "box_pcb_deep") pcb_box(case_depth_deep);
else if (part == "lid_pcb") translate([0, 0, lid_thk]) rotate([180, 0, 0]) pcb_lid();
else if (part == "box_pcb_filled") { color("steelblue") pcb_box(); translate([pb_o[0], pb_o[1], case_floor]) pcb_mock(); }   // picture only
else if (part == "box_pcb_deep_filled") { color("steelblue") pcb_box(case_depth_deep); translate([pb_o[0], pb_o[1], case_floor]) pcb_mock(usb = false); }   // picture only
else if (part == "check_box_pcb") intersection() {                 // must be empty: the custom board and its plugs clear its case
    translate([pb_o[0], pb_o[1], case_floor]) pcb_mock();
    union() { pcb_box(); translate([0, 0, case_floor + case_depth]) pcb_lid(); }
}
else if (part == "check_box_pcb_deep") intersection() {            // the same for the deeper box
    translate([pb_o[0], pb_o[1], case_floor]) pcb_mock();
    union() { pcb_box(case_depth_deep); translate([0, 0, case_floor + case_depth_deep]) pcb_lid(); }
}
else if (part == "box_filled") { color("steelblue") box(); translate([case_o[0], case_o[1], case_floor]) part_mocks(); }   // picture only
else if (part == "damper_demo") {                                  // picture only: spacer with the disc in it, plate removed
    color("orange") spacer();
    color("gold") translate([0, 0, spacer_thk - 0.15]) placed_disc(lever_travel/2);
}
else if (part == "check_box") intersection() {                     // must be empty: no purchased part touches the print
    translate([case_o[0], case_o[1], case_floor]) part_mocks();
    union() { box(); translate([0, 0, case_floor + case_depth]) lid(); }
}
else if (part == "check_parts") intersection() { part_mocks(0); part_mocks(1); }   // must be empty: the two boards and their plugs do not overlap
else if (part == "check_damper") intersection() {                  // must be empty: disc and lever touch nothing at check_th
    union() {
        translate([0, 0, -0.1]) placed_disc(check_th, pip = false);   // 0.3 mm of float in the pocket: test mid-float
        placed_disc(check_th, body = false);                          // the pip rests in its notch: test where it sits
    }
    union() {
        translate([0, 0, -spacer_thk]) spacer();
        damper_plate();
        translate([0, 0, -spacer_thk - fan_thk]) linear_extrude(fan_thk) rsq(fan_size, corner_r);   // fan frame
    }
}
else if (part == "check_closed") intersection() {                  // must be empty: closed shutter leaves no through-path
    translate([0, 0, -5]) windows(10);
    rotate(lever_travel) translate([0, 0, -5]) windows(10);
}
else assert(false, str("unknown part: ", part));
