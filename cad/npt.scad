// 1" NPT thread (11.5 per inch, 1:16 taper on diameter), for the socket the stainless nipple screws into.
//   part = rings   three short test sockets, clearance 0.1 / 0.3 / 0.5 mm, marked with 1 / 2 / 3 dots
//        | sleeve  split sleeves (thin and thick) that take up the play in a funnel already printed
//                  with the old smooth 34.8 mm socket
part = "rings";
$fn = 96;

function npt_p()  = 25.4/11.5;
function npt_e0() = 30.826;      // pitch diameter at the pipe's end
function npt_h()  = 1.767;       // thread depth
// radius of the thread at angle a, s mm in from the pipe's end; clr is added to the diameter
function npt_r(a, s, clr) = let(p = npt_p(), H = 0.866*p, u = s/p - a/360, f = u - floor(u))
    (npt_e0() + s/16 + clr)/2 + max(-npt_h()/2, min(npt_h()/2, H*(0.5 - 2*abs(f - 0.5))));

// solid shaped like the nipple's end (right-hand thread), pipe end at z = 0, from z = s0 to s1
module npt_solid(s0, s1, clr = 0, na = 96, dz = 0.13) {
    nz = ceil((s1 - s0)/dz);
    pts = [for (j = [0 : nz], i = [0 : na - 1]) let(a = i*360/na, s = s0 + (s1 - s0)*j/nz, r = npt_r(a, s, clr)) [r*cos(a), r*sin(a), s]];
    polyhedron(concat(pts, [[0, 0, s0], [0, 0, s1]]), concat(
        [for (j = [0 : nz - 1], i = [0 : na - 1]) let(k = (i + 1) % na) each [[j*na + i, (j + 1)*na + i, (j + 1)*na + k], [j*na + i, (j + 1)*na + k, j*na + k]]],
        [for (i = [0 : na - 1]) let(k = (i + 1) % na) [(nz + 1)*na, i, k]],
        [for (i = [0 : na - 1]) let(k = (i + 1) % na) [(nz + 1)*na + 1, nz*na + k, nz*na + i]]), convexity = 10);
}
// what to cut out of a socket: the thread, and a 45 degree lead-in at the mouth, L from the pipe's end
module npt_cut(L, clr) {
    npt_solid(-0.01, L + 0.5, clr);
    translate([0, 0, L - 1.6]) cylinder(r1 = 15.4, r2 = 17.1, h = 1.7);
}

// test ring: a socket as deep as the funnel's, open at both ends, mouth up
module ring(clr, dots) difference() {
    cylinder(d = 39.6, h = 16);
    npt_cut(16, clr);
    for (i = [0 : dots - 1]) rotate(i*14) translate([39.6/2, 0, 8]) sphere(d = 2.4, $fn = 24);
}
// split sleeve: inside follows the nipple's taper, outside fills the 34.8 mm socket. Thick end = the nipple's end.
module sleeve(od) difference() {
    cylinder(d = od, h = 15);
    translate([0, 0, -0.01]) cylinder(d1 = npt_e0() + npt_h(), d2 = 33.4, h = 13.01);
    cylinder(d = 33.4, h = 20);
    translate([0, -1.5, -1]) cube([30, 3, 20]);              // the split
    for (a = [120, 240]) rotate(a) hull() for (z = [9, 20]) translate([10, 0, z]) rotate([0, 90, 0]) cylinder(d = 5, h = 10, $fn = 24);   // lock screws pass here
}

if (part == "rings") for (i = [0 : 2]) translate([i*45, 0, 0]) ring(0.1 + 0.2*i, i + 1);
else if (part == "sleeve") { sleeve(34.5); translate([42, 0, 0]) sleeve(34.8); }
else if (part == "check") intersection() { ring(0.1, 0); npt_solid(0, 16, 0); }   // must be empty
