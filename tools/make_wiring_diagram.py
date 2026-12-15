#!/usr/bin/env python3
"""Draw docs/hookup.svg: the custom board in its case, lid off, to scale, with everything that
plugs into it. The case outline and openings are read from cad/egg_controller.scad and the
connector positions from pcb/circuit.py, so the picture follows the design."""
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
scad = (root / "cad/egg_controller.scad").read_text()
sys.path.insert(0, str(root / "pcb"))
import circuit  # noqa: E402


def val(name):
    m = re.search(rf"^{name}\s*=\s*(\[.*?\]);", scad, re.M | re.S)
    return eval(m.group(1))


pb, holes, case_in, case_out, lid_screws = val("pb"), val("pb_holes"), val("pb_in"), val("pb_out"), val("pb_lid_screws")


def at(ref):
    """Centre of a part's anchor in case coordinates: mm from the board's bottom-left corner, y up."""
    p = circuit.PARTS[ref]
    return p[5], pb[1] - p[6]


S, X0, X1, Y0, YT = 9.0, -52, 160, -40, 80          # px per mm, and the window drawn
W, H = (X1 - X0) * S, (YT - Y0) * S


def P(x, y):
    return (x - X0) * S, (YT - y) * S


def rect(x, y, w, h, fill, stroke="#333", rx=4, extra=""):
    px, py = P(x, y + h)
    return (f'<rect x="{px:.0f}" y="{py:.0f}" width="{w*S:.0f}" height="{h*S:.0f}" rx="{rx}" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="1.5" {extra}/>')


def box(pts, fill, stroke="#5c7080", sw=1.5):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    px, py = P(min(xs), max(ys))
    return (f'<rect x="{px:.0f}" y="{py:.0f}" width="{(max(xs)-min(xs))*S:.0f}" height="{(max(ys)-min(ys))*S:.0f}" '
            f'rx="14" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')


def circle(x, y, r, fill, stroke="#333"):
    px, py = P(x, y)
    return f'<circle cx="{px:.0f}" cy="{py:.0f}" r="{r*S:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>'


def text(x, y, s, cls="sub", anchor="middle"):
    px, py = P(x, y)
    return f'<text x="{px:.0f}" y="{py:.0f}" text-anchor="{anchor}" class="{cls} halo">{s}</text>'


def badge(x, y, n, col):
    px, py = P(x, y)
    return (f'<circle cx="{px:.0f}" cy="{py:.0f}" r="19" fill="{col}" stroke="#fff" stroke-width="3"/>'
            f'<text x="{px:.0f}" y="{py+7:.0f}" text-anchor="middle" class="n">{n}</text>')


def path(pts, col, w=5, dash=""):
    d = "M" + " L".join(f"{P(*p)[0]:.0f} {P(*p)[1]:.0f}" for p in pts)
    da = f' stroke-dasharray="{dash}"' if dash else ""
    return (f'<path d="{d}" fill="none" stroke="#fff" stroke-width="{w+5}" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"{da}/>')


FAN, TCP, TCN, LEAD, PWR, USB, DSP = "#7048e8", "#e0a800", "#d62828", "#8a6d3b", "#c92a2a", "#1c7ed6", "#c2255c"
BG = "#fff"
o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {H:.0f}" width="{W:.0f}" height="{H:.0f}" font-family="Helvetica,Arial,sans-serif">',
     '<style>.part{font-size:25px;font-weight:700;fill:#111}.sub{font-size:20px;fill:#222}.lab{font-size:17px;font-weight:700;fill:#333}'
     '.h{font-size:28px;font-weight:700;fill:#111}.n{font-size:20px;font-weight:700;fill:#fff}'
     '.halo{paint-order:stroke;stroke:#fff;stroke-width:5px;stroke-linejoin:round}</style>',
     f'<rect width="{W:.0f}" height="{H:.0f}" fill="{BG}"/>',
     box(case_out, "#dfe7ee", sw=2), box(case_in, "#f6f8fa")]

