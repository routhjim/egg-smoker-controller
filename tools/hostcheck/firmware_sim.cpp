// Runs the real sketch (egg_controller.ino) on a desktop against a crude model of a
// charcoal kamado. The point is to exercise the firmware end to end - reading the
// thermocouple chip, the slope rule, lid detection, fan drive and tach, the JSON API - not to tune
// the control values: the smoker model is a rough guess, your egg will differ.
//
// Build and run with tools/hostcheck/run.sh

#include "Arduino.h"
#include "WiFi.h"
#include "WebServer.h"
#include "ESPmDNS.h"
#include "Preferences.h"
#include "Wire.h"

SerialStub Serial; EspStub ESP; WiFiStub WiFi; MdnsStub MDNS; WireStub Wire;
std::map<std::string, std::string> g_nvs;

#include "config.h"

namespace sim {
uint64_t us = 0;

// ---- smoker model ----
double tAmb = 70, fire = 0.08, pit = 118, sensed = 118;
double damper = 0.20;               // 0..1, the hand-set damper (EGG_DAMPER)
bool   lidUp = false;
double plantGain = 1.0, plantSlow = 1.0;   // EGG_PLANT_GAIN / EGG_PLANT_SLOW: stress the tuning against other eggs

// ---- a 4-pin PC fan on one of the board's headers ----
int    fanPort = 1;                 // which header it is plugged into (EGG_FAN_PORT)
bool   fanUnplugged = false;
bool   fanIdles = false;            // true: keeps turning at its minimum speed when asked for 0 %
double pwm = 0;                     // 0..1, what the firmware is sending on that header
double rpm = 0, fan = 0;            // speed, and air moved as a share of full speed
double pwmSum = 0, pwmAvg = 0;      // integral of pwm over time, and a ~10 s average
double tachAcc = 0;
bool   pwmEverUneven = false;       // the four headers were ever given different duties
void (*tachIsr[40])() = {};

std::map<int, uint32_t> duty;       // by pin
std::map<int, int> chanPin;         // core 2.x: channel -> pin
std::map<int, int> pinLevel;        // plain outputs
bool   poweredWhileStopped = false; // boards with a fan power switch: it was ever left on with the fan told to stop

void stepFan(double dt) {
  // what the fan's speed pin sees (a board may invert the signal on the way), and whether the fan has power
  double pin = (duty.count(PIN_FAN_PWM[fanPort]) ? duty[PIN_FAN_PWM[fanPort]] : 0) / 255.0;
  if (FAN_PWM_INVERTED) pin = 1.0 - pin;
  const bool powered = PIN_FAN_POWER < 0 || pinLevel[PIN_FAN_POWER] == HIGH;
  if (PIN_FAN_POWER >= 0 && powered && pin < 0.002) poweredWhileStopped = true;
  pwm = powered ? pin : 0;
  for (int i = 1; i < FAN_PORTS; i++) if (duty[PIN_FAN_PWM[i]] != duty[PIN_FAN_PWM[0]]) pwmEverUneven = true;
  double target = pwm < 0.05 ? (fanIdles ? 400 : 0) : pwm < 0.2 ? 400 : 400 + 1400 * (pwm - 0.2) / 0.8;
  if (!powered) target = 0;
  if (fanUnplugged) { target = 0; rpm = 0; }
  rpm += (target - rpm) * dt / ((target > rpm ? 0.7 : 1.5) + dt);
  if (rpm < 20 && target == 0) rpm = 0;
  fan = rpm / 1800.0;
  pwmSum += pwm * dt;
  pwmAvg += (pwm - pwmAvg) * dt / (10.0 + dt);
  tachAcc += rpm / 60.0 * 2.0 * dt;             // two pulses a turn
  while (tachAcc >= 1) { tachAcc -= 1; if (tachIsr[PIN_FAN_TACH[fanPort]]) tachIsr[PIN_FAN_TACH[fanPort]](); }
}

void step(double dt) {
  stepFan(dt);
  // Air: gasket leaks + natural draft through the damper (top vent cracked, as for any
  // low-and-slow cook) + whatever the fan forces through the damper opening.
  double draft = std::sqrt(std::max(pit - tAmb, 10.0) / 155.0);
  double air = 0.03 + plantGain * (damper * 0.8 * draft + fan * std::sqrt(damper) * 1.2) + (lidUp ? 1.5 : 0);
  air = std::min(air, 3.0);
  double tauFire = (air > fire ? 300 : 600) * plantSlow;          // fires build faster than they die
  fire += (air - fire) / tauFire * dt;
  pit += (tAmb + 600 * fire - pit) / (420 * plantSlow) * dt;      // ceramic makes the dome slow to follow
  if (lidUp) pit += (tAmb - pit) / 40 * dt;
  sensed += (pit - sensed) / 15 * dt;
}

void advance(uint64_t du) {
  static uint64_t acc = 0;
  us += du; acc += du;
  while (acc >= 100000) { acc -= 100000; step(0.1); }
}

// ---- thermocouple reader chips ----
bool   readerMissing = false;       // chip not there (MCP9600: the Qwiic cable is out)
bool   probeOut = false;            // probe lying outside the grill: reads room temperature, nothing to flag
bool   probeUnplugged = false;      // probe disconnected: a MAX31855 flags it, an MCP9600 just reads room temperature
bool   rangeFlag = false;           // the chip reports a bad input (out of range / shorted)
double foodTemp = 150;
double probeF(int which) { return which ? foodTemp : ((probeOut || probeUnplugged) ? tAmb + 2 : sensed); }
#if TC_CHIP == TC_MAX31855
uint32_t shiftReg = 0; int sck = 0;
void latch(int which) {
  double c = (probeF(which) - 32) * 5.0 / 9.0 + ((rand() % 3) - 1) * 0.25;
  uint32_t v = ((uint32_t)(std::lround(c / 0.25) & 0x3FFF) << 18) | (400u << 4);       // probe, and 25 C on the chip itself
  if (which == 0 && probeUnplugged) v |= 0x00010001;                                     // fault + open circuit
  if (which == 0 && rangeFlag) v |= 0x00010002;                                          // fault + short to ground
  shiftReg = readerMissing ? 0 : v;
}
#endif
struct Mcp { uint8_t reg = 0; bool awake = false; uint8_t cfg5 = 0xFF, cfg6 = 0xFF; };
std::map<uint8_t, Mcp> chips;
uint8_t oledAt = 0x3C;              // where the simulated display answers (EGG_OLED_ADDR)
bool present(uint8_t addr) {
#if USE_OLED
  if (addr == oledAt) return true;
#endif
  if (readerMissing) return false;
  return addr == 0x60 || (USE_FOOD_PROBE && addr == 0x67);
}
}  // namespace sim

