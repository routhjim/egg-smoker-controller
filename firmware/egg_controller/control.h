// Control logic for the egg controller. No Arduino dependencies, so the same
// code runs on the ESP32 and in the desktop simulation (tools/sim.cpp).
#pragma once
#include <math.h>
#include <stdint.h>

enum EggMode : uint8_t { MODE_OFF = 0, MODE_AUTO = 1, MODE_MANUAL = 2 };

struct EggConfig {
  float setpointF  = 225.0f;
  // PID in degrees F, output in percent. Deliberately gentle on P and heavy on D:
  // a kamado cannot shed heat, so the controller has to brake well before the target
  // rather than correct after it. Chosen in simulation (tools/hostcheck); tune on your egg.
  float kp         = 1.0f;    // % per degF
  float ki         = 0.002f;  // % per degF per second
  float kd         = 150.0f;  // % per degF/second
  // The output is the fan: 30 % output = fan running 30 % of the time (or at 30 % speed).
  // The damper is set by hand, so that natural draft alone falls a little short of the target.
  float fanMinPct  = 30.0f;   // lowest PWM setting at which the fan reliably turns; less than this is given as bursts
  float fanMaxPct  = 100.0f;  // fan share at 100 % output; lower it if the fan overpowers a small fire
  // Lid-open detection
  float lidDropPct = 6.0f;    // pit falls this % below setpoint after having reached it
  float lidHoldS   = 240.0f;  // hold the air shut this long, or until the pit recovers
  float manualPct  = 0.0f;    // output used in MODE_MANUAL
  // Approach brake, fire watch and cold-pit stop (see EggControl for what they do).
  float brakeS     = 300.0f;  // ease the fan once the pit would reach the target this soon; 0 = brake off
  float leadF      = 20.0f;   // on a long climb, start easing at most this far short of the target
  float fireWatchS = 600.0f;  // hard fan this long without a rise: warn "fire weak" / "fire dying"
  float fireDropF  = 15.0f;   // fallen this far since the hard fan began: "dying" rather than "weak"
  float coldF      = 140.0f;  // stop the fan if the pit reads under this after coldS of hard fan; 0 = never
  float coldS      = 600.0f;
};

struct EggOutputs {
  float outputPct = 0;  // PID (or manual) output, 0..100
  float fanPct    = 0;  // 0..fanMaxPct
  bool  lidOpen   = false;
  bool  cold      = false;  // fan stopped: the pit reads cold and full fan has not warmed it (see EggControl)
  bool  braking   = false;  // the approach brake is easing the fan ahead of the target
  float brake     = 1.0f;   // share of the PID's request the brake lets through (1 = none taken off)
  uint8_t fire    = 0;      // FIRE_OK / FIRE_WEAK / FIRE_DYING: a warning only, the fan keeps running
};

enum FireState : uint8_t { FIRE_OK = 0, FIRE_WEAK = 1, FIRE_DYING = 2 };

static inline float clampf(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }

class EggControl {
 public:
  EggConfig cfg;
  EggMode   mode = MODE_OFF;
  float     lookaheadS = 300.0f;  // seconds; see the integral term below
  float     lidRateF   = 0.25f;   // degF per second (15 degF a minute) of fall that means "lid is up"
  // Approach brake: while the pit climbs, the fan is eased off as soon as the pit would reach
  // the target within brakeS seconds at its current rate, or once it is within leadShare of the
  // whole climb (capped at cfg.leadF), whichever is further out, in proportion to how close it is.
  // A long warm-up eases 20 degF early even when its last stretch looks slow: the coals and the
  // ceramic have soaked up the whole climb and keep it going after the fan stops. 0 = off.
  // Fire watch. A stretch of hard fan (80 %+) is judged by which way the pit goes, never by a
  // clock alone: rising by fireRiseF restarts the stretch (the embers are answering). After
  // fireWatchS without that, the pit is either holding level (FIRE_WEAK: open the vent or add
  // fuel) or still falling, fireDropF or more below where the stretch began (FIRE_DYING: blowing
  // on embers that are going out). Both are warnings only: the fan keeps working, because
  // stopping it is what would let a struggling fire die.
  float     fireRiseF  = 5.0f;
  // Ease-off zone on a long climb: leadShare of the climb (a 50 degF climb starts easing 17 degF
  // short), capped at cfg.leadF. farF: closer than this the PID always has the say, so a small
  // sag after holding never turns the fan flat out.
  float     leadShare  = 0.35f;
  float     farF       = 15.0f;
  // During the warm-up the integral is left alone while the pit is on course to arrive within
  // arriveS at its current rate; a climb that has nearly stalled short lets it build again.
  float     arriveS    = 1200.0f;
  // The one case that stops the fan: the pit READS cold (under coldF) and coldS of hard fan
  // has not raised it fireRiseF. That is a fire that is out, or a probe lying outside the grill
  // while the real fire is fanned without limit. It resumes on its own when the reading rises
  // coldResumeF (relit, or the probe put back). The timings themselves are in EggConfig.
  float     coldResumeF = 10.0f;

