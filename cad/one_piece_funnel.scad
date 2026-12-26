// One-piece funnel: damper, funnel and threaded nozzle printed in place as a single part.
// Replaces spacer + shutter disc + damper plate + funnel + nozzle adapter. Stack becomes:
//   (case ears) -> 120 mm fan -> this part -> metal fan adapter on the grill
//
// Print flange down, no supports, in PETG. The separate nozzle is the part that touches the grill's hot
// metal adapter: have it turned in stainless steel (nozzle_metal), or print it in polycarbonate (PC). Not ABS or
// ASA, which give off styrene fumes if they overheat. Every moving surface is a 45 degree slope or
// a vertical wall with `gap` of air around it, so nothing that moves is printed in mid-air:
//
//  * Damper: two nested 45 degree cones with matching windows. The inner one (the rotor) starts
//    on the bed as a ring and turns with a lever that comes out under the flange; a V ridge on
//    the ring sits in a V groove in the flange, so it cannot fall out. Fan pressure pushes the
//    rotor up against the fixed cone, which is what seals it when shut.
//  * Clicks: vertical ridges on the rotor ring and a springy finger in the flange.
//  * Nozzle: a sleeve held on the stub by another V ridge, so it spins to screw into the metal
//    adapter while the rest stays still. Two ways to make it (nozzle_mode):
//      "nipple" (default): no printed or machined nozzle. A shop-bought 1" NPT stainless close
//        nipple (1-1/2 in long) screws into the face plate and slides into a socket on the stub,
//        at whatever angle puts the box upright. nipple_lock picks how it is held:
//          "screws" (default): two M3 x 8 screws through a collar on the socket, 120 degrees apart,
//            cut their own thread in the plastic and bite into the nipple's thread.
//          "clamp": the socket is slotted into fingers with small ridges that match the thread,
//            and a worm-drive hose clamp squeezes them onto it.
//      "snap": a turned stainless steel nozzle (nozzle_metal, machined_parts.py, nozzle_drawing.py).
//        Six slots down the stub make spring fingers whose barbs click into a groove inside the nozzle;
//        the barbs ride round in it, so the nozzle still spins to screw into the face plate.
//      "separate": its own print, so it can be a heat-resistant plastic, since it is the
//        part that touches the grill's hot metal adapter. It slides onto the stub and is held by two
//        pins of 1.75 mm filament pushed through holes in its sleeve; the pins run in a groove round
//        the stub, so it still spins. Pull the pins out with pliers to take it off.
//      "in_place": printed on the funnel. Its underside flares out at 45 degrees from a narrow lip,
//        and the lip rests on twelve small pads one empty layer below it; a twist breaks it free.
//
// UNTESTED DRAFT: nothing here has been printed.
//   openscad -D 'part="one_piece"' -o one_piece_funnel.stl one_piece_funnel.scad
//   part = section | one_piece | rotor | fixed | nozzle | clash (should come out empty)

use <egg_controller.scad>   // nozzle_ridge(): the same thread as the tested nozzle adapter
use <flames.scad>           // tongue(): the flames on the cone

part = "section";
nozzle_mode = "nipple";     // nipple | snap | separate | in_place
slim_flange = true;         // round flange with four bolt ears, instead of a full square: less plastic
th   = -22.5;   // damper angle: -travel/2 = wide open (as printed), +travel/2 = shut

$fn = 120;
eps = 0.01;
s2  = sqrt(2);

// ---- shared with egg_controller.scad: keep these in step
fan_hole_pitch = 105;
bolt_d         = 4.5;
stub_od        = 38.0;
stub_id        = 33.6;
nozzle_root_d  = 31.75;
nozzle_thread_d= 34.93;
nozzle_pitch   = 3.175;
nozzle_turns   = 3.5;
nozzle_lead    = 3;
nozzle_shrink  = 0.3;

/* [Print-in-place clearance] */
gap = 0.5;          // air between every moving surface and its neighbour, measured square to the surface

/* [Flange] */
flange_w  = 136;    // wider than the fan so the groove and the click finger have wall round them
flange_r  = 8;
plate_thk = 5;
hub_r     = 67;
hub_h     = 14;