bool simI2cWrite(uint8_t addr, const std::vector<uint8_t> &b) {
  if (!sim::present(addr)) return false;
  sim::Mcp &m = sim::chips[addr];
  if (b.size() >= 1) m.reg = b[0];
  if (b.size() >= 2) { if (m.reg == 0x05) m.cfg5 = b[1]; if (m.reg == 0x06) m.cfg6 = b[1]; }
  return true;
}
bool simI2cRead(uint8_t addr, uint8_t n, std::vector<uint8_t> &out) {
  if (!sim::present(addr)) { sim::chips.erase(addr); return false; }
  sim::Mcp &m = sim::chips[addr];
  if (!m.awake) { m.awake = true; return false; }          // the real chip ignores its first request
  if (m.reg == 0x20) out = {0x40, 0x12};                    // device ID, revision
  else if (m.reg == 0x04) out = {(uint8_t)(0x40 | (sim::rangeFlag ? 0x10 : 0))};
  else if (m.reg == 0x00) {
    double f = sim::probeF(addr == 0x60 ? 0 : 1);
    double c = (f - 32) * 5.0 / 9.0 + ((rand() % 9) - 4) * 0.0625;   // a few counts of flicker
    int16_t raw = (int16_t)std::lround(c * 16);
    out = {(uint8_t)(raw >> 8), (uint8_t)(raw & 0xFF)};
  } else out.assign(n, 0);
  out.resize(n);
  return true;
}

