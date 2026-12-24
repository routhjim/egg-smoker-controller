// Egg / kamado smoker temperature controller
// Boards (BOARD in config.h):
//   The custom board in pcb/ (ESP32-S3, two MAX31855 inputs, fan power switch). The default. Arduino IDE: "ESP32S3 Dev Module".
//   Alternative: Arthofer / Elecrow "WiFi Fancontroller" rev 3.x + SparkFun Qwiic MCP9600 reader. Arduino IDE: "ESP32S2 Dev Module".
// Arduino-ESP32 core 2.x or 3.x.
// Output:  a 12 V 4-pin PC fan. The damper is set by hand.
// UI:      web page over WiFi (http://egg.local or the "EggController" hotspot).
//
// Libraries: none beyond the ESP32 core.

#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>
#include <Preferences.h>
#include <Wire.h>
#include "config.h"
#include "control.h"
#include "web_ui.h"

#if USE_OLED
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
Adafruit_SSD1306 oled(128, 64, &Wire, -1);
bool oledOk = false;
#endif

// ----------------------------------------------------------------- state
EggControl  ctl;
FanPulser   pulser;
EggOutputs  out;
Preferences prefs;
WebServer   server(80);

float    pitF = NAN, foodF = NAN;
uint32_t lastPitOkMs = 0;
bool     pitEverOk = false, probeFault = true, overTemp = false;

bool  unitC = false;
float fanDutyNow = 0;
int   fanRpm = 0;
// 0 = fine, 1 = asked to run but not turning (unplugged or jammed), 2 = still turning when asked
// to stop (some fans idle at 0 % instead of stopping, and this board cannot cut their power)
uint8_t fanAlarm = 0;

String wifiSsid, wifiPass;
bool   apOn = false;
uint32_t bootMs = 0, lastWifiTryMs = 0;
bool   prefsDirty = false; uint32_t prefsDirtyMs = 0;
uint32_t restartAtMs = 0;

// 12 hours of history at one sample per 30 s
#define HIST_N         1440
#define HIST_PERIOD_S  30
#define HIST_NONE      INT16_MIN
struct Sample { int16_t pit10; int16_t food10; int16_t sp; uint8_t out; };
Sample   hist[HIST_N];
uint16_t histHead = 0, histCount = 0;

// ----------------------------------------------------------------- PWM (core 2.x and 3.x)
#define FAN_BITS   8

static void pwmAttach(int pin, int ch, uint32_t freq, uint8_t bits) {
#if ESP_ARDUINO_VERSION_MAJOR >= 3
  ledcAttachChannel(pin, freq, bits, ch);
#else
  ledcSetup(ch, freq, bits);
  ledcAttachPin(pin, ch);
#endif
}

static void pwmWrite(int pin, int ch, uint32_t duty) {
#if ESP_ARDUINO_VERSION_MAJOR >= 3
  (void)ch; ledcWrite(pin, duty);
#else
  (void)pin; ledcWrite(ch, duty);
#endif
}

// ----------------------------------------------------------------- thermocouple readers
bool     readerOk[2] = {false, false};     // pit, food: is there a chip answering?
#if TC_CHIP == TC_MAX31855
// One 32-bit frame, clocked out by hand. Returns degrees F, or NAN if the chip is missing or
// reports a fault: probe not connected, or shorted to ground or supply.
static float readTcF(int which) {
  const int cs = PIN_TC_CS[which];
  uint32_t v = 0;
  digitalWrite(cs, LOW);
  delayMicroseconds(20);
  for (int i = 0; i < 32; i++) {
    v = (v << 1) | (digitalRead(PIN_TC_SO) ? 1UL : 0UL);
    digitalWrite(PIN_TC_SCK, HIGH); delayMicroseconds(10);
    digitalWrite(PIN_TC_SCK, LOW);  delayMicroseconds(10);
  }
  digitalWrite(cs, HIGH);
  readerOk[which] = !(v == 0 || v == 0xFFFFFFFFUL);   // a data line stuck low or high: nothing there
  if (!readerOk[which]) return NAN;
  if (v & 0x00010007UL) return NAN;                   // fault flag, or one of its three reasons
  float c = (float)((int32_t)v >> 18) * 0.25f;        // top 14 bits, signed, quarter degrees C
  return c * 9.0f / 5.0f + 32.0f;
}
static void tcBegin() {
  pinMode(PIN_TC_SCK, OUTPUT); digitalWrite(PIN_TC_SCK, LOW);
  pinMode(PIN_TC_SO, INPUT);
  for (int i = 0; i < 2; i++) { pinMode(PIN_TC_CS[i], OUTPUT); digitalWrite(PIN_TC_CS[i], HIGH); }
}
static void tcRescan() {}
#else
// MCP9600 (or MCP9601) on the I2C bus. Up to two: the lower address is the pit probe,
// the higher one the food probe. A SparkFun Qwiic board answers at 0x60 as delivered.
uint8_t  tcAddr[2] = {0, 0};
uint32_t lastScanMs = 0;