/* [Rotor: a ring on the bed, then a 45 degree cone] */
ring_ri = 58.3;     // sits outside the fan's 116 mm bore, on the frame
ring_ro = 60.3;
ring_h  = 13;
vr_z    = 8;        // V ridge that keeps it captive
vr_h    = 2;
cone_t  = 1.4;      // wall of both cones (2 mm horizontally per layer, at 45 degrees)

/* [Windows] */
win_n     = 4;
win_angle = 38;
win_r_in  = 41;     // measured flat, looking down the axis. Open area through the slanted cone is ~1.4x this
                    // projection: about 1500 mm2, the same as the original flat damper, for fine control
win_r_out = 50;
win_corner= 2;
travel    = 45;     // open to shut
fslots    = 1;      // >1 splits the fixed cone's windows with ribs (not needed: the cone above a window supports itself)
frib      = 3;      // degrees

/* [Lever] */
lever_w   = 12;
lever_t   = 2.4;
lever_len = 92;
slot_h    = 3.4;    // the lever's tunnel under the flange: 1 mm of air over it

/* [Clicks] */
click_step = 2.5;   // degrees per click
click_h    = 0.8;   // ridge height
click_z    = [2, 7];
finger_t   = 1.0;
finger_w   = 6;
finger_a   = 180;   // where the finger sits, opposite the lever
pip_gap    = 0.35;

/* [Funnel and stub] */
stub_z   = 86;
stub_len = 20;
sr_z     = 98;      // V ridge on the stub that holds the nozzle
sr_h     = 1.2;

/* [Snap: spring fingers on the stub click into a groove inside the (metal) nozzle] */
snap_n     = 6;     // fingers, made by slots down from the top of the stub
snap_slot  = 1.6;   // slot width
snap_len   = 14;    // slot length = finger length. Bending strain ~1.5*t*deflection/len^2 = 1.3%, well inside PETG's ~4%
barb_h     = 1.1;   // how far each finger's barb stands out from the stub
barb_z     = 101;   // bottom of the barbs: a 45 degree back face, so a firm pull still takes the nozzle off
barb_flat  = 1.0;
groove_clr = 0.25;  // air round the barbs in the nozzle's groove, so it spins freely
metal_bore = 28;    // the machined nozzle's bore: a little more open than the printed one's 26.6 mm

/* [Nipple: 1" NPT stainless close nipple, held in a clamped socket on the stub] */
np_od      = 33.4;    // 1" NPT pipe: 1.315 in outside
np_id      = 26.6;    // schedule 40 bore (about 26.6 mm)
np_root_r  = 15.8;    // thread root radius, for the clash check
np_len     = 38.1;    // close nipple, 1-1/2 in
np_pitch   = 25.4/11.5;
sock_od    = 39.6;    // socket round the nipple's end
sock_id    = 34.8;    // standard 33.4 mm, but the one bought is listed at 1.34 in (34.0): room for either; the screws take up the play
nipple_lock = "screws";   // screws | clamp
flush_top  = true;    // screws: a short 45 degree funnel that runs straight into the collar: least plastic, nothing juts out
lock_z     = flush_top ? 83 : 99;   // screws: height of the two screws (the nipple fills 16 mm up from sock_seat)
lock_r     = 24;      // screws: the collar's outside radius, so each screw has 4.5 mm of plastic to grip
lock_pilot = 2.6;     // an M3 screw cuts its own thread in this
sock_seat  = flush_top ? 76 : 90;   // the nipple's end rests on a 45 degree ledge here: 16 mm goes in.
                      // 76 leaves about 10 mm of air between the damper's cone and the funnel wall; lower chokes it
sock_slots = 6;
sock_slot  = 1.6;
sock_slot_len = 13;   // fingers: the hose clamp squeezes these onto the thread
grip_h     = 0.65;    // ridges inside the fingers, a short way into the thread's 1.8 mm groove
clamp_z    = [95, 105];   // recess for the clamp's band (fits bands up to 10 mm wide)
clamp_dp   = 0.5;

