"""2D drawing (PDF) of the machined nozzle, to upload with nozzle_metal.step for the thread and tolerances.
    python nozzle_drawing.py   -> ../docs/nozzle_metal_drawing.pdf (and .png)
Numbers mirror machined_parts.py.
"""
import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs")
L, SL_OD, CONE_END, TH_START = 42.29, 46.8, 20.5, 26.44
TH_OD, BORE, GROOVE, G0, G1, SH_END, TIP = 34.925, 38.6, 40.7, 13.20, 18.80, 24.10, 28.0

# half profile (axial x, radius y), matching machined_parts.py
half = [(0, BORE/2 + 0.8), (0, SL_OD/2 - 0.6), (0.6, SL_OD/2), (CONE_END, SL_OD/2), (TH_START, TH_OD/2),
        (L - 1, TH_OD/2), (L, TH_OD/2 - 1), (L, TIP/2), (SH_END, TIP/2), (G1, BORE/2), (G1, GROOVE/2),
        (G0, GROOVE/2), (G0, BORE/2), (0.8, BORE/2)]

fig, ax = plt.subplots(figsize=(11, 8.5))
for s in (1, -1):
    ax.add_patch(Polygon([(x, s*y) for x, y in half], closed=True, fc="#dde3ea", ec="k", lw=1.2, hatch="///"))
ax.plot([-6, L + 6], [0, 0], "k-.", lw=0.6)
# thread zone, shown as thin lines at the minor diameter
for s in (1, -1):
    ax.plot([TH_START + 1.5, L - 1], [s*30.8/2]*2, "k", lw=0.6, ls="--")

def dim_h(x0, x1, y, text):
    ax.annotate("", (x0, y), (x1, y), arrowprops=dict(arrowstyle="<->", lw=0.8))
    ax.text((x0 + x1)/2, y + 0.6, text, ha="center", va="bottom", fontsize=9)
    for x in (x0, x1):
        ax.plot([x, x], [y - 0.8, y + 0.8], "k", lw=0.5)

def dim_v(x, d, text, side=1):
    ax.annotate("", (x, d/2), (x, -d/2), arrowprops=dict(arrowstyle="<->", lw=0.8))
    ax.text(x + side*0.6, 0.8, text, rotation=90, ha="left" if side > 0 else "right", va="bottom", fontsize=9)

dim_h(0, L, 35, f"{L:.2f}")
dim_h(0, CONE_END, 27.5, f"{CONE_END:.1f}")
dim_h(TH_START, L, 27.5, f"THREAD {L - TH_START:.1f}\n(full thread 12 min from tip)")
dim_h(0, G0, -27.5, f"{G0:.2f}")
dim_h(G0, G1, -31, f"GROOVE {G1 - G0:.2f}")
dim_h(0, SH_END, -34.5, f"{SH_END:.1f}")
dim_v(5, SL_OD, f"Ø{SL_OD}", 1)
dim_v(-3, BORE, f"Ø{BORE} +0.10/0", -1)
dim_v(16, GROOVE, f"Ø{GROOVE} +0.20/0", 1)
dim_v(36, TH_OD, "1-3/8\"-8 UN-2A", 1)
dim_v(L + 3, TIP, f"Ø{TIP} THRU", 1)
ax.text(27, -24, "45° internal shoulder", fontsize=8)
ax.text(0.2, 25.2, "0.6×45°", fontsize=8)
ax.text(L - 3.5, 19.2, "1×45°", fontsize=8)

notes = ("NOZZLE  —  turned part, 1 off\n"
         "Material: 6061-T6 aluminium (alt. 303/304 stainless)\n"
         "Units: mm.  General tolerance ISO 2768-m\n"
         "Thread: 1-3/8\"-8 UN-2A external (8 TPI), right hand\n"
         "Bore entry 0.8×45° chamfer.  Break all sharp edges.\n"
         "Finish: as machined, or clear anodize.  No knurl needed.\n"
         "Section view, full revolve about the centre line.")
ax.text(-8, -44, notes, fontsize=9, family="monospace", va="top",
        bbox=dict(boxstyle="square", fc="white", ec="k"))
ax.set_xlim(-12, 60); ax.set_ylim(-62, 40); ax.set_aspect("equal"); ax.axis("off")
ax.set_title("J1mTronic fan nozzle — machined (snaps onto the funnel's spring fingers)", fontsize=11)
for ext in ("pdf", "png"):
    fig.savefig(os.path.join(D, f"nozzle_metal_drawing.{ext}"), dpi=130, bbox_inches="tight")
print("ok")
