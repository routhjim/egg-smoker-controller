#!/usr/bin/env python3
"""Draw docs/plug_together_hookup.svg: the two-board (plug-together) case to scale, with the four plugs.
Positions are read from cad/egg_controller.scad, so the picture follows the model."""
import pathlib
import re

root = pathlib.Path(__file__).resolve().parent.parent
scad = (root / "cad/egg_controller.scad").read_text()


def val(name):
    m = re.search(rf"^{name}\s*=\s*(\[.*?\]);", scad, re.M | re.S)
    return eval(m.group(1))


case_in, case_out, tc, fc = val("case_in"), val("case_out"), val("tc_corner"), val("fc_pcb")
S, X0, Y0, YT = 9.0, -50, -24, 100          # px per mm, and the board-coordinate window drawn
W, H = (118 - X0) * S, (YT - Y0) * S


def P(x, y):
    return (x - X0) * S, (YT - y) * S


def poly(pts, **kw):
    a = " ".join(f"{P(*p)[0]:.0f},{P(*p)[1]:.0f}" for p in pts)
    return f'<polygon points="{a}" ' + " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in kw.items()) + "/>"


def rect(x, y, w, h, fill, stroke="#333", rx=4, extra=""):
    px, py = P(x, y + h)
    return f'<rect x="{px:.0f}" y="{py:.0f}" width="{w*S:.0f}" height="{h*S:.0f}" rx="{rx}" fill="{fill}" stroke="{stroke}" stroke-width="1.5" {extra}/>'


def text(x, y, s, cls="sub", anchor="middle"):
    px, py = P(x, y)
    return f'<text x="{px:.0f}" y="{py:.0f}" text-anchor="{anchor}" class="{cls} halo">{s}</text>'


def badge(x, y, n, col):
    px, py = P(x, y)
    return (f'<circle cx="{px:.0f}" cy="{py:.0f}" r="15" fill="{col}" stroke="#fff" stroke-width="2.5"/>'
            f'<text x="{px:.0f}" y="{py+5:.0f}" text-anchor="middle" class="n">{n}</text>')


o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {H:.0f}" width="{W:.0f}" height="{H:.0f}" font-family="Helvetica,Arial,sans-serif">',
     '<style>.part{font-size:17px;font-weight:700;fill:#111}.sub{font-size:13px;fill:#333}.h{font-size:19px;font-weight:700;fill:#111}'
     '.n{font-size:15px;font-weight:700;fill:#fff}.halo{paint-order:stroke;stroke:#fff;stroke-width:4px;stroke-linejoin:round}</style>',
     f'<rect width="{W:.0f}" height="{H:.0f}" fill="#fff"/>',
     poly(case_out, fill="#dfe7ee", stroke="#5c7080", stroke_width=2),
     poly(case_in, fill="#f6f8fa", stroke="#5c7080")]

# fan controller board
o.append(rect(0, 0, fc[0], fc[1], "#d3f1df"))
o.append(rect(-3.05, 11.2, 14.45, 9.3, "#c9c9c9"))                       # 12 V jack
o.append(rect(63, 23.45, 7.9, 9.1, "#c9c9c9"))                           # USB-C
o.append(rect(0.75, 26.5, 4.95, 6, "#fffbe6"))                           # Qwiic
o.append(rect(28, 25.2, 14, 13.6, "#b8c4cc"))                            # radio module
for i, x in enumerate((10.85, 23.55, 36.25, 48.95)):
    o.append(rect(x, 0.91, 10.2, 5.84, "#555", rx=2))
for hx, hy in ((5, 5), (65, 5), (5, 40), (65, 40)):
    px, py = P(hx, hy)
    o.append(f'<circle cx="{px:.0f}" cy="{py:.0f}" r="{1.6*S:.0f}" fill="#fff" stroke="#333"/>')
# thermocouple reader
o.append(rect(tc[0] - 39.37, tc[1], 39.37, 25.4, "#ffd9d9"))
o.append(rect(tc[0] - 42.42, tc[1] + 4.95, 20.83, 15.5, "#f1d16a", extra='stroke-dasharray="5 4"'))   # socket underneath
for y in (tc[1] + 0.4, tc[1] + 20.4):
    o.append(rect(tc[0] - 15.07, y, 6, 4.6, "#fffbe6"))
for hx, hy in ((-19.05, 2.54), (-19.05, 22.86)):
    px, py = P(tc[0] + hx, tc[1] + hy)
    o.append(f'<circle cx="{px:.0f}" cy="{py:.0f}" r="{1.6*S:.0f}" fill="#fff" stroke="#333"/>')

# cables
def path(pts, col, w=5):
    d = "M" + " L".join(f"{P(*p)[0]:.0f} {P(*p)[1]:.0f}" for p in pts)
    return (f'<path d="{d}" fill="none" stroke="#fff" stroke-width="{w+5}" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>')


QW, FAN, TC, PWR, USB = "#c2255c", "#7048e8", "#8d6e00", "#d62828", "#1c7ed6"
o.append(path([(0.75, 29.5), (-6, 29.5), (-6, 49), (tc[0] - 12.07, 49), (tc[0] - 12.07, tc[1] + 0.4)], QW))
o.append(path([(41.3, 6), (41.3, -4), (35, -4), (35, -22)], FAN, 7))
o.append(path([(-14, tc[1] + 12.7), (-48, tc[1] + 12.7)], TC, 9))
o.append(path([(-3, 15.85), (-48, 15.85)], PWR, 9))
o.append(path([(70.9, 28), (100, 28)], USB, 9))

# labels
o += [text(35, 17, "Fan controller board", "part"), text(35, 13.2, "held by four M3 screws"),
      text(tc[0] - 20, tc[1] + 14.5, "Thermocouple reader", "part"), text(tc[0] - 20, tc[1] + 10.7, "two M3 screws; socket underneath"),
      text(35, 9.2, "fan headers: use any one"),
      badge(41.3, -8.5, 1, FAN), text(47, -9.2, "Fan plug: keyed, fits one way. Lead leaves by the notch.", anchor="start"),
      badge(-6, 40, 2, QW), text(34, 53, "Qwiic cable, 100 mm:", anchor="start"), text(34, 49.2, "it clicks into both boards", anchor="start"),
      badge(-32, tc[1] + 12.7, 3, TC), text(-32, tc[1] + 18.5, "Thermocouple plug"), text(-32, tc[1] + 6, "wide pin to the wide slot"),
      badge(-28, 15.85, 4, PWR), text(-28, 21.5, "12 V adapter"), text(-28, 9.5, "plug in last"),
      badge(88, 28, "–", USB), text(88, 33.6, "USB-C"), text(88, 21.8, "only for loading"), text(88, 18, "the firmware"),
      f'<text x="24" y="34" class="h">Inside the case, lid off, to scale</text>',
      f'<text x="24" y="56" class="sub">The wall at the bottom of the picture is the one nearest the fan.</text>',
      "</svg>"]
(root / "docs/plug_together_hookup.svg").write_text("\n".join(o), encoding="utf-8")
print("docs/plug_together_hookup.svg written")