uint32_t millis() { return (uint32_t)(sim::us / 1000); }
void delay(uint32_t ms) { sim::advance((uint64_t)ms * 1000); }
void delayMicroseconds(uint32_t u) { sim::advance(u); }
void pinMode(int, int) {}
#if TC_CHIP == TC_MAX31855
void digitalWrite(int pin, int level) {
  sim::pinLevel[pin] = level;
  for (int i = 0; i < 2; i++) if (pin == PIN_TC_CS[i] && level == LOW) sim::latch(i);
  if (pin == PIN_TC_SCK) {
    if (sim::sck == HIGH && level == LOW) sim::shiftReg <<= 1;       // the chip shifts on the falling edge
    sim::sck = level;
  }
}
int digitalRead(int pin) { return pin == PIN_TC_SO ? ((sim::shiftReg & 0x80000000u) ? 1 : 0) : 0; }
#else
void digitalWrite(int pin, int level) { sim::pinLevel[pin] = level; }
int digitalRead(int) { return 0; }
#endif
void attachInterrupt(int pin, void (*isr)(), int) { sim::tachIsr[pin] = isr; }

#if ESP_ARDUINO_VERSION_MAJOR >= 3
bool ledcAttachChannel(uint8_t pin, uint32_t, uint8_t, int8_t) { sim::duty[pin] = 0; return true; }
bool ledcWrite(uint8_t pin, uint32_t d) { sim::duty[pin] = d; return true; }
#else
uint32_t ledcSetup(uint8_t, uint32_t f, uint8_t) { return f; }
void ledcAttachPin(uint8_t pin, uint8_t ch) { sim::chanPin[ch] = pin; }
void ledcWrite(uint8_t ch, uint32_t d) { sim::duty[sim::chanPin[ch]] = d; }
#endif

// The sketch itself.
#include "egg_controller.ino"

// ---------------------------------------------------------------- scenario
static int failures = 0;
static void check(bool ok, const char *what) {
  printf("  [%s] %s\n", ok ? "PASS" : "FAIL", what);
  if (!ok) failures++;
}
static double simS() { return sim::us / 1e6; }
static void runUntil(double tEnd, FILE *csv, std::function<void()> each = nullptr) {
  static double nextLog = 0;
  while (simS() < tEnd) {
    loop();
    if (each) each();
    if (csv && simS() >= nextLog) {
      nextLog += 10;
      fprintf(csv, "%.0f,%.1f,%.1f,%.0f,%.1f,%.1f,%.1f,%d\n", simS(), sim::pit, pitF, ctl.cfg.setpointF,
              out.outputPct, sim::damper * 100, sim::pwm * 100, out.lidOpen ? 1 : 0);
    }
  }
}