# openings in the walls (the same numbers as pcb_box() in the CAD file)
xl, xr, yb = case_out[0][0], case_in[1][0], case_out[0][1]
for x, y, w, h in ((xl - 0.3, 12.25, 3.0, 13.5), (xl - 0.3, 34.5, 3.0, 13),            # 12 V jack, USB-C
                   (33, yb - 0.3, 14, 3.0), (51.5, yb - 0.3, 8, 3.0),                  # fan lead, servo lead
                   (xr - 0.3, 41.2, 3.0, 8), (xr - 0.3, 25.2, 3.0, 8), (xr - 0.3, 8, 3.0, 7)):   # probes, Qwiic
    o.append(rect(x, y, w, h, BG, stroke="none", rx=0))
for x, y in lid_screws:
    o.append(circle(x, y, 3.6, "#dfe7ee", "#5c7080"))
    o.append(circle(x, y, 1.3, "#f6f8fa", "#5c7080"))

# the board and what is on it
o.append(rect(0, 0, pb[0], pb[1], "#cfeedd"))
for x, y in holes:
    o.append(circle(x, y, 2.8, "#c9c9c9"))
    o.append(circle(x, y, 1.0, "#888", "#555"))
jx, jy = at("J1"); ux, uy = at("J2"); fx, fy = at("J3"); sx, sy = at("J4")
px_, py_ = at("J5"); gx, gy = at("J6"); qx, qy = at("J7")
o.append(rect(-0.2, jy - 4.5, 14.2, 9, "#c9c9c9"))                         # 12 V jack
o.append(rect(-0.47, uy - 5.34, 9.5, 10.68, "#c9c9c9"))                    # USB-C
o.append(rect(31, 32.5, 18, 25.5, "#b8c4cc"))                              # radio module
o.append(rect(fx - 1.8, 0.7, 11.2, 7, "#555", rx=2))                       # fan header
o.append(rect(sx - 1.8, 1.7, 8.7, 3.6, "#555", rx=2))                      # servo header
for ty in (py_ - 2.25, gy - 2.25):                                         # screw terminals: pin 1 (-) below, pin 2 (+) above
    o.append(rect(71.4, ty, 8.7, 8.4, "#8fd19e"))
    o.append(circle(75.0, ty + 2.25, 1.2, "#eee")); o.append(circle(75.0, ty + 5.75, 1.2, "#eee"))
o.append(rect(72.6, qy - 3.9, 6, 7.8, "#fffbe6"))                          # Qwiic socket
for ref in ("SW1", "SW2"):
    bx, by = at(ref)
    o.append(rect(bx - 2.5, by - 2.5, 5, 5, "#e9ecef")); o.append(circle(bx, by, 1.4, "#343a40"))
lx, ly = at("LED1")
o.append(circle(lx, ly, 1.1, "#fa5252", "#c92a2a"))

# cables
fpx = fx + 3.8
o.append(path([(fpx, 4.2), (fpx, -38)], FAN, 8))
o.append(path([(80.1, py_ + 3.5), (93, py_ + 3.5), (98, py_ + 1.75)], TCP, 5))
o.append(path([(80.1, py_), (93, py_), (98, py_ + 1.75)], TCN, 5))
o.append(path([(98, py_ + 1.75), (116, py_ + 1.75)], LEAD, 9))
o.append(path([(80.1, gy + 3.5), (93, gy + 3.5), (98, gy + 1.75)], TCP, 5, "10 8"))
o.append(path([(80.1, gy), (93, gy), (98, gy + 1.75)], TCN, 5, "10 8"))
o.append(path([(98, gy + 1.75), (116, gy + 1.75)], LEAD, 9, "14 10"))
o.append(path([(-0.2, jy), (-50, jy)], PWR, 9))
o.append(path([(-0.47, uy), (-50, uy)], USB, 9))

# display inset: not to scale
ix0, ix1, iy0, iy1 = 98, 158, -38, 16
o.append(f'<path d="M{P(78.6, qy)[0]:.0f} {P(78.6, qy)[1]:.0f} L{P(90, qy)[0]:.0f} {P(90, qy)[1]:.0f} L{P(90, -6)[0]:.0f} {P(90, -6)[1]:.0f} '
         f'L{P(101, -6)[0]:.0f} {P(101, -6)[1]:.0f}" fill="none" stroke="{DSP}" stroke-width="4" stroke-dasharray="4 7" stroke-linecap="round"/>')
