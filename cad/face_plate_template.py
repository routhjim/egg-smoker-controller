"""Print-at-100% paper template for cutting the face plate by hand.  -> ../docs/face_plate_template.pdf
Numbers mirror face_plate.scad."""
import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Rectangle

W, H, R, HOLE, SLIT_L, RELIEF = 88.9, 63.5, 6, 31.2, 4, 1.5
MM = 1 / 25.4
fig = plt.figure(figsize=(8.5, 11))
ax = fig.add_axes([0, 0, 1, 1]); ax.set_xlim(0, 215.9); ax.set_ylim(0, 279.4); ax.axis("off")
cx, cy = 108, 170
ax.add_patch(FancyBboxPatch((cx - W/2 + R, cy - H/2 + R), W - 2*R, H - 2*R, boxstyle=f"round,pad={R}", fc="none", ec="k", lw=0.8))
ax.add_patch(Circle((cx, cy), HOLE/2, fc="none", ec="k", lw=0.8))
ax.plot([cx, cx], [cy + HOLE/2, cy + HOLE/2 + SLIT_L], "k", lw=0.8)
ax.add_patch(Circle((cx, cy + HOLE/2 + SLIT_L), RELIEF/2, fc="none", ec="k", lw=0.6))
ax.plot([cx - 3, cx + 3], [cy, cy], "k", lw=0.4)            # centre-punch cross
ax.plot([cx, cx], [cy - 3, cy + 3], "k", lw=0.4)
ax.text(cx, cy - H/2 - 8, "FACE PLATE  88.9 x 63.5 mm (3.5 x 2.5 in)  -  hole 31.2 mm, slit 4 mm up from the hole,\n"
        "1.5 mm drill at the slit's end.  Centre-punch the cross, drill the small hole first.", ha="center", va="top", fontsize=8)
# scale check
ax.add_patch(Rectangle((30, 40), 100, 0.01, ec="k", lw=1))
for x in (30, 130): ax.plot([x, x], [37, 43], "k", lw=1)
ax.text(80, 45, "This line must measure exactly 100 mm. Print at 100% / Actual size, not 'Fit to page'.", ha="center", fontsize=8)
for ext in ("pdf", "png"):
    fig.savefig(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", f"face_plate_template.{ext}"), dpi=60)
print("ok")