static bool mcpRead(uint8_t addr, uint8_t reg, uint8_t *buf, uint8_t n) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  if (Wire.endTransmission() != 0) return false;
  if (Wire.requestFrom((int)addr, (int)n) != n) return false;
  for (uint8_t i = 0; i < n; i++) buf[i] = (uint8_t)Wire.read();
  return true;
}

static bool mcpWrite(uint8_t addr, uint8_t reg, uint8_t val) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  Wire.write(val);
  return Wire.endTransmission() == 0;
}

static void tcScan() {
  uint8_t found = 0;
  tcAddr[0] = tcAddr[1] = 0;
  for (uint8_t a = 0x60; a <= 0x67 && found < 2; a++) {
    uint8_t id[2] = {0, 0};
    mcpRead(a, 0x20, id, 2);                         // this chip tends to ignore the first request it gets
    if (!mcpRead(a, 0x20, id, 2)) continue;
    if (id[0] != 0x40 && id[0] != 0x41) continue;    // device ID: MCP9600 or MCP9601
    mcpWrite(a, 0x05, 0x02);                         // type K, light filtering
    mcpWrite(a, 0x06, 0x00);                         // 18-bit readings, always converting
    tcAddr[found++] = a;
  }
  readerOk[0] = tcAddr[0] != 0; readerOk[1] = tcAddr[1] != 0;
  lastScanMs = millis();
}

// Returns degrees F, or NAN if the reader does not answer or reports a bad input.
// An MCP9600 cannot tell that its probe is unplugged (the MCP9601 can): an open input usually
// reads as room temperature. The cold-pit stop in control.h is what covers that case.
static float readMcp9600F(uint8_t addr) {
  if (!addr) return NAN;
  uint8_t b[2], st;
  if (!mcpRead(addr, 0x00, b, 2)) return NAN;        // hot-junction temperature, 1/16 degC
  if (!mcpRead(addr, 0x04, &st, 1)) return NAN;
  if (st & 0x30) return NAN;                         // input out of range, or open / shorted (MCP9601)
  float c = (float)(int16_t)(((uint16_t)b[0] << 8) | b[1]) / 16.0f;
  if (c < -40.0f || c > 1100.0f) return NAN;
  return c * 9.0f / 5.0f + 32.0f;
}

static float readTcF(int which) { return readMcp9600F(tcAddr[which]); }
static void tcBegin() {
  Wire.begin(PIN_I2C_SDA, PIN_I2C_SCL);
  Wire.setClock(100000);
  tcScan();
}
static void tcRescan() { if (millis() - lastScanMs > 3000) tcScan(); }
#endif