/* [Nozzle] */
sleeve_z  = 87.5;   // bottom of the nozzle's sleeve
sleeve_ro = 23.4;
fit_gap   = 0.3;    // separate nozzle: air round the stub
pin_d     = 1.75;   // separate nozzle: the pins are bits of filament...
pin_hole  = 1.9;    // ...in holes this size (snug; teardrop-topped, so they print)
groove_z  = 96;     // centre of the 90 degree V groove round the stub that the pins ride in
groove_dp = 1.2;    // its depth
pin_clear = 0.15;   // air between a pin and the groove's sides, so the nozzle spins freely
pin_r     = stub_od/2 - groove_dp + (pin_d/2 + pin_clear)*sqrt(2);   // pin axis' distance from the funnel's axis
pin_len   = 2*sqrt(sleeve_ro^2 - pin_r^2);             // a pin's length: through the sleeve, flush both ends
seat_pads = 12;     // in-place nozzle: the ring under the lip is cut into this many pads...
seat_pad_w= 3;      // ...this wide, so a twist breaks it free easily
seat_gap  = 0.2;    // the empty layer between the ring and the sleeve's lip: set it to your layer height
seat_land = 1.0;    // width of that lip; outside it the sleeve's underside flares out at 45 degrees

// ---------------------------------------------------------------- derived
A    = ring_h + ring_ro;                    // where the rotor's outer cone surface meets the axis
band = ring_ro + click_h + gap;             // inner face of the click finger
fc_top_r = A + (gap + cone_t)*s2 - hub_h;   // where the fixed cone's top meets the hub top
slot_half = travel/2 + asin((lever_w/2 + 0.8)/(ring_ro + gap));
stub_t   = stub_z + stub_len;
flush = nozzle_mode == "nipple" && nipple_lock == "screws" && flush_top;
wall_w = (stub_od - stub_id)/2;          // funnel wall, measured across
knee_z = np_id/2 + 0.6 + sock_seat - (hub_r - wall_w);   // flush: the wall goes straight up to here, then in at 45 degrees
top_r = flush ? lock_r : stub_od/2;       // where the funnel's outer wall ends
top_z = flush ? knee_z + hub_r - lock_r : stub_z;
rn  = (nozzle_root_d - nozzle_shrink)/2;
rb  = rn - 2.4;
zoc = stub_t + 2;                           // sleeve's outer cone starts
zc  = zoc + (sleeve_ro - rn);               // neck starts
zt  = zc + nozzle_turns*nozzle_pitch + nozzle_lead;

// ---------------------------------------------------------------- 2D sections (x = radius, y = height)
module rotor2d() polygon([
    [ring_ri, 0], [ring_ro, 0], [ring_ro, vr_z], [ring_ro + vr_h, vr_z + vr_h], [ring_ro, vr_z + 2*vr_h],
    [ring_ro, ring_h], [0, A], [0, A - cone_t*s2], [ring_ri, A - cone_t*s2 - ring_ri]]);

module halfplane() translate([0, -50]) square([300, 400]);

module cavity2d() intersection() {     // the rotor plus `gap` all round
    halfplane();
    offset(delta = gap) rotor2d();
}

module fixed_cone2d() {
    R = hub_r - 1;
    polygon([[0, A + gap*s2], [R, A - R + gap*s2], [R, A - R + (gap + cone_t)*s2], [0, A + (gap + cone_t)*s2]]);
}

module stub_plain2d() translate([stub_id/2, stub_z - eps]) square([(stub_od - stub_id)/2, stub_len + eps]);
module stub_snap2d() {
    stub_plain2d();
    polygon([[stub_od/2 - 0.1, barb_z], [stub_od/2 + barb_h, barb_z + barb_h], [stub_od/2 + barb_h, barb_z + barb_h + barb_flat], [stub_od/2 - 0.1, stub_z + stub_len]]);
}
module snap_slots() for (i = [0 : snap_n - 1]) rotate(i*360/snap_n + 180/snap_n) {
    translate([stub_id/2 - 1, -snap_slot/2, stub_z + stub_len - snap_len]) cube([(stub_od - stub_id)/2 + barb_h + 2, snap_slot, snap_len + 1]);
    translate([stub_id/2 - 1, 0, stub_z + stub_len - snap_len]) rotate([0, 90, 0]) cylinder(d = snap_slot, h = (stub_od - stub_id)/2 + barb_h + 2, $fn = 16);
}
// the nozzle's internal groove the barbs sit in; its lower edge is the lip they snap over
module snap_groove2d() translate([stub_od/2, barb_z - 0.3]) square([barb_h + groove_clr, stub_z + stub_len + fit_gap - barb_z + 0.3]);

