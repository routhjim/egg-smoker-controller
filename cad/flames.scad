// Flames and the J1mTronic badge, shared by one_piece_funnel.scad and rear_box.scad.
// All 2D, base of the flames on y = 0, growing up +y.

badge_font = "Liberation Sans:style=Bold Italic";

// One flame tongue: two edges that meet at a leaning tip, with a wiggle along the way.
function tongue_pts(w, h, lean, wave, n = 30) =
    let(cx = function(t) lean*t*t + wave*w*sin(400*t)*sqrt(1 - t))
    concat([for (i = [0 : n]) let(t = i/n) [cx(t) - w/2*pow(1 - t, 0.75), h*t]],
           [for (i = [n - 1 : -1 : 0]) let(t = i/n) [cx(t) + w/2*pow(1 - t, 1.35), h*t]]);

module tongue(w, h, lean = 4, wave = 0.12) polygon(tongue_pts(w, h, lean, wave));

// A row of tongues `len` long, tallest in the middle, on a thin base strip.
module flame_row(len, h, n = 9, lean = 5, seed = 7) {
    r = rands(0.75, 1.0, n, seed);
    s = len/(n - 0.3);
    translate([-len/2, 0]) {
        for (i = [0 : n - 1]) let(x = s*(i + 0.35), mid = 1 - 0.45*pow(abs(2*i/(n - 1) - 1), 2))
            translate([x, 0]) tongue(s*1.6, h*mid*r[i], lean*r[i]);
        translate([0, -0.01]) square([len, 0.12*h]);
    }
}

// Cover art: flames along the bottom, the name across the middle. Centred on (0, 0), about
// 66 x 62 mm. Drawn as you look at it.
module badge2d() {
    translate([0, -29]) flame_row(58, 30);
    translate([0, 12]) text("J1mTronic", size = 7.6, font = badge_font, halign = "center", valign = "center");
    for (y = [22, 2]) translate([0, y]) square([50, 0.9], center = true);     // pinstripes above and below the name
}