static void readProbes() {
  uint32_t now = millis();
  if (!readerOk[0]) tcRescan();                          // reader plugged in late, or knocked out
  float r = readTcF(0);
  if (!isnan(r)) {
    // About a 3 s smoothing time; a kamado never changes fast enough for that to matter.
    pitF = isnan(pitF) ? r : pitF + 0.15f * (r - pitF);
    lastPitOkMs = now; pitEverOk = true; probeFault = false;
  } else if (!pitEverOk || now - lastPitOkMs > PROBE_FAULT_S * 1000UL) {
    probeFault = true; pitF = NAN;
    tcRescan();
  }
#if USE_FOOD_PROBE
  float f = readTcF(1);
  foodF = isnan(f) ? NAN : (isnan(foodF) ? f : foodF + 0.4f * (f - foodF));
#endif
}

// ----------------------------------------------------------------- fan
volatile uint32_t tachCount[4];
static void IRAM_ATTR tachIsr0() { tachCount[0] = tachCount[0] + 1; }
static void IRAM_ATTR tachIsr1() { tachCount[1] = tachCount[1] + 1; }
static void IRAM_ATTR tachIsr2() { tachCount[2] = tachCount[2] + 1; }
static void IRAM_ATTR tachIsr3() { tachCount[3] = tachCount[3] + 1; }
static void (*const tachIsr[4])() = {tachIsr0, tachIsr1, tachIsr2, tachIsr3};

static void fanWrite(float dutyPct) {
  dutyPct = clampf(dutyPct, 0, 100);
  const uint32_t full = (1UL << FAN_BITS) - 1;
  uint32_t d = (uint32_t)(dutyPct * full / 100.0f + 0.5f);
  if (FAN_PWM_INVERTED) d = full - d;
  for (int i = 0; i < FAN_PORTS; i++) pwmWrite(PIN_FAN_PWM[i], i, d);
  if (PIN_FAN_POWER >= 0) digitalWrite(PIN_FAN_POWER, dutyPct > 0 ? HIGH : LOW);
}

// Runs every 100 ms.
static void applyFan() {
  pulser.minOnS = 2.0f;                               // a PC fan takes a second or so to get going
  float duty = pulser.update(out.fanPct, ctl.cfg.fanMinPct, 0.1f);
  fanDutyNow = duty;
  fanWrite(duty);                                     // a 4-pin fan's own electronics handle the start-up
}

// Runs every second: fan speed from the tach pulses (two per turn), and whether the fan is
// doing what it was told.
static void fanWatch() {
  static uint8_t onS = 0, offS = 0;
  uint32_t best = 0;
  for (int i = 0; i < FAN_PORTS; i++) {
    noInterrupts(); uint32_t n = tachCount[i]; tachCount[i] = 0; interrupts();
    if (n > best) best = n;
  }
  fanRpm = (int)(best * 30);
  if (fanDutyNow > 0) { offS = 0; if (onS < 255) onS++; } else { onS = 0; if (offS < 255) offS++; }
  if (onS >= 6)       fanAlarm = fanRpm < 60 ? 1 : 0;
  else if (offS >= 10) fanAlarm = fanRpm > 120 ? 2 : (fanAlarm == 2 ? 0 : fanAlarm);
}

// ----------------------------------------------------------------- control tick (1 Hz)
static void controlTick(float dt) {
  overTemp = !isnan(pitF) && pitF > PIT_ALARM_F;
  if (overTemp) {
    out = ctl.mapOutput(0);
  } else if (ctl.mode == MODE_AUTO && probeFault) {
    out = ctl.mapOutput(0);                           // no reading, no fan
  } else {
    out = ctl.update(pitF, dt);
  }
}

static void histPush() {
  Sample &s = hist[histHead];
  s.pit10  = isnan(pitF)  ? HIST_NONE : (int16_t)lroundf(pitF * 10);
  s.food10 = isnan(foodF) ? HIST_NONE : (int16_t)lroundf(foodF * 10);
  s.sp     = ctl.mode == MODE_AUTO ? (int16_t)lroundf(ctl.cfg.setpointF) : HIST_NONE;
  s.out    = (uint8_t)lroundf(out.outputPct);
  histHead = (histHead + 1) % HIST_N;
  if (histCount < HIST_N) histCount++;
}

