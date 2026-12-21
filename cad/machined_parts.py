"""STEP files for the sheet-metal shop: the thin face plate (and the old machined nozzle, superseded
by a shop-bought 1" NPT stainless close nipple; the funnel's default nozzle_mode is "nipple").

Numbers mirror one_piece_funnel.scad (nozzle_metal, snap groove) and face_plate.scad: keep them in step.
    pip install cadquery
    python machined_parts.py      -> ../stl/nozzle_metal.step, ../stl/face_plate.step
"""
import math
import os
import cadquery as cq

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "stl")

# ---- nozzle (z = 0 at the bottom of the sleeve)
stub_od, fit_gap = 38.0, 0.3
sleeve_z, sleeve_ro = 87.5, 23.4
stub_t = 86 + 20
zoc = stub_t + 2
rn = (31.75 - 0.3) / 2
zc = zoc + (sleeve_ro - rn)
zt = zc + 3.5 * 3.175 + 3
rmaj = 34.925 / 2          # 1-3/8"-8 UN-2A, drawn at its outside diameter
rbm = 28 / 2
barb_h, barb_z, groove_clr = 1.1, 101, 0.25
ri = stub_od / 2 + fit_gap

def z(v):
    return v - sleeve_z

profile = [
    (ri + 0.8, z(sleeve_z)), (sleeve_ro - 0.6, z(sleeve_z)), (sleeve_ro, z(sleeve_z + 0.6)), (sleeve_ro, z(zoc)),
    (rmaj, z(zoc + sleeve_ro - rmaj)), (rmaj, z(zt - 1)), (rmaj - 1, z(zt)), (rbm, z(zt)),
    (rbm, z(stub_t + fit_gap + (ri - rbm))),
    (ri, z(stub_t + fit_gap)),
    # internal groove for the funnel's snap fingers
    (stub_od / 2 + barb_h + groove_clr, z(stub_t + fit_gap)),
    (stub_od / 2 + barb_h + groove_clr, z(barb_z - 0.3)),
    (ri, z(barb_z - 0.3)),
    (ri, z(sleeve_z + 0.8)),
]
nozzle = cq.Workplane("XZ").polyline(profile).close().revolve(360, (0, 0, 0), (0, 1, 0))
cq.exporters.export(nozzle, os.path.join(OUT, "nozzle_metal.step"))
print(f"nozzle: length {z(zt):.2f} mm, OD {2*sleeve_ro} mm, thread OD {2*rmaj:.3f} mm from "
      f"{z(zoc + sleeve_ro - rmaj):.2f} to {z(zt):.2f}, bore {2*ri:.1f} / groove {2*(stub_od/2+barb_h+groove_clr):.1f} "
      f"from {z(barb_z-0.3):.2f} to {z(stub_t+fit_gap):.2f}, tip bore {2*rbm} mm")

# ---- face plate
w, h, corner_r, t = 3.5 * 25.4, 2.5 * 25.4, 6, 1.0   # 6061 (or 5052) aluminium
hole_d, slit_w, slit_len = 31.2, 0.5, 4
plate = (cq.Workplane("XY").rect(w, h).extrude(t).edges("|Z").fillet(corner_r)
         .faces(">Z").workplane().hole(hole_d)
         .faces(">Z").workplane().center(0, hole_d / 2 + slit_len / 2 - 0.5).rect(slit_w, slit_len + 1).cutThruAll()
         .faces(">Z").workplane().center(0, hole_d / 2 + slit_len).hole(1.5))   # round end to the slit
cq.exporters.export(plate, os.path.join(OUT, "face_plate.step"))
print("plate done")