module socket2d() {
    translate([sock_id/2, stub_z - eps]) difference() {
        square([(sock_od - sock_id)/2, stub_len + eps]);
        if (nipple_lock == "clamp") translate([(sock_od - sock_id)/2 - clamp_dp, clamp_z[0] - stub_z]) square([clamp_dp + 1, clamp_z[1] - clamp_z[0]]);
    }
    // screws: a collar for them to grip, 45 degrees underneath so it prints
    if (nipple_lock == "screws") let(h = lock_r - sock_od/2 + 0.1)
        polygon([[sock_od/2 - 0.1, lock_z - 4 - h], [lock_r, lock_z - 4], [lock_r, lock_z + 4], [sock_od/2 - 0.1, lock_z + 4]]);
    // the ledge the nipple's end sits on; 45 degrees underneath, so it prints
    polygon([[np_id/2 + 0.6, sock_seat], [sock_id/2 + 0.1, sock_seat], [sock_id/2 + 0.1, sock_seat - (sock_id/2 + 0.1 - np_id/2 - 0.6)]]);
}
// funnel wall, collar and socket in one outline: straight up to knee_z, then a 45 degree wall of even
// thickness whose inside runs right up to the ledge; above the screws the collar slopes back at 45 degrees
module flush_top2d() let(rl = np_id/2 + 0.6, t = sock_seat + 16, cz = lock_z + 3.5, ro = sock_od/2)
    polygon([[hub_r - wall_w, hub_h - eps], [hub_r, hub_h - eps], [hub_r, knee_z], [lock_r, top_z], [lock_r, cz],
             [ro, cz + lock_r - ro], [ro, t], [sock_id/2, t], [sock_id/2, sock_seat], [rl, sock_seat], [hub_r - wall_w, knee_z]]);
module socket_slots() for (i = [0 : sock_slots - 1]) rotate(i*360/sock_slots + 180/sock_slots) {
    translate([sock_id/2 - 1, -sock_slot/2, stub_z + stub_len - sock_slot_len]) cube([(sock_od - sock_id)/2 + 2, sock_slot, sock_slot_len + 1]);
    translate([sock_id/2 - 1, 0, stub_z + stub_len - sock_slot_len]) rotate([0, 90, 0]) cylinder(d = sock_slot, h = (sock_od - sock_id)/2 + 2, $fn = 16);
}
// a right-hand helical ridge inside the fingers, on the nipple's 11.5 per inch pitch
module socket_grip() {
    z0 = stub_z + stub_len - sock_slot_len + 0.5;
    L  = stub_z + stub_len - 0.5 - z0;
    // At each height the section is a ring whose inner edge comes in by the ridge's depth over half a
    // turn: twisting it one turn per pitch sweeps a ridge with a 1.1 mm wide base along the helix.
    w = np_pitch/2;
    function d(t) = let(f = (t/360)*np_pitch, a = abs(f > np_pitch/2 ? f - np_pitch : f)) a < w/2 ? grip_h*(1 - a/(w/2)) : 0;
    translate([0, 0, z0]) linear_extrude(L, twist = -360*L/np_pitch, slices = ceil(48*L/np_pitch), convexity = 4)
        polygon(concat([for (t = [0 : 3 : 357]) let(r = sock_id/2 - d(t)) [r*cos(t), r*sin(t)]],
                       [for (t = [357 : -3 : 0]) let(r = sock_id/2 + 0.2) [r*cos(t), r*sin(t)]]));
}
module lock_holes() for (a = [90 - 60, 90 + 60]) rotate(a) translate([sock_id/2 - 1, 0, lock_z]) rotate([0, 90, 0])
    linear_extrude(lock_r - sock_id/2 + 2) rotate(180) hull() {          // teardrop, point up, so it prints
        circle(d = lock_pilot, $fn = 20);
        translate([lock_pilot/2*sqrt(2), 0]) square(0.01, center = true);
    }