// ----------------------------------------------------------------- settings
static void loadPrefs() {
  prefs.begin("egg", false);
  EggConfig &c = ctl.cfg;
  c.setpointF  = prefs.getFloat("sp", c.setpointF);
  c.kp         = prefs.getFloat("kp", c.kp);
  c.ki         = prefs.getFloat("ki", c.ki);
  c.kd         = prefs.getFloat("kd", c.kd);
  c.fanMinPct  = prefs.getFloat("fmin", c.fanMinPct);
  c.fanMaxPct  = prefs.getFloat("fmax", c.fanMaxPct);
  c.lidDropPct = prefs.getFloat("lidPct", c.lidDropPct);
  c.lidHoldS   = prefs.getFloat("lidSec", c.lidHoldS);
  c.brakeS     = prefs.getFloat("brakeS", c.brakeS);
  c.leadF      = prefs.getFloat("leadF", c.leadF);
  c.fireWatchS = prefs.getFloat("fireS", c.fireWatchS);
  c.fireDropF  = prefs.getFloat("fireDrop", c.fireDropF);
  c.coldF      = prefs.getFloat("coldF", c.coldF);
  c.coldS      = prefs.getFloat("coldS", c.coldS);
  c.manualPct  = prefs.getFloat("manual", 0);
  unitC    = prefs.getBool("unitC", false);
  wifiSsid = prefs.getString("ssid", "");
  wifiPass = prefs.getString("pass", "");
  // Come back in the same mode after a power blip so a 14-hour cook survives one.
  ctl.mode = (EggMode)prefs.getUChar("mode", MODE_OFF);
  if (ctl.mode > MODE_MANUAL) ctl.mode = MODE_OFF;
}

static void savePrefs() {
  const EggConfig &c = ctl.cfg;
  prefs.putFloat("sp", c.setpointF);
  prefs.putFloat("kp", c.kp);
  prefs.putFloat("ki", c.ki);
  prefs.putFloat("kd", c.kd);
  prefs.putFloat("fmin", c.fanMinPct);
  prefs.putFloat("fmax", c.fanMaxPct);
  prefs.putFloat("lidPct", c.lidDropPct);
  prefs.putFloat("lidSec", c.lidHoldS);
  prefs.putFloat("brakeS", c.brakeS);
  prefs.putFloat("leadF", c.leadF);
  prefs.putFloat("fireS", c.fireWatchS);
  prefs.putFloat("fireDrop", c.fireDropF);
  prefs.putFloat("coldF", c.coldF);
  prefs.putFloat("coldS", c.coldS);
  prefs.putFloat("manual", c.manualPct);
  prefs.putBool("unitC", unitC);
  prefs.putUChar("mode", (uint8_t)ctl.mode);
}

static void markDirty() { prefsDirty = true; prefsDirtyMs = millis(); }

// ----------------------------------------------------------------- web
static String num(float v, int dec) { return isnan(v) ? String("null") : String(v, dec); }

static String jsonEscape(const String &s) {
  String o;
  for (size_t i = 0; i < s.length(); i++) {
    char ch = s[i];
    if (ch == '"' || ch == '\\') { o += '\\'; o += ch; }
    else if ((uint8_t)ch >= 0x20) o += ch;
  }
  return o;
}

