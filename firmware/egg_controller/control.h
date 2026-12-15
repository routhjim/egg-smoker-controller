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
};

struct EggOutputs {
  float outputPct = 0;  // PID (or manual) output, 0..100
  float fanPct    = 0;  // 0..fanMaxPct
  bool  lidOpen   = false;
  bool  stalled   = false;
};

static inline float clampf(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }

class EggControl {
 public:
  EggConfig cfg;
  EggMode   mode = MODE_OFF;
  float     lookaheadS = 300.0f;  // seconds; see the integral term below
  float     lidRateF   = 0.25f;   // degF per second (15 degF a minute) of fall that means "lid is up"
  // Stall guard: this long at 90 %+ output without the pit gaining stallRiseF means the fan is
  // not reaching the fire or the probe is not in the pit. Either way, stop blowing. 0 = off.
  float     stallS     = 600.0f;
  float     stallRiseF = 5.0f;

  void reset() {
    integ_ = 0; dFilt_ = 0; haveLast_ = false;
    reached_ = false; lidOpen_ = false; lidTimer_ = 0; outAvg_ = 30; autoS_ = 0;
    stalled_ = false; stallOn_ = false; stallT_ = 0;
  }

  void setMode(EggMode m) {
    if (m != mode) { mode = m; reset(); }
  }

  void setSetpoint(float f) {
    if (f != cfg.setpointF) {
      // A new target means "have we reached it yet" has to be learned again,
      // otherwise raising the setpoint would look like an open lid.
      cfg.setpointF = f; reached_ = false; lidOpen_ = false; outAvg_ = 30; autoS_ = 0;
      stalled_ = false; stallOn_ = false; stallT_ = 0;
    }
  }

  bool  lidOpen() const { return lidOpen_; }
  bool  stalled() const { return stalled_; }   // cleared by changing the mode or the target
  float lidSecondsLeft() const { return lidOpen_ ? lidTimer_ : 0; }
  float integral() const { return integ_; }

  // What to do with the hand-set damper, judged from the last several minutes in Auto:
  // 0 = leave it, 1 = close it a notch (pit above target with the fan idle: natural draft
  // alone is too much), 2 = open it a notch (fan working hard just to hold the target).
  int damperAdvice() const {
    if (mode != MODE_AUTO || lidOpen_ || stalled_ || !haveLast_) return 0;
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
      stallOn_ = false;
      return o;
    }
    if (stalled_) { EggOutputs o = mapOutput(0); o.stalled = true; return o; }

    // --- PID ---
    const float err = sp - tempF;
    const float p = cfg.kp * err;
    const float d = -cfg.kd * dFilt_;
    const float unsat = p + integ_ + d;
    // Anti-windup: only integrate while the output is not pinned in the direction of the error.
    const bool pinnedHigh = unsat >= 100 && err > 0;
    const bool pinnedLow  = unsat <= 0 && err < 0;
    // Charcoal answers slowly, so the integral works on where the pit is heading
    // (lookaheadS from now at the current rate) rather than where it is. While the pit is
    // still climbing toward the target this stops the integral piling up and overshooting;
    // once the temperature is steady the two are the same thing.
    const float errAhead = err - dFilt_ * lookaheadS;
    if (!pinnedHigh && !pinnedLow) integ_ = clampf(integ_ + cfg.ki * errAhead * dt, 0, 100);

    EggOutputs o = mapOutput(p + integ_ + d);
    outAvg_ += (o.outputPct - outAvg_) * (dt / (300.0f + dt));   // five-minute average, for damperAdvice()

    // --- stall guard ---
    if (stallS > 0 && o.outputPct >= 90) {
      if (!stallOn_ || tempF >= stallRefF_ + stallRiseF) { stallOn_ = true; stallRefF_ = tempF; stallT_ = 0; }
      stallT_ += dt;
      if (stallT_ >= stallS) { stalled_ = true; o = mapOutput(0); o.stalled = true; }
    } else {
      stallOn_ = false;
    }
    return o;
  }

 private:
  float integ_ = 0, dFilt_ = 0, lastTemp_ = 0;
  bool  haveLast_ = false;
  bool  reached_ = false, lidOpen_ = false;
  float lidTimer_ = 0;
  float outAvg_ = 30, autoS_ = 0;
  bool  stalled_ = false, stallOn_ = false;
  float stallT_ = 0, stallRefF_ = 0;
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