  void reset() {
    integ_ = 0; dFilt_ = 0; rateSlow_ = 0; haveLast_ = false;
    reached_ = false; lidOpen_ = false; lidTimer_ = 0; outAvg_ = 30; autoS_ = 0;
    clearWatch(); cold_ = false; coastT_ = 0;
    haveLow_ = false; wasBraking_ = false; approachDone_ = false;
  }

  void setMode(EggMode m) {
    if (m != mode) { mode = m; reset(); }
  }

  void setSetpoint(float f) {
    if (f != cfg.setpointF) {
      // A new target means "have we reached it yet" has to be learned again,
      // otherwise raising the setpoint would look like an open lid.
      if (f > cfg.setpointF) { haveLow_ = false; approachDone_ = false; }  // a raised target starts a new climb from here
      cfg.setpointF = f; reached_ = false; lidOpen_ = false; outAvg_ = 30; autoS_ = 0;
      clearWatch(); coastT_ = 0;
    }
  }

  bool    lidOpen() const { return lidOpen_; }
  bool    cold() const { return cold_; }
  uint8_t fire() const { return fire_; }
  float   lidSecondsLeft() const { return lidOpen_ ? lidTimer_ : 0; }
  float   integral() const { return integ_; }
  float   rateFPerMin() const { return rateSlow_ * 60.0f; }

  // What to do with the hand-set damper, judged from the last several minutes in Auto:
  // 0 = leave it, 1 = close it a notch (natural draft alone is carrying the pit past the target:
  // said as soon as the fan has been idle 45 seconds and the pit is still heading for
  // 10 degF over, not only once it is there), 2 = open it a notch (fan working hard to hold the target).
  int damperAdvice() const {
    if (mode != MODE_AUTO || lidOpen_ || cold_ || !haveLast_) return 0;
    if (coastT_ >= 45) return 1;
    if (reached_ && outAvg_ < 3 && lastTemp_ > cfg.setpointF + 5) return 1;
    // A long warm-up is normal, so "open it" waits until the target has been reached once
    // or half an hour has gone by.
    if (outAvg_ > 70 && lastTemp_ < cfg.setpointF && (reached_ || autoS_ > 1800)) return 2;
    return 0;
  }

  // Turn the 0..100 output into a fan share.
  EggOutputs mapOutput(float u) const {
    EggOutputs o;
    o.outputPct = clampf(u, 0, 100);
    o.fanPct = o.outputPct * clampf(cfg.fanMaxPct, 0, 100) / 100.0f;
    return o;
  }