static String statusJson() {
  const EggConfig &c = ctl.cfg;
  bool sta = WiFi.status() == WL_CONNECTED;
  String j;
  j.reserve(720);
  j += "{\"pit\":" + num(pitF, 1);
  j += ",\"food\":" + num(foodF, 1);
  j += ",\"hasFood\":" + String(USE_FOOD_PROBE ? "true" : "false");
  j += ",\"sp\":" + num(c.setpointF, 0);
  j += ",\"mode\":" + String((int)ctl.mode);
  j += ",\"manual\":" + num(c.manualPct, 0);
  j += ",\"out\":" + num(out.outputPct, 1);
  j += ",\"fan\":" + num(out.fanPct, 1);
  j += ",\"lid\":" + String(out.lidOpen ? "true" : "false");
  j += ",\"lidLeft\":" + num(ctl.lidSecondsLeft(), 0);
  j += ",\"fault\":" + String(probeFault ? "true" : "false");
  j += ",\"over\":" + String(overTemp ? "true" : "false");
  j += ",\"kp\":" + num(c.kp, 2);
  j += ",\"ki\":" + num(c.ki, 4);
  j += ",\"kd\":" + num(c.kd, 2);
  j += ",\"fmin\":" + num(c.fanMinPct, 0);
  j += ",\"fmax\":" + num(c.fanMaxPct, 0);
  j += ",\"rpm\":" + String(fanRpm);
  j += ",\"fanAlarm\":" + String((int)fanAlarm);
  j += ",\"cold\":" + String(out.cold ? "true" : "false");
  j += ",\"fire\":" + String((int)out.fire);
  j += ",\"brake\":" + String(out.braking ? "true" : "false");
  j += ",\"rate\":" + num(ctl.rateFPerMin(), 1);
  j += ",\"reader\":" + String(readerOk[0] ? "true" : "false");
  j += ",\"lidPct\":" + num(c.lidDropPct, 0);
  j += ",\"lidSec\":" + num(c.lidHoldS, 0);
  j += ",\"brakeMin\":" + num(c.brakeS / 60, 1);
  j += ",\"leadF\":" + num(c.leadF, 0);
  j += ",\"fireMin\":" + num(c.fireWatchS / 60, 0);
  j += ",\"fireDrop\":" + num(c.fireDropF, 0);
  j += ",\"coldF\":" + num(c.coldF, 0);
  j += ",\"coldMin\":" + num(c.coldS / 60, 0);
  j += ",\"advice\":" + String(ctl.damperAdvice());
  j += ",\"unitC\":" + String(unitC ? "true" : "false");
  j += ",\"ssid\":\"" + jsonEscape(wifiSsid) + "\"";
  j += ",\"ip\":\"" + (sta ? WiFi.localIP().toString() : String("")) + "\"";
  j += ",\"rssi\":" + String(sta ? WiFi.RSSI() : 0);
  j += ",\"ap\":" + String(apOn ? "true" : "false");
  j += ",\"apName\":\"" AP_SSID "\"";
  j += ",\"uptime\":" + String(millis() / 1000);
  j += "}";
  return j;
}

static bool argF(const char *name, float lo, float hi, float &dst) {
  if (!server.hasArg(name)) return false;
  String a = server.arg(name);
  if (!a.length()) return false;
  float v = a.toFloat();
  if (isnan(v)) return false;
  dst = clampf(v, lo, hi);
  return true;
}

static void handleSet() {
  EggConfig &c = ctl.cfg;
  float v;
  bool changed = false;
  if (argF("sp", SETPOINT_MIN_F, SETPOINT_MAX_F, v)) { ctl.setSetpoint(roundf(v)); changed = true; }
  if (argF("mode", 0, 2, v))        { ctl.setMode((EggMode)(int)v); changed = true; }
  if (argF("manual", 0, 100, v))    { c.manualPct = v; changed = true; }
  if (argF("kp", 0, 100, v))        { c.kp = v; changed = true; }
  if (argF("ki", 0, 10, v))         { c.ki = v; changed = true; }
  if (argF("kd", 0, 2000, v))        { c.kd = v; changed = true; }
  if (argF("fmin", 1, 100, v))      { c.fanMinPct = v; changed = true; }
  if (argF("fmax", 0, 100, v))      { c.fanMaxPct = v; changed = true; }
  if (argF("lidPct", 0, 50, v))     { c.lidDropPct = v; changed = true; }
  if (argF("lidSec", 0, 1800, v))   { c.lidHoldS = v; changed = true; }
  if (argF("brakeMin", 0, 20, v))   { c.brakeS = v * 60; changed = true; }
  if (argF("leadF", 0, 60, v))      { c.leadF = v; changed = true; }
  if (argF("fireMin", 1, 120, v))   { c.fireWatchS = v * 60; changed = true; }
  if (argF("fireDrop", 1, 200, v))  { c.fireDropF = v; changed = true; }
  if (argF("coldF", 0, 300, v))     { c.coldF = v; changed = true; }
  if (argF("coldMin", 1, 120, v))   { c.coldS = v * 60; changed = true; }
  if (argF("unitC", 0, 1, v))       { unitC = v >= 0.5f; changed = true; }
  if (changed) markDirty();
  controlTick(0);          // reflect the change in the reply straight away
  server.send(200, "application/json", statusJson());
}

