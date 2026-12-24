// Checks control.h against a real cook: cook_2026-12-24.txt is the board's own log of it, one line
// per 30 s: pit (0.1 degF), target (degF), fan output (%). On that cook the fan came back to 75 %
// just as the pit reached its target, and the pit went on to 297 degF.
//  1. Replay: the recorded temperatures are fed to the controller, to see what it asks for.
//  2. Closed loop: a model of the egg with its parameters fitted to that log (2.4 degF rms),
//     lit and left to warm up to 260 degF at several vent settings.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>
#include "control.h"

static int failures = 0;
static void check(bool ok, const char *what) { printf("  [%s] %s\n", ok ? "PASS" : "FAIL", what); if (!ok) failures++; }

struct Egg {                       // fitted to the log; vent 1.0 = as it was set on that cook
  double vent, fire = 0.15, pit = 76;
  void step(double fan) {
    const double draft = std::sqrt(std::max(pit - 60, 5.0) / 155);
    const double air = 0.010 + vent * 0.332 * draft + 0.511 * fan;
    fire += (air - fire) / (air > fire ? 8276 : 5687);
    pit += (60 + 600 * fire - pit) / 313;
  }
};

int main() {
  std::vector<float> T, S;
  FILE *f = fopen("cook_2026-12-24.txt", "r");
  if (!f) { printf("cook_2026-12-24.txt not found\n"); return 1; }
  float t, s, o;
  while (fscanf(f, "%f %f %f", &t, &s, &o) == 3) { T.push_back(t / 10); S.push_back(s); }
  fclose(f);

  printf("Replay of the recorded cook\n");
  EggControl c; c.cfg.setpointF = S[0]; c.setMode(MODE_AUTO);
  float easeAt = 0, late = 0; bool stopped = false;
  for (size_t i = 0; i + 1 < T.size(); i++) {
    c.setSetpoint(S[i]);
    float sum = 0;
    for (int k = 0; k < 30; k++) sum += c.update(T[i] + (T[i + 1] - T[i]) * k / 30.0f, 1).outputPct;
    if (!easeAt && i > 60 && sum / 30 < 70) easeAt = S[i] - T[i];
    if (T[i] > S[i] - 10) stopped = true;
    if (stopped) late = std::max(late, sum / 30);
  }
  printf("    fan first under 70 %% at %.0f F short; most it asks for from 10 F short onwards: %.0f %%\n", easeAt, late);
  check(easeAt >= 25, "backs off well before the target");
  check(late < 5, "and does not come back on as the pit arrives");

  for (double vent : {0.8, 0.6, 0.4}) {
    printf("Warm-up to 260 F, vent at %.0f %% of that cook's\n", vent * 100);
    Egg e{vent};
    EggControl k; k.cfg.setpointF = 260; k.setMode(MODE_AUTO);
    double peak = 0, lo = 1e9, hi = 0, arrive = -1, out = 0;
    for (int n = 0; n < 6 * 3600; n++) {
      const float u = k.update((float)e.pit, 1).outputPct;
      e.step(u / 100);
      peak = std::max(peak, e.pit);
      if (arrive < 0 && e.pit > 257) arrive = n / 60.0;
      if (n > 4 * 3600) { lo = std::min(lo, e.pit); hi = std::max(hi, e.pit); out = u; }
    }
    printf("    within 3 F after %.0f min, peak %.1f F, hours 4 to 6: %.1f..%.1f F with the fan at %.0f %%\n", arrive, peak, lo, hi, out);
    check(peak < 265, "overshoots by less than 5 F");
    check(arrive > 0 && arrive < 120, "gets there within 2 hours");
    check(lo > 257 && hi < 263, "holds within 3 F");
  }
  printf(failures ? "%d FAILED\n" : "ALL PASSED\n", failures);
  return failures ? 1 : 0;
}