  // Call at a steady interval (about once a second) with a valid pit temperature.
  EggOutputs update(float tempF, float dt) {
    if (mode == MODE_OFF) { reset(); return mapOutput(0); }
    if (mode == MODE_MANUAL) { reset(); return mapOutput(cfg.manualPct); }

    const float sp = cfg.setpointF;
    autoS_ += dt;

    // --- derivative on measurement, low-pass filtered (thermocouple steps are 0.45 degF) ---
    float rate = 0;
    if (haveLast_ && dt > 0) rate = (tempF - lastTemp_) / dt;
    lastTemp_ = tempF; haveLast_ = true;
    const float tau = 30.0f;
    dFilt_ += (rate - dFilt_) * (dt / (tau + dt));
    rateSlow_ += (rate - rateSlow_) * (dt / (120.0f + dt));   // the trend over a couple of minutes

    // --- lid-open detection ---
    // Two tells: the pit has dropped well under a target it had already reached, or it is
    // falling faster than a closed kamado ever does (ceramic cools by a degree or two a minute).
    if (!lidOpen_) {
      if (tempF >= sp) reached_ = true;
      const bool dropped  = reached_ && tempF < sp * (1.0f - cfg.lidDropPct / 100.0f);
      const bool plunging = dFilt_ < -lidRateF;
      if (cfg.lidDropPct > 0 && (dropped || plunging)) { lidOpen_ = true; lidTimer_ = cfg.lidHoldS; }
    } else {
      lidTimer_ -= dt;
      if (tempF >= sp) { lidOpen_ = false; }
      else if (lidTimer_ <= 0) { lidOpen_ = false; reached_ = false; }
    }

    if (lidOpen_) {
      // Feeding a fire with the lid up is how you get a 500 degF brisket. Stop the fan, keep the integral.
      EggOutputs o = mapOutput(0);
      o.lidOpen = true;
      clearWatch(); coastT_ = 0;
      return o;
    }
    if (cold_) {
      if (tempF >= coldRefF_ + coldResumeF) { cold_ = false; clearWatch(); }   // relit, or the probe is back in
      else { EggOutputs o = mapOutput(0); o.cold = true; return o; }
    }

    // --- how far this approach climbs ---
    // lowF_ is the coolest the pit has been since it was last at the target (or since Auto began,
    // or the target was raised), so sp - lowF_ is the size of the climb now under way.
    if (!haveLow_ || tempF >= sp) { lowF_ = tempF; haveLow_ = true; }
    else lowF_ = fminf(lowF_, tempF);
    const float err = sp - tempF;
    const bool brakeOn = cfg.brakeS > 0;
    // The ease-off zone: how far short of the target the fan starts backing off. The larger of
    // what today's climb rate covers in brakeS, and leadShare of the whole climb (capped at
    // leadF): ceramic and coals keep the climb going long after the fan stops, more so the
    // longer the fan has been feeding them, even when the climb itself looks slow.
    // Once one approach has been braked (the brake let go short of the target, or the target was
    // reached), only the rate-based lead applies until the pit is well short again: otherwise a
    // pit holding a little under the target would keep being braked.
    if (err >= fmaxf(farF, cfg.leadF)) approachDone_ = false;
    else if (err <= 0) approachDone_ = true;
    const float lead = fmaxf(dFilt_ * cfg.brakeS, approachDone_ ? 0.0f : fminf(cfg.leadF, leadShare * (sp - lowF_)));
    // Well short (outside both the ease-off zone and farF) is the warm-up: the fan follows P and D,
    // tapering as the gap closes, and the integral is left alone while the pit is on its way.
    // Building it during a long warm-up is what kept the fan at 65 % as the pit reached the
    // target on the 23 Dec 2026 cook, and took a quarter of an hour to unwind.
    const bool far = brakeOn && err > fmaxf(lead, farF);
    const bool climbing = dFilt_ > 0.004f;                 // faster than 0.25 degF a minute

    // --- PID ---
    const float p = cfg.kp * err;
    const float d = -cfg.kd * dFilt_;
    const float unsat = p + integ_ + d;
    float u = unsat;
    const float u0 = clampf(u, 0, 100);

    // --- approach brake ---
    // Inside the ease-off zone while still climbing, the fan gets err/lead of what the PID asks
    // for: half at half-way, nothing at the target.
    bool braking = false;
    if (brakeOn && !far && err > 0 && err < lead && climbing) { u *= err / lead; braking = true; }

    // --- integral ---
    // Anti-windup: only integrate while the output is not pinned in the direction of the error,
    // not while a warm-up is on its way and not while the first approach is being braked.
    // Charcoal answers slowly, so it works on where the pit is heading (lookaheadS from now at
    // the current rate) rather than where it is.
    const bool pinnedHigh = unsat >= 100 && err > 0;
    const bool pinnedLow  = unsat <= 0 && err < 0;
    const bool onTheWay   = far && dFilt_ * arriveS > err;
    const float errAhead = err - dFilt_ * lookaheadS;
    if (!onTheWay && !(braking && !approachDone_) && !pinnedHigh && !pinnedLow)
      integ_ = clampf(integ_ + cfg.ki * errAhead * dt, 0, 100);
    if (!braking && wasBraking_) approachDone_ = true;    // the brake has let go: this approach is over
    wasBraking_ = braking;

    EggOutputs o = mapOutput(u);
    o.braking = braking; o.brake = u0 > 0 ? (braking ? u / u0 : 1.0f) : 1.0f;
    outAvg_ += (o.outputPct - outAvg_) * (dt / (300.0f + dt));   // five-minute average, for damperAdvice()

    // Natural draft overshooting: fan idle, yet the pit is heading for 10 degF over within 5 minutes.
    if (o.outputPct < 1 && rateSlow_ > 0 && tempF + rateSlow_ * 300.0f > sp + 10) coastT_ += dt;
    else coastT_ = 0;

    // --- fire watch ---
    if (o.outputPct >= 80) {
      if (!watchOn_ || tempF >= watchRefF_ + fireRiseF) { watchOn_ = true; watchRefF_ = tempF; watchT_ = 0; fire_ = FIRE_OK; }
      watchT_ += dt;
      if (watchT_ >= cfg.fireWatchS)
        fire_ = (tempF <= watchRefF_ - cfg.fireDropF && rateSlow_ < -0.005f) ? FIRE_DYING : FIRE_WEAK;
      if (cfg.coldF > 0 && tempF < cfg.coldF && watchT_ >= cfg.coldS) {
        cold_ = true; coldRefF_ = tempF; o = mapOutput(0); o.cold = true;
      }
    } else if (o.outputPct < 50) {
      clearWatch();                     // the fire is keeping up again
    }
    o.fire = fire_;
    return o;
  }