static void handleHistory() {
  server.setContentLength(CONTENT_LENGTH_UNKNOWN);
  server.send(200, "application/json", "");
  const uint16_t n = histCount;
  const uint16_t start = (histHead + HIST_N - n) % HIST_N;
  String buf;
  buf.reserve(1300);
  buf = "{\"period\":" + String(HIST_PERIOD_S);
  // one array per field, oldest first
  const char *keys[] = { "t", "sp", "o", "f" };
  const int nKeys = USE_FOOD_PROBE ? 4 : 3;
  for (int k = 0; k < nKeys; k++) {
    buf += ",\""; buf += keys[k]; buf += "\":[";
    for (uint16_t i = 0; i < n; i++) {
      const Sample &s = hist[(start + i) % HIST_N];
      int val = k == 0 ? s.pit10 : k == 1 ? s.sp : k == 2 ? s.out : s.food10;
      if (i) buf += ',';
      if (k != 2 && val == HIST_NONE) buf += "null"; else buf += String(val);
      if (buf.length() > 1200) { server.sendContent(buf); buf = ""; }
    }
    buf += "]";
  }
  buf += "}";
  server.sendContent(buf);
  server.sendContent("");   // end of chunked reply
}

static void handleWifi() {
  if (!server.hasArg("ssid") || !server.arg("ssid").length()) { server.send(400, "application/json", "{\"ok\":false}"); return; }
  wifiSsid = server.arg("ssid");
  wifiPass = server.arg("pass");
  prefs.putString("ssid", wifiSsid);
  prefs.putString("pass", wifiPass);
  savePrefs();
  server.send(200, "application/json", "{\"ok\":true}");
  restartAtMs = millis() + 1500;
}

static void startAP() {
  WiFi.mode(wifiSsid.length() ? WIFI_AP_STA : WIFI_AP);
  WiFi.softAPConfig(IPAddress(AP_IP), IPAddress(AP_IP), IPAddress(255, 255, 255, 0));
  WiFi.softAP(AP_SSID, AP_PASSWORD);
  apOn = true;
}

static void wifiBegin() {
  // Say why a join failed: the reason number is the quickest way to tell a wrong password or a
  // mistyped network name from a weak signal.
  WiFi.onEvent([](WiFiEvent_t, WiFiEventInfo_t info) {
    Serial.printf("wifi: disconnected, reason %d\n", (int)info.wifi_sta_disconnected.reason);
  }, ARDUINO_EVENT_WIFI_STA_DISCONNECTED);
  WiFi.setHostname(HOSTNAME);
  if (wifiSsid.length()) {
    WiFi.mode(WIFI_STA);
    WiFi.setAutoReconnect(true);
    WiFi.begin(wifiSsid.c_str(), wifiPass.c_str());
    lastWifiTryMs = millis();
  } else {
    startAP();
  }
  MDNS.begin(HOSTNAME);
  MDNS.addService("http", "tcp", 80);
}