int main(int argc, char **argv) {
  FILE *csv = argc > 1 ? fopen(argv[1], "w") : nullptr;
  if (csv) fprintf(csv, "t_s,pit_true_F,pit_read_F,setpoint_F,output_pct,damper_pct,fan_pwm_pct,lid\n");
  double T = 0;                                   // scenario clock, seconds
  auto run = [&](double secs, std::function<void()> each = nullptr) { T += secs; runUntil(T, csv, each); };
  if (const char *v = getenv("EGG_FAN_PORT")) sim::fanPort = atoi(v);
  if (sim::fanPort >= FAN_PORTS) sim::fanPort = FAN_PORTS - 1;
  if (const char *v = getenv("EGG_OLED_ADDR")) sim::oledAt = (uint8_t)strtol(v, nullptr, 0);

  printf("Boot (fan on header %d)\n", sim::fanPort + 1);
  setup();
  run(3);
  check(ctl.mode == MODE_OFF, "starts in Off");
  check(sim::pwm == 0 && sim::fan < 0.01, "Off: fan stopped");
#if TC_CHIP == TC_MCP9600
  check(tcAddr[0] == 0x60 && sim::chips[0x60].cfg5 == 0x02, "finds the thermocouple reader and sets it up for type K");
#else
  check(readerOk[0], "thermocouple chip answers");
#endif
  check(fabs(pitF - sim::sensed) < 1.0, "pit reading matches the simulated probe");
  check(server.request("/").find("<title>Egg Controller</title>") != std::string::npos, "serves the web page");
  check(WiFi.ap && WiFi.softAPIP().text() == "192.168.71.1", "hotspot is up at its own address, clear of common router addresses");
#if USE_FOOD_PROBE
  check(readerOk[1] && fabs(foodF - sim::foodTemp) < 1.0, "second input read as the food probe");
#endif

  printf("Auto, 225 F from a small lit fire, damper set by hand\n");
  std::map<std::string, std::string> first = {{"mode", "1"}, {"sp", "225"}};
  for (const char *k : {"aheadMin", "easeF", "fmax", "fmin"})   // e.g. EGG_aheadMin=5 ./sim to try other tunings
    if (const char *v = getenv((std::string("EGG_") + k).c_str())) first[k] = v;
  if (const char *v = getenv("EGG_PLANT_GAIN")) sim::plantGain = atof(v);
  if (const char *v = getenv("EGG_PLANT_SLOW")) sim::plantSlow = atof(v);
  if (const char *v = getenv("EGG_DAMPER")) sim::damper = atof(v);
  const double damper0 = sim::damper;
  server.request("/api/set", first);
  double peak = 0; bool sawStall = false;
  run(3597, [&] { peak = std::max(peak, sim::pit); if (out.cold || out.fire) sawStall = true; });
  printf("    peak %.1f F, pit %.1f F, output %.1f %%, fan PWM averaging %.0f %%, damper %.0f %%\n", peak, sim::pit,
         out.outputPct, sim::pwmAvg * 100, sim::damper * 100);
  check(peak < 225 + 25, "ramp-up overshoot under 25 F");
  check(fabs(sim::pit - 225) < 3, "holds 225 F within 3 F after an hour");
  check(!sawStall, "a normal warm-up raises no fire warning and never stops the fan");
  double lo = 1e9, hi = -1e9;
  double sum = 0, top = 0; long cnt = 0;
  run(600, [&] { lo = std::min(lo, sim::pit); hi = std::max(hi, sim::pit); sum += out.outputPct; cnt++; top = std::max(top, (double)out.outputPct); });
  printf("    next 10 min: pit %.1f..%.1f F, fan averaging %.1f %%, at most %.0f %%\n", lo, hi, sum / cnt, top);
  check(sum / cnt > 2 && top < 60, "holding with the fan part-time");
  check(hi - lo < 4, "steady: pit stays inside a 4 F window");
  check(ctl.damperAdvice() == 0 && fanAlarm == 0, "no damper advice or fan alarm while it holds comfortably");
#if USE_OLED
  printf("    display: \"%s\"\n", oled.shown.c_str());
  check(oled.addr == sim::oledAt && oled.shown.find("225") != std::string::npos && oled.shown.find("AUTO") != std::string::npos,
        "display found at its address and shows the pit temperature and mode");
#endif

  printf("Lid opened for 90 s\n");
  sim::lidUp = true;
  bool sawLid = false; double fanWhileLid = 0;
  double lidSince = -1, lidDetectS = -1; const double lidT0 = T;
  run(90, [&] {
    if (!out.lidOpen) return;
    if (lidSince < 0) { lidSince = simS(); lidDetectS = simS() - lidT0; }
    sawLid = true;
    if (simS() - lidSince > 1.0) fanWhileLid = std::max(fanWhileLid, sim::pwm);   // allow the 100 ms fan tick
  });
  printf("    detected %.0f s after the lid went up\n", lidDetectS);
  sim::lidUp = false;
  check(sawLid && lidDetectS < 15, "lid-open detected within 15 s");
  check(fanWhileLid < 0.01, "fan told to stop while the lid is up");
  peak = 0;
  run(1710, [&] { peak = std::max(peak, sim::pit); });
  printf("    peak after lid %.1f F, pit %.1f F\n", peak, sim::pit);
  check(!out.lidOpen, "lid mode cleared");
  check(fabs(sim::pit - 225) < 4, "back at 225 F within 4 F");

  printf("Target raised to 275 F (a 50 F climb)\n");
  server.request("/api/set", {{"sp", "275"}});
  peak = 0; sawLid = false;
  double brakeAt = -1, brakeRate = 0, maxOut = 0;
  run(3000, [&] {
    peak = std::max(peak, sim::pit); if (out.lidOpen) sawLid = true;
    maxOut = std::max(maxOut, (double)out.outputPct);
    if (out.braking && out.brake < 0.95f && brakeAt < 0) { brakeAt = pitF; brakeRate = ctl.rateFPerMin(); }
  });
  printf("    fan peaked at %.0f %%; fan began easing at %.1f F (%.1f F short, climbing %.1f F/min); peak %.1f F, pit %.1f F, output %.1f %%\n",
         maxOut, brakeAt, 275 - brakeAt, brakeRate, peak, sim::pit, out.outputPct);
  check(!sawLid, "raising the target is not mistaken for an open lid");
  check(brakeAt > 0 && 275 - brakeAt >= 10, "the fan starts easing off well before the target");
  check(peak < 275 + 5 && fabs(sim::pit - 275) < 3, "lands on 275 F without overshooting");

  printf("Damper left too far open, then nearly shut\n");
  sim::damper = 0.45;
  bool sawClose = false; double sawCloseEarly = 0;
  run(1800, [&] { if (ctl.damperAdvice() == 1 && !sawClose) { sawClose = true; sawCloseEarly = pitF; } });
  printf("    close-the-damper advice first shown at %.1f F\n", sawCloseEarly);
  printf("    damper 45 %%: pit %.1f F, output %.1f %%\n", sim::pit, out.outputPct);
  check(sawClose, "advises closing the damper when natural draft alone overshoots");
  check(server.request("/api/status").find("\"advice\":1") != std::string::npos, "status carries the advice");
  check(sawCloseEarly > 0 && sawCloseEarly < 275 + 12, "says so early, by about 10 F over");
  printf("Damper then closed down hard (45 %% to 6 %%): the pit sags under target and the coals must catch up\n");
  { sim::damper = 0.06; double lo2 = 1e9; bool stopped = false, dying = false;
    run(5400, [&] { lo2 = std::min(lo2, sim::pit); if (out.cold) stopped = true;
                    if (out.fire == FIRE_DYING) dying = true; });
    printf("    lowest %.1f F, pit now %.1f F, output %.1f %%, fire state %d\n", lo2, sim::pit, out.outputPct, (int)out.fire);
    check(!stopped, "the fan keeps working the whole time");
    check(!dying, "a fire that is catching up is not called dying"); }
  sim::damper = 0.03;
  bool sawOpen = false, sawDying = false, fanOnWhileDying = true, sawCold = false; double coldAt = 0; std::string dyingJson;
  run(3600, [&] {
    if (ctl.damperAdvice() == 2) sawOpen = true;
    if (out.fire == FIRE_DYING) {
      if (!sawDying) dyingJson = server.request("/api/status");
      sawDying = true; if (out.outputPct < 80) fanOnWhileDying = false; }
    if (out.cold && !sawCold) { sawCold = true; coldAt = pitF; } });
  printf("    damper 3 %%: pit %.1f F, output %.1f %%, %s, fan stopped %s\n", sim::pit, out.outputPct,
         sawDying ? "warned the fire is dying" : "no dying warning", sawCold ? "once the pit read cold" : "never");
  check(sawOpen, "advises opening the damper when the fan cannot keep up");
  check(sawDying && fanOnWhileDying, "warns that the fire is dying, with the fan still running");
  check(!sawCold || coldAt < 140, "the fan is only ever stopped once the pit reads cold");
  check(dyingJson.find("\"fire\":2") != std::string::npos, "status carries the fire warning");
  sim::damper = damper0;
  run(2400);
  printf("    damper back: pit %.1f F, cold %d\n", sim::pit, (int)out.cold);
  check(!out.cold && fabs(sim::pit - 275) < 8, "with the damper opened again it recovers by itself, no mode switching");

  printf("Thermocouple reader unplugged\n");
  sim::readerMissing = true;
  run(20);
  check(probeFault && sim::pwm == 0, "no reader: fan stopped within 20 s");
  std::string st = server.request("/api/status");
  check(st.find("\"fault\":true") != std::string::npos && st.find("\"pit\":null") != std::string::npos, "status reports the fault");
  sim::readerMissing = false;
  run(20);
  check(!probeFault && readerOk[0], "found again and recovers when it is back");
  sim::rangeFlag = true;
  run(20);
  check(probeFault && sim::pwm == 0, "reader flags a bad input: fan stopped");
  sim::rangeFlag = false;
  run(600);

#if TC_CHIP == TC_MAX31855
  printf("Probe unplugged from the board\n");
  sim::probeUnplugged = true;
  run(20);
  check(probeFault && sim::pwm == 0, "this chip notices: probe fault, fan stopped within 20 s");
  sim::probeUnplugged = false;
  run(600);
#endif

  printf("Probe pulled out of the grill (reads room temperature, no fault flag)\n");
  sim::probeOut = true;
  peak = 0; sawStall = false; double stallAt = -1; const double outT0 = T;
  run(1500, [&] { peak = std::max(peak, sim::pit); if (out.cold && !sawStall) { sawStall = true; stallAt = simS() - outT0; } });
  printf("    fan stopped after %.0f min; pit peaked at %.0f F meanwhile\n", stallAt / 60, peak);
  check(sawStall && stallAt < 240 + 600 + 120, "a cold reading with full fan stops the fan");
  check(server.request("/api/status").find("\"cold\":true") != std::string::npos, "status reports the cold pit");
  sim::probeOut = false;
  run(60);
  check(!out.cold, "probe back in the grill: the fan resumes by itself");
  server.request("/api/set", {{"mode", "0"}});
  run(10);

  printf("Manual, and the fan itself\n");
  server.request("/api/set", {{"mode", "2"}, {"manual", "100"}});
  run(20);
  printf("    manual 100 %%: %d rpm reported (fan doing %.0f)\n", fanRpm, sim::rpm);
  check(abs(fanRpm - 1800) < 150, "fan speed is read from whichever header the fan is on");
  server.request("/api/set", {{"manual", "75"}});
  run(60);
  check(fabs(sim::pwmAvg - 0.75) < 0.03, "manual 75 %: steady 75 % on the PWM pin");
  server.request("/api/set", {{"manual", "4"}});
  const double sum0 = sim::pwmSum;
  run(300);
  printf("    manual 4 %%: bursts average %.1f %% over 5 minutes\n", (sim::pwmSum - sum0) / 3);
  check(fabs((sim::pwmSum - sum0) / 300 - 0.04) < 0.015, "manual 4 %: bursts at the fan's minimum add up to the right share");
  server.request("/api/set", {{"manual", "75"}});
  sim::fanUnplugged = true;
  run(15);
  check(fanAlarm == 1, "fan unplugged: 'not turning' alarm");
  sim::fanUnplugged = false;
  run(15);
  check(fanAlarm == 0, "alarm clears when the fan turns again");
  server.request("/api/set", {{"mode", "0"}});
  run(20);
  check(sim::pwm == 0 && sim::fan < 0.01 && fanAlarm == 0, "Off stops the fan");
  sim::fanIdles = true;
  run(20);
  if (PIN_FAN_POWER < 0)
    check(fanAlarm == 2 && server.request("/api/status").find("\"fanAlarm\":2") != std::string::npos,
          "a fan that keeps idling at 0 % is noticed and reported");
  else
    check(fanAlarm == 0 && sim::rpm == 0 && !sim::poweredWhileStopped,
          "the power switch stops even a fan that would idle at 0 %, and was never left on with the fan stopped");
  sim::fanIdles = false;
  run(20);
  check(!sim::pwmEverUneven, "all four fan headers were always driven alike");

  printf("Limits and persistence\n");
  server.request("/api/set", {{"sp", "900"}});
  check(ctl.cfg.setpointF == SETPOINT_MAX_F, "target is clamped to the maximum");
  server.request("/api/set", {{"sp", "250"}, {"mode", "1"}, {"easeF", "35"}});
  run(10);                                   // settings are written 3 s after the last change
  check(g_nvs.count("sp") && atof(g_nvs["sp"].c_str()) == 250 && atoi(g_nvs["mode"].c_str()) == 1, "settings saved");
  ctl = EggControl(); loadPrefs();           // what a power cut and restart would do
  check(ctl.mode == MODE_AUTO && ctl.cfg.setpointF == 250 && ctl.cfg.easeF == 35, "resumes Auto at 250 F after a restart");
  {
    std::string st0 = server.request("/api/status");
    check(st0.find("\"aheadMin\":10.0") != std::string::npos && st0.find("\"fireMin\":10") != std::string::npos &&
          st0.find("\"coldF\":140") != std::string::npos && st0.find("\"easeF\":35") != std::string::npos, "fan-behaviour settings reported, defaults as tested");
    server.request("/api/set", {{"aheadMin", "3.5"}, {"easeF", "30"}, {"fireMin", "20"}, {"fireDrop", "25"}, {"coldF", "0"}, {"coldMin", "15"}});
    run(10);
    ctl = EggControl(); loadPrefs();
    const EggConfig &c = ctl.cfg;
    check(fabsf(c.aheadS - 210) < 0.5f && c.easeF == 30 && fabsf(c.fireWatchS - 1200) < 0.5f && fabsf(c.fireDropF - 25) < 0.01f &&
          c.coldF == 0 && fabsf(c.coldS - 900) < 0.5f, "fan-behaviour settings saved and restored after a restart");
    server.request("/api/set", {{"aheadMin", "99"}, {"easeF", "0"}, {"coldF", "-5"}});
    check(ctl.cfg.aheadS == 30 * 60 && ctl.cfg.easeF == 5 && ctl.cfg.coldF == 0, "fan-behaviour settings are clamped to sane ranges");
    // with the stop turned off, a cold reading at full fan never stops the fan
    EggControl t; t.cfg.coldF = 0; t.cfg.setpointF = 225; t.setMode(MODE_AUTO);
    bool stopped = false;
    for (int i = 0; i < 3600; i++) { EggOutputs o = t.update(75, 1); if (o.cold || o.outputPct < 90) stopped = true; }
    check(!stopped, "stop temperature 0: the fan is never stopped");
    t.cfg.coldF = 140; t.cfg.coldS = 300; t.setMode(MODE_OFF); t.setMode(MODE_AUTO);
    double at = -1;
    for (int i = 0; i < 3600 && at < 0; i++) if (t.update(75, 1).cold) at = i;
    check(at >= 299 && at <= 302, "the stop waits the set time (5 min here)");
    // look-ahead off: the climb rate takes nothing off
    EggControl b; b.cfg.aheadS = 0; b.cfg.setpointF = 225; b.setMode(MODE_AUTO);
    bool braked = false;
    for (int i = 0; i < 600; i++) if (b.update(150 + i * 0.1f, 1).braking) braked = true;
    check(!braked, "look-ahead 0: the climb rate is ignored");
    server.request("/api/set", {{"aheadMin", "10"}, {"easeF", "25"}, {"fireMin", "10"}, {"fireDrop", "15"}, {"coldF", "140"}, {"coldMin", "10"}});
  }

  printf("Network name typed over USB\n");
  Serial.printed.clear(); ESP.restarted = false;
  Serial.in += "junk\r\nssid=Home Net 5\r\n";
  run(12);
  check(g_nvs["ssid"] == "Home Net 5" && ESP.restarted, "\"ssid=...\" saves the name exactly as typed and restarts");
  WiFi.onDisconnect(0, WiFiEventInfo_t{{201}});
  check(Serial.printed.find("reason 201") != std::string::npos && Serial.printed.find("wifi: ssid=\"Home Net 5\"") != std::string::npos,
        "a failed join and the WiFi state are reported on the serial port");
  // On a real board (core 3.3.12) turning modem sleep off before the join left it "connected" but unreachable.
  WiFi.connected = true; run(12);            // the WiFi housekeeping runs every 5 s
  bool once = WiFi.sleepOffCalls == 1;
  WiFi.connected = false; run(12); WiFi.connected = true; run(12);
  check(once && WiFi.sleepOffCalls == 2 && !WiFi.sleepOffBeforeJoin,
        "WiFi power saving is turned off once per join, and only after the join");
  WiFi.connected = false; run(12);

  printf("History and JSON\n");
  std::string h = server.request("/api/history");
  FILE *f = fopen("history.json", "w"); fputs(h.c_str(), f); fclose(f);
  f = fopen("status.json", "w"); fputs(server.request("/api/status").c_str(), f); fclose(f);
  check(histCount > 250, "history buffer filled");

  printf("Over-temperature\n");
  sim::pit = sim::sensed = 600; sim::fire = 0.9;
  run(10);
  check(overTemp && sim::pwm == 0, "above the alarm temperature the fan is stopped");

#if USE_OLED
  printf("Display: widest line of small text %d of 128 px: \"%s\"\n", oled.widest, oled.widestText.c_str());
  check(oled.widest <= 128, "no line of text runs off the display");
#if USE_FOOD_PROBE
  { const float was = foodF, wasPit = pitF; foodF = 888; pitF = 888; drawOled();
    printf("    with a food probe: \"%s\"\n", oled.shown.c_str());
    check(oled.shown.find("PIT") != std::string::npos && oled.shown.find("FOOD") != std::string::npos && oled.widest <= 128 && oled.bigs == 2 && oled.bigStart[0] == 68 && oled.bigEnd[0] <= 128
          && oled.bigStart[1] == 0 && oled.bigEnd[1] == 54 && oled.bigEnd[1] + 10 <= oled.bigStart[0], "pit and food both fit with three digits, with a gap between");
    foodF = was; pitF = wasPit; }
#endif
#endif

  if (csv) fclose(csv);
  printf("%s (%d failed)\n", failures ? "FAILED" : "ALL PASSED", failures);
  return failures ? 1 : 0;
}