module nipple_mock() translate([0, 0, sock_seat]) difference() { cylinder(r = np_root_r, h = np_len); translate([0, 0, -1]) cylinder(d = np_id, h = np_len + 2); }

module stub2d() {
    translate([stub_id/2, stub_z - eps]) square([(stub_od - stub_id)/2, stub_len + eps]);
    polygon([[stub_od/2 - 0.1, sr_z - 0.1], [stub_od/2 + sr_h, sr_z + sr_h], [stub_od/2 - 0.1, sr_z + 2*sr_h + 0.1]]);   // 45 degree flanks
}

// ---------------------------------------------------------------- helpers
module rsq(w, r) offset(r) square(w - 2*r, center = true);

module sector2d(r_in, r_out, a0, a1) {
    n = max(2, ceil((a1 - a0)/2));
    polygon(concat(
        [for (i = [0:n])    let(a = a0 + (a1 - a0)*i/n) [r_out*cos(a), r_out*sin(a)]],
        [for (i = [n:-1:0]) let(a = a0 + (a1 - a0)*i/n) [r_in*cos(a),  r_in*sin(a)]]));
}

module win2d(a0, a1) offset(win_corner) offset(delta = -win_corner) sector2d(win_r_in, win_r_out, a0, a1);

// Windows are cut square to the cones (between two 45 degree cones that cross them at r = win_r_in and
// win_r_out), not straight down: the cone above a window then grows out over it at 45 degrees like the
// rest of the cone, instead of starting as a thin strip printed in mid-air across the window.
module window_band() rotate_extrude() polygon([[0, A - 2*win_r_out], [100, 100 + A - 2*win_r_out], [100, 100 + A - 2*win_r_in], [0, A - 2*win_r_in]]);
module wedge(a0, a1) translate([0, 0, -50]) linear_extrude(250) sector2d(1, 100, a0, a1);

// rotor windows: one wide opening each. Fixed windows: same span (optionally split by ribs).
module rotor_windows(z0, z1) intersection() {
    window_band();
    for (i = [0 : win_n - 1]) let(c = (i + 0.5)*360/win_n + travel/2) wedge(c - win_angle/2, c + win_angle/2);
}

module fixed_windows(z0, z1) intersection() {
    window_band();
    for (i = [0 : win_n - 1], k = [0 : fslots - 1]) let(c = (i + 0.5)*360/win_n,
            w = (win_angle - (fslots - 1)*frib)/fslots, a0 = c - win_angle/2 + k*(w + frib))
        wedge(a0, a0 + w);
}

// ---------------------------------------------------------------- rotor (drawn at angle 0 = lever on +X; placed at `th`)
module rotor() {
    difference() {
        rotate_extrude() rotor2d();
        rotor_windows(ring_h, A + 1);
    }
    // lever, out through the tunnel under the flange
    translate([ring_ro - 1, -lever_w/2, 0]) cube([lever_len - ring_ro + 1, lever_w, lever_t]);
    translate([lever_len - 10, -8, 0]) cube([10, 16, 12]);
    // click ridges: in valleys when th is a whole number of clicks from wide open
    for (a = [finger_a - travel/2 - 5 : click_step : finger_a + travel/2 + 5])
        rotate(a + click_step/2) translate([0, 0, click_z[0]]) linear_extrude(click_z[1] - click_z[0])
            polygon([[ring_ro - 0.1, -0.8], [ring_ro - 0.1, 0.8], [ring_ro + click_h, 0]]);
}