// Never blocks: the fire does not wait for the router.
static void wifiMaintain() {
  static uint8_t tick = 0;
  if ((++tick & 1) == 0) {                          // every 10 s, on the USB serial port
    if (!wifiSsid.length()) Serial.println("wifi: no home network saved, hotspot only");
    else Serial.printf("wifi: ssid=\"%s\" status=%d ip=%s rssi=%d hotspot=%s\n", wifiSsid.c_str(), (int)WiFi.status(),
                       WiFi.localIP().toString().c_str(), (int)WiFi.RSSI(), apOn ? "on" : "off");
  }
  if (!wifiSsid.length()) return;
  uint32_t now = millis();
  bool sta = WiFi.status() == WL_CONNECTED;
  // Mains powered: once joined, keep the radio awake so the page answers at once (ping 169 -> 32 ms on the bench).
  // Do this only after the join. Called before WiFi.mode()/begin() on core 3.3.12, the board reported
  // "connected" with an address but answered nothing.
  static bool awake = false;
  if (sta && !awake) { WiFi.setSleep(false); awake = true; } else if (!sta) awake = false;
  if (sta && apOn && WiFi.softAPgetStationNum() == 0) {
    WiFi.softAPdisconnect(true); WiFi.mode(WIFI_STA); apOn = false;
  } else if (!sta && !apOn && now - lastWifiTryMs > 20000) {
    startAP();                                     // home network unreachable: raise the hotspot
  } else if (!sta && apOn && now - lastWifiTryMs > 60000 && WiFi.softAPgetStationNum() == 0) {
    WiFi.begin(wifiSsid.c_str(), wifiPass.c_str()); // keep trying in the background
    lastWifiTryMs = now;
  }
}

// ----------------------------------------------------------------- USB serial commands
// One command, for when the web form will not do: a line "ssid=<network name>" saves that name
// (keeping the stored password) and restarts. Phones like to capitalise or "correct" a name.
static void serialPoll() {
  static String line;
  while (Serial.available()) {
    char ch = (char)Serial.read();
    if (ch != '\n' && ch != '\r') { if (line.length() < 80) line += ch; continue; }
    if (strncmp(line.c_str(), "ssid=", 5) == 0 && line.length() > 5) {
      wifiSsid = String(line.c_str() + 5);
      prefs.putString("ssid", wifiSsid);
      Serial.printf("wifi: network name set to \"%s\", restarting\n", wifiSsid.c_str());
      restartAtMs = millis() + 500;
    }
    line = String();
  }
}

// ----------------------------------------------------------------- display
#if USE_OLED
static void drawOled() {
  if (!oledOk) return;
  auto shown = [](float f) { return unitC ? (f - 32.0f) * 5.0f / 9.0f : f; };
  oled.clearDisplay();
  oled.setTextColor(SSD1306_WHITE);
  oled.setTextSize(4);
  oled.setCursor(0, 0);
  if (isnan(pitF)) oled.print("---"); else oled.print((int)lroundf(shown(pitF)));
  oled.setTextSize(2);
  oled.print(unitC ? "C" : "F");
  oled.setTextSize(1);
  oled.setCursor(0, 36);
  if (overTemp) oled.print("OVER TEMP - FAN OFF");
  else if (out.cold) oled.print("PIT COLD - FAN OFF");
  else if (probeFault && ctl.mode == MODE_AUTO) oled.print("PROBE FAULT");
  else if (out.lidOpen) { oled.print("LID OPEN "); oled.print((int)ctl.lidSecondsLeft()); oled.print("s"); }
  else if (ctl.mode == MODE_AUTO && out.fire == FIRE_DYING) oled.print("FIRE DYING? FAN ON");
  else if (ctl.mode == MODE_AUTO && out.fire == FIRE_WEAK) oled.print("FIRE WEAK - FAN ON");
  else if (ctl.mode == MODE_AUTO) { oled.print(out.braking ? "EASING" : "AUTO"); oled.print("  set "); oled.print((int)lroundf(shown(ctl.cfg.setpointF))); }
  else if (ctl.mode == MODE_MANUAL) oled.print("MANUAL");
  else oled.print("OFF");
  oled.setCursor(0, 46);
  oled.print("fan "); oled.print((int)lroundf(out.fanPct)); oled.print("%  "); oled.print(fanRpm); oled.print(" rpm");
  oled.setCursor(0, 56);
#if USE_FOOD_PROBE
  if (!isnan(foodF)) { oled.print("food "); oled.print((int)lroundf(shown(foodF))); oled.print("  "); }
#endif
  if (WiFi.status() == WL_CONNECTED) oled.print(WiFi.localIP());
  else if (apOn) { oled.print("AP "); oled.print(WiFi.softAPIP()); }
  else oled.print("WiFi...");
  oled.display();
}
#endif

