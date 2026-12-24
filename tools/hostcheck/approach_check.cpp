// Replays the 23 Dec 2026 test cook against control.h alone (no sketch, no Arduino stubs):
// a slow warm-up from cold at full fan (about 2 degF a minute), the target lowered from 300 to
// 265 on the way up and to 260 near the end, and a damper open far enough that natural draft
// alone would carry the egg to about 295 degF. On that cook the fan was still at 65 % when the
// pit reached the target and took 15 more minutes to stop.
//
// Build: g++ -O2 -std=c++17 -I ../../firmware/egg_controller approach_check.cpp -o approach_check
// Env: EGG_PLANT_SLOW, EGG_DAMPER, EGG_CSV=path.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include "control.h"

static int failures = 0;
static void check(bool ok, const char *what) { printf("  [%s] %s\n", ok ? "PASS" : "FAIL", what); if (!ok) failures++; }

struct Egg {
  double tAmb = 50, fire = 0.03, pit = 60, sensed = 60, damper = 0.36, slow = 2.5, fanGain = 0.3;
  void step(double fan, double dt) {
    double draft = std::sqrt(std::max(pit - tAmb, 10.0) / 155.0);
    double air = 0.03 + damper * 0.8 * draft + fan * std::sqrt(damper) * 1.2 * fanGain;
    double tauFire = (air > fire ? 300 : 600) * slow;
    fire += (air - fire) / tauFire * dt;
    pit += (tAmb + 600 * fire - pit) / (420 * slow) * dt;
    sensed += (pit - sensed) / 15 * dt;
  }
};

struct Result { double fanAt10 = -1, fanAtSp = -1, spAtT = -1, zeroT = -1, peak = 0, endPit = 0; double t = 0; };

static Result runCook(double damper, double slow, double sp0, double cut1At, double sp1, double sp2, FILE *csv) {
  EggControl c; c.mode = MODE_AUTO; c.cfg.setpointF = sp0; c.reset();
  Egg e; e.damper = damper; e.slow = slow; if (getenv("EGG_FAN_GAIN")) e.fanGain = atof(getenv("EGG_FAN_GAIN"));
  Result r; bool cut1 = false, cut2 = false;
  for (double t = 0; t < 4 * 3600; t += 1) {
    float temp = (float)e.sensed;
    if (!cut1 && temp >= cut1At) { c.setSetpoint((float)sp1); cut1 = true; }
    if (cut1 && !cut2 && temp >= sp1 - 3) { c.setSetpoint((float)sp2); cut2 = true; }
    EggOutputs o = c.update(temp, 1.0f);
    e.step(o.fanPct / 100.0, 1.0);
    const float sp = c.cfg.setpointF;
    if (cut1 && r.fanAt10 < 0 && temp >= sp - 10) r.fanAt10 = o.fanPct;
    if (cut1 && r.fanAtSp < 0 && temp >= sp) { r.fanAtSp = o.fanPct; r.spAtT = t; }
    if (r.spAtT >= 0 && r.zeroT < 0 && o.fanPct < 0.5f) r.zeroT = t - r.spAtT;
    if (cut1 && r.fanAtSp < 0 && o.fanPct < 0.5f && r.zeroT < 0) r.zeroT = 0;   // already off before the target
    r.peak = std::max(r.peak, e.pit);
    if (csv && (long)t % 10 == 0) fprintf(csv, "%.0f,%.1f,%.0f,%.1f,%.2f\n", t, e.sensed, sp, o.fanPct, c.integral());
    r.t = t;
  }
  r.endPit = e.pit;
  return r;
}

int main() {
  double damper = getenv("EGG_DAMPER") ? atof(getenv("EGG_DAMPER")) : 0.33;
  double slow = getenv("EGG_PLANT_SLOW") ? atof(getenv("EGG_PLANT_SLOW")) : 2.5;
  FILE *csv = getenv("EGG_CSV") ? fopen(getenv("EGG_CSV"), "w") : nullptr;
  if (csv) fprintf(csv, "t,pit,sp,fan,integ\n");

  printf("Test cook replay: 300 F target cut to 265 at 190 F, then 260; damper %.2f, plant slow %.1f\n", damper, slow);
  Result r = runCook(damper, slow, 300, 190, 265, 260, csv);
  printf("    fan %.0f %% at 10 F short, %.0f %% at the target; off %.0f s after reaching it; peak %.1f F, after 4 h %.1f F\n",
         r.fanAt10, r.fanAtSp, r.zeroT, r.peak, r.endPit);
  // The firmware this replaces: fan 30 % at the target, off 9 minutes later, peak 280 F.
  check(r.fanAt10 >= 0 && r.fanAt10 < 25, "fan well down (under 25 %) by 10 F short of the target");
  check(r.fanAtSp >= 0 && r.fanAtSp < 5, "fan essentially off by the time the pit reaches the target");
  check(r.peak < 260 + 10, "natural draft carries it no more than 10 F past the target");

  printf("Same cook, damper set right (natural draft falls short of the target)\n");
  Result g = runCook(0.25, slow, 300, 190, 265, 260, nullptr);
  printf("    fan %.0f %% at 10 F short, %.0f %% at the target after %.0f min; peak %.1f F, after 4 h %.1f F\n",
         g.fanAt10, g.fanAtSp, g.spAtT / 60, g.peak, g.endPit);
  check(g.peak < 260 + 10, "lands within 10 F of the target");
  check(g.spAtT > 0 && g.spAtT < 2 * 3600, "reaches the target within 2 hours of lighting");
  check(fabs(g.endPit - 260) < 4, "holds the target");
  if (csv) fclose(csv);
  printf(failures ? "%d FAILED\n" : "ALL PASSED\n", failures);
  return failures ? 1 : 0;
}