// ---------------------------------------------------------------- everything that does not move
module plate2d() if (!slim_flange) rsq(flange_w, flange_r);
    else offset(r = -4) offset(r = 4) union() {      // filleted where the ears meet the round flange
        circle(r = hub_r);
        for (x = [-1, 1], y = [-1, 1]) hull() {
            translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2]) circle(d = 13);
            translate([x, y]*(hub_r - 10)/s2) circle(d = 13);
        }
    }

module fixed_body() {
    difference() {
        union() {
            difference() {
                linear_extrude(plate_thk) plate2d();
                translate([0, 0, -1]) cylinder(r = ring_ri, h = plate_thk + 2);
            }
            rotate_extrude() polygon([[ring_ri, 0], [hub_r, 0], [hub_r, hub_h], [ring_ri, hub_h]]);
            difference() {
                rotate_extrude() fixed_cone2d();
                fixed_windows(hub_h - 20, A + 10);
            }
            // funnel wall: the stub's 2.2 mm (measured across) all the way down to the hub
            if (flush) rotate_extrude() flush_top2d();
            else rotate_extrude() polygon([[hub_r - (stub_od - stub_id)/2, hub_h - eps], [hub_r, hub_h - eps], [stub_od/2, stub_z], [stub_id/2, stub_z]]);
            rotate_extrude() if (nozzle_mode == "separate") stub_plain2d(); else if (nozzle_mode == "snap") stub_snap2d();
                             else if (nozzle_mode == "nipple") { if (!flush) socket2d(); } else stub2d();
            if (nozzle_mode == "nipple" && nipple_lock == "clamp") socket_grip();
        }
        rotate_extrude() cavity2d();
        // room for the click ridges to pass, only where they travel
        rotate([0, 0, finger_a - travel - 10]) rotate_extrude(angle = 2*travel + 20)
            translate([ring_ri, -1]) square([band - ring_ri, click_z[1] + gap + 1]);
        // the lever's tunnel
        translate([0, 0, -1]) linear_extrude(slot_h + 1) sector2d(ring_ro, 120, -slot_half, slot_half);
        // pocket round the click finger
        rotate(finger_a) translate([band - 1, -finger_w/2 - 0.8, 1]) cube([3.2, finger_w + 1.6, click_z[1] + 0.5 - 1]);
        damper_scale();
        if (nozzle_mode == "snap") snap_slots();
        if (nozzle_mode == "nipple" && nipple_lock == "clamp") socket_slots();
        if (nozzle_mode == "nipple" && nipple_lock == "screws") lock_holes();
        if (nozzle_mode == "separate") rotate_extrude()     // the pins' groove
            polygon([[stub_od/2 + 0.1, groove_z - groove_dp - 0.1], [stub_od/2 - groove_dp, groove_z], [stub_od/2 + 0.1, groove_z + groove_dp + 0.1]]);
        // bolt holes
        for (x = [-1, 1], y = [-1, 1]) translate([x*fan_hole_pitch/2, y*fan_hole_pitch/2, -1]) cylinder(d = bolt_d, h = plate_thk + 2, $fn = 32);
    }
    // the finger, rooted on the pocket floor, with its pip sitting in a valley between two ridges
    rotate(finger_a) {
        translate([band, -finger_w/2, 1 - eps]) cube([finger_t, finger_w, click_z[1] - 1 + eps]);
        translate([0, 0, click_z[0] + 1]) linear_extrude(click_z[1] - click_z[0] - 1)
            polygon([[band + eps, -1.3], [ring_ro + pip_gap, -0.37], [ring_ro + pip_gap, 0.37], [band + eps, 1.3]]);
    }
}