 private:
  void clearWatch() { watchOn_ = false; watchT_ = 0; fire_ = FIRE_OK; }

  float integ_ = 0, dFilt_ = 0, rateSlow_ = 0, lastTemp_ = 0;
  bool  haveLast_ = false;
  bool  reached_ = false, lidOpen_ = false;
  float lidTimer_ = 0;
  float outAvg_ = 30, autoS_ = 0, coastT_ = 0;
  bool  watchOn_ = false, cold_ = false;
  uint8_t fire_ = FIRE_OK;
  float watchT_ = 0, watchRefF_ = 0, coldRefF_ = 0;
  float lowF_ = 0;
  bool  haveLow_ = false, wasBraking_ = false, approachDone_ = false;
};

// Turns a fan share into "on at this duty, right now?".
// Below fanMinPct a fan will not turn slower (it stalls, or holds its minimum speed), so instead
// it gets bursts at fanMinPct, on for the matching share of the time. A burst is never shorter
// than minOnS; for small shares the gap between bursts grows instead (2 % = one burst a minute).
class FanPulser {
 public:
  float periodS = 10.0f;
  float minOnS  = 0.0f;   // shortest burst worth making (a fan needs about a second to spin up)

  // Returns the duty (0..100) to apply for the coming dt seconds.
  float update(float fanPct, float fanMinPct, float dt) {
    fanMinPct = clampf(fanMinPct, 1, 100);
    if (phase_ < 1e6f) phase_ += dt;                       // time since the last burst began
    if (fanPct <= 0.5f) return 0;
    if (fanPct >= fanMinPct) { phase_ = 0; return fanPct; }
    const float share  = fanPct / fanMinPct;
    const float onTime = fmaxf(minOnS, periodS * share);
    const float period = onTime / share;
    if (phase_ >= period) phase_ = 0;                      // a request hovering around zero cannot retrigger early
    return phase_ < onTime ? fanMinPct : 0;
  }

 private:
  float phase_ = 1e9f;
};