o.append(rect(ix0, iy0, ix1 - ix0, iy1 - iy0, "#fbfbfd", stroke="#8a94a0", rx=10))
o.append(rect(101, -10, 8, 8, "#fffbe6"))                                  # Qwiic plug
mx = 133
o.append(rect(mx, -19, 22, 26, "#d0e0ff"))                                 # display module, seen from the pin side
pins = [("GND", 2.5, "#222"), ("VCC", -3.5, "#d62828"), ("SCL", -9.5, "#e0a800"), ("SDA", -15.5, "#1c7ed6")]
for (name, pyy, col), sy0 in zip(pins, (-3.0, -5.0, -9.0, -7.0)):          # plug order: black, red, blue, yellow
    o.append(path([(109, sy0), (116, sy0), (124, pyy), (mx, pyy)], col, 4))
    o.append(circle(mx + 1.6, pyy, 1.1, "#ffd43b"))
    o.append(text(mx + 4.2, pyy - 0.9, name, "lab", "start"))

# labels
o += [text(40, 23, "Custom board, EGG r1", "part"), text(40, 18.6, "four M3 × 8 screws"),
      text(40, 46.5, "ESP32-S3", "lab"), text(40, 43.4, "WiFi module", "lab"),
      text(fpx, 10.2, "FAN", "lab"), text(sx + 2.5, 7.0, "SERVO (unused)", "lab"),
      text(15.5, jy - 0.8, "12V", "lab", "start"), text(10.5, uy - 0.8, "USB-C", "lab", "start"),
      text(70, py_ + 1.1, "PIT", "lab", "end"), text(70, gy + 1.1, "FOOD", "lab", "end"), text(71, qy - 0.8, "QWIIC", "lab", "end"),
      text(at("SW1")[0], at("SW1")[1] - 5.6, "RESET", "lab"), text(at("SW2")[0], at("SW2")[1] - 5.6, "BOOT", "lab"),
      text(lx, ly + 2.6, "status light", "lab"),
      badge(fpx, -21, 1, FAN), text(fpx + 5, -20, "Fan plug: keyed, fits one way.", anchor="start"),
      text(fpx + 5, -24.2, "Lead leaves by the notch.", anchor="start"),
      badge(107, py_ + 1.75, 2, LEAD), text(119, py_ + 5.2, "Pit probe: K-type, bare ends.", anchor="start"),
      text(119, py_ + 1.0, "Yellow (+) to the upper screw,", anchor="start"), text(119, py_ - 3.2, "red (−) to the lower one.", anchor="start"),
      text(119, gy + 3.2, "Food probe, optional:", anchor="start"), text(119, gy - 1.0, "same way round.", anchor="start"),
      badge(90, 2, 3, DSP), text(101, 11.5, "Display cable (stays inside the case)", "lab", "start"),
      text(105, -0.2, "plug", "lab"), text(mx + 11, 3.2, "display", "lab", "start"),
      text(101, -24.5, "Match each wire to the label printed on the module:", anchor="start"),
      text(101, -28.7, "black GND, red VCC, yellow SCL, blue SDA.", anchor="start"),
      text(101, -32.9, "Yellow and blue cross over. Not to scale.", anchor="start"),
      badge(-30, jy, 4, PWR), text(-30, jy + 5.2, "12 V adapter"), text(-30, jy - 6.6, "plug in last"),
      badge(-30, uy, "–", USB), text(-30, uy + 5.2, "USB-C"), text(-30, uy - 6.6, "only for loading"), text(-30, uy - 10.6, "the firmware"),
      f'<text x="24" y="42" class="h">Inside the case, lid off, to scale</text>',
      f'<text x="24" y="74" class="sub">The wall at the bottom of the picture is the one nearest the fan.</text>',
      "</svg>"]
(root / "docs/hookup.svg").write_text("\n".join(o), encoding="utf-8")
print("docs/hookup.svg written")