// ---------------------------------------------------------------- nozzle (spins on the stub)
module nozzle() {
    sep = nozzle_mode != "in_place";
    g = sep ? fit_gap : gap;
    difference() {
        rotate_extrude() difference() {
            polygon(concat(sep
                ? [[stub_od/2 + g + 1, sleeve_z], [sleeve_ro - 0.6, sleeve_z], [sleeve_ro, sleeve_z + 0.6]]   // flat on the bed, lead-in chamfer inside
                : [[stub_od/2 + g, sleeve_z], [stub_od/2 + g + seat_land, sleeve_z], [sleeve_ro, sleeve_z + sleeve_ro - stub_od/2 - g - seat_land]],
                [[sleeve_ro, zoc], [rn, zc], [rn, zt - 0.8],
                 [rn - 0.8, zt], [rb, zt], [rb, stub_t + g + (stub_od/2 + g - rb)], [stub_od/2 + g, stub_t + g]],
                sep ? [[stub_od/2 + g, sleeve_z + 1]] : []));
            offset(delta = g) if (sep) stub_plain2d(); else stub2d();
            if (nozzle_mode == "snap") snap_groove2d();
        }
        if (nozzle_mode == "separate") for (s = [-1, 1]) translate([s*pin_r, 0, groove_z]) rotate([90, 0, 0])
            linear_extrude(2*sleeve_ro + 2, center = true) hull() {      // pin hole, pointed on top
                circle(d = pin_hole, $fn = 24);
                translate([0, pin_hole/2*sqrt(2)]) square(0.01, center = true);
            }
        // grip flutes
        for (i = [0 : 11]) rotate(i*30) translate([sleeve_ro, 0, sleeve_z + 3]) rotate(45) cube([1.6, 1.6, zoc - sleeve_z - 4], center = false);
    }
    d = (nozzle_thread_d - nozzle_root_d)/2;
    difference() {
        translate([0, 0, zc - d - 0.7]) nozzle_ridge(nozzle_turns*nozzle_pitch + d + 0.7, nozzle_pitch);
        translate([0, 0, zc - d - 1]) cylinder(r = rb, h = 50);                       // keep the bore open
        translate([0, 0, zt - 0.8]) cylinder(r = 30, h = 50);
    }
}

// The nozzle as a turned stainless steel part, for a machining quote: the thread is drawn as a plain
// cylinder at its outside diameter, as machinists expect; the drawing calls it out as 1-3/8"-8 UN-2A.
// No grip flutes (a knurl is optional).
module nozzle_metal() {
    ri = stub_od/2 + fit_gap;
    rmaj = nozzle_thread_d/2;
    rbm = metal_bore/2;
    rotate_extrude() difference() {
        polygon([[ri + 0.8, sleeve_z], [sleeve_ro - 0.6, sleeve_z], [sleeve_ro, sleeve_z + 0.6], [sleeve_ro, zoc],
                 [rmaj, zoc + sleeve_ro - rmaj], [rmaj, zt - 1], [rmaj - 1, zt], [rbm, zt],
                 [rbm, stub_t + fit_gap + (ri - rbm)], [ri, stub_t + fit_gap], [ri, sleeve_z + 0.8]]);
        snap_groove2d();
    }
}

module pins() for (s = [-1, 1]) translate([s*pin_r, 0, groove_z]) rotate([90, 0, 0]) cylinder(d = pin_d, h = pin_len, center = true, $fn = 24);

// solid ring the sleeve prints on, one layer below it, rising out of the funnel's shoulder
module seat() intersection() {
    for (i = [0 : seat_pads - 1]) rotate(i*360/seat_pads) translate([0, -seat_pad_w/2, 0]) cube([sleeve_ro + 5, seat_pad_w, 200]);
    seat_ring();
}
module seat_ring() rotate_extrude()
    let(shell_z = function(r) hub_h + (hub_r - r)*(stub_z - hub_h)/(hub_r - stub_od/2))   // the funnel's outer surface
    let(l = stub_od/2 + gap + seat_land, ro = sleeve_ro + 1, z45 = function(r) sleeve_z + (r - l) - gap*s2)
    polygon([[stub_od/2 - 0.1, shell_z(stub_od/2) - 1], [ro, shell_z(ro) - 1], [ro, z45(ro)],
             [l + gap*s2 - seat_gap, sleeve_z - seat_gap], [stub_od/2 - 0.1, sleeve_z - seat_gap]]);

// ---------------------------------------------------------------- looks
/* [Flames on the cone] */
flame_n    = 7;      // spread round the cone, leaving the lever and its scale clear
flame_w    = 21;
flame_h    = [30, 46];   // shortest, tallest
flame_lean = 11;
flame_t    = 1.2;        // how far they stand off the cone