// ----------------------------------------------------------------- setup / loop
void setup() {
  // Fan to a known state before anything else. On a board without a fan power switch the PWM
  // lines float until this runs, and a 4-pin fan with nothing driving its PWM pin runs at full speed.
  if (PIN_FAN_POWER >= 0) { pinMode(PIN_FAN_POWER, OUTPUT); digitalWrite(PIN_FAN_POWER, LOW); }
  for (int i = 0; i < FAN_PORTS; i++) pwmAttach(PIN_FAN_PWM[i], i, FAN_PWM_HZ, FAN_BITS);
  fanWrite(0);

  Serial.begin(115200);
  enableLoopWDT();          // a hung loop restarts the board instead of leaving the fan as it was

#ifdef PIN_LED
  pinMode(PIN_LED, OUTPUT);
#endif
  for (int i = 0; i < FAN_PORTS; i++) {
    pinMode(PIN_FAN_TACH[i], INPUT_PULLUP);
    attachInterrupt(digitalPinToInterrupt(PIN_FAN_TACH[i]), tachIsr[i], FALLING);
  }
  tcBegin();
#if USE_OLED
#if TC_CHIP != TC_MCP9600
  Wire.begin(PIN_I2C_SDA, PIN_I2C_SCL);       // (the I2C thermocouple reader has already started the bus)
#endif
  uint8_t oledAddr = OLED_ADDR;
  for (uint8_t a = 0x3C; !oledAddr && a <= 0x3D; a++) {       // not told which: see which of the two usual addresses answers
    Wire.beginTransmission(a);
    if (Wire.endTransmission() == 0) oledAddr = a;
  }
  oledOk = oledAddr && oled.begin(SSD1306_SWITCHCAPVCC, oledAddr);
  if (oledOk) { oled.setRotation(OLED_FLIP ? 2 : 0); oled.clearDisplay(); oled.display(); }
#endif

  loadPrefs();
  ctl.reset();

  wifiBegin();
  server.on("/", HTTP_GET, []() { server.send_P(200, "text/html", INDEX_HTML); });
  server.on("/api/status", HTTP_GET, []() { server.send(200, "application/json", statusJson()); });
  server.on("/api/history", HTTP_GET, handleHistory);
  server.on("/api/set", HTTP_POST, handleSet);
  server.on("/api/wifi", HTTP_POST, handleWifi);
  server.onNotFound([]() { server.send(404, "text/plain", "not found"); });
  server.begin();

  bootMs = millis();
  Serial.println("egg controller up");
}

void loop() {
  static uint32_t tProbe = 0, tCtl = 0, tFan = 0, tHist = 0, tWifi = 0;
  uint32_t now = millis();

  server.handleClient();
  serialPoll();

  if (now - tProbe >= 500)  { tProbe = now; readProbes(); }
  if (now - tCtl >= 1000)   {
    float dt = (now - tCtl) / 1000.0f; tCtl = now; controlTick(dt > 5 ? 1 : dt); fanWatch();
#if USE_OLED
    drawOled();
#endif
  }
  if (now - tFan >= 100)    { tFan = now; applyFan(); }
  if (now - tHist >= HIST_PERIOD_S * 1000UL) { tHist = now; histPush(); }
  if (now - tWifi >= 5000)  { tWifi = now; wifiMaintain(); }

#ifdef PIN_LED
  // Status light: steady in Auto or Manual, a slow wink in Off, fast blinking on a fault.
  const bool fault = overTemp || out.cold || (probeFault && ctl.mode == MODE_AUTO);
  digitalWrite(PIN_LED, fault ? (now / 150) % 2 : ctl.mode == MODE_OFF ? (now % 3000) < 100 : HIGH);
#endif

  if (prefsDirty && now - prefsDirtyMs > 3000) { savePrefs(); prefsDirty = false; }
  if (restartAtMs && now > restartAtMs) { fanWrite(0); ESP.restart(); }
  delay(2);
}