// raised flames licking up the cone from the flange. Separate body: print in the funnel's colour or a second one.
module funnel_flames() {
    k = flush ? 1 : (hub_r - top_r)/(top_z - hub_h);          // the cone's outer surface loses k of radius per mm up
    sl = flame_t*sqrt(1 + k*k);
    h = rands(flame_h[0], flame_h[1], flame_n, 3);
    intersection() {
        for (i = [0 : flame_n - 1]) rotate(60 + i*240/(flame_n - 1)) rotate([90, 0, 90]) linear_extrude(hub_r + 5)
            translate([0, hub_h - 0.01]) { tongue(flame_w, h[i], flame_lean); translate([-flame_w/2, -sl - 1]) square([flame_w, sl + 1.02]); }
        // the cone's surface, thickened by flame_t, with a 45 degree skirt down the hub so the flames' feet don't overhang
        rotate_extrude() polygon([[hub_r - 0.3, hub_h - sl - 0.3], [hub_r, hub_h - sl], [hub_r + sl, hub_h], if (flush) [hub_r + sl, knee_z], [top_r + sl, top_z], [top_r - 0.3, top_z], if (flush) [hub_r - 0.3, knee_z]]);
    }
}

// a click-by-click scale on the flange's hub beside the lever, cut 0.6 mm in: long ticks at the
// ends and the middle, OPEN at the wide-open end, SHUT at the other.
module damper_scale() {
    n = round(travel/click_step);
    for (k = [0 : n]) let(a = -travel/2 + k*click_step, major = k == 0 || k == n || 2*k == n)
        rotate(a) translate([hub_r - 0.6, -0.4, major ? 7.5 : 10]) cube([2, 0.8, major ? 6 : 3.5]);
    for (e = [[-1, "OPEN"], [1, "SHUT"]]) rotate(e[0]*(travel/2 + 9)) translate([hub_r - 0.6, 0, 9.5])
        rotate([90, 0, 90]) linear_extrude(2) text(e[1], size = 3.2, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
}

module in_place_nozzle() if (nozzle_mode == "in_place") { nozzle(); seat(); }

module one_piece() {
    fixed_body();
    funnel_flames();
    rotate(th) rotor();
    in_place_nozzle();
}

if (part == "one_piece") one_piece();
else if (part == "rotor") rotate(th) rotor();
else if (part == "fixed") fixed_body();
else if (part == "nozzle") nozzle();
else if (part == "nozzle_metal") translate([0, 0, -sleeve_z]) nozzle_metal();   // for the machining quote, bottom at z = 0
else if (part == "nozzle_print") translate([0, 0, -sleeve_z]) nozzle();   // separate nozzle, standing on its sleeve
else if (part == "looks") { color("#2b2b2b") { fixed_body(); rotate(th) rotor(); nozzle(); if (nozzle_mode == "in_place") seat(); } color("orangered") funnel_flames(); }   // picture: two colours
else if (part == "flames") funnel_flames();          // second colour: load with one_piece_funnel.stl as one object
else if (part == "one_piece_plain") { fixed_body(); rotate(th) rotor(); in_place_nozzle(); }   // without the flames
else if (part == "clash") {   // anything here means two parts that should move freely overlap
    intersection() { fixed_body(); rotate(th) rotor(); }
    if (nozzle_mode == "nipple") intersection() { fixed_body(); nipple_mock(); }
    else intersection() { fixed_body(); nozzle(); }
    if (nozzle_mode == "snap") intersection() { fixed_body(); nozzle_metal(); }
    if (nozzle_mode == "separate") { intersection() { fixed_body(); pins(); } intersection() { nozzle(); pins(); } }
}
else if (part == "section") difference() {
    union() {
        color("silver") fixed_body();
        color("orange") rotate(th) rotor();
        if (nozzle_mode == "nipple") color("lightsteelblue") nipple_mock(); else color("teal") nozzle();
        if (nozzle_mode == "separate") color("gold") pins();
        if (nozzle_mode == "in_place") color("red") seat();
    }
    translate([-200, -400, -10]) cube([400, 400, 300]);
}
