#pragma once
#include "Arduino.h"
enum { WIFI_STA = 1, WIFI_AP = 2, WIFI_AP_STA = 3 };
enum { WL_CONNECTED = 3, WL_DISCONNECTED = 6 };
enum { ARDUINO_EVENT_WIFI_STA_DISCONNECTED = 5 };
typedef int WiFiEvent_t;
struct WiFiEventInfo_t { struct { int reason; } wifi_sta_disconnected; };
struct IPAddress : Printable {
  int o[4] = {0, 0, 0, 0};
  IPAddress() {}
  IPAddress(int a, int b, int c, int d) { o[0] = a; o[1] = b; o[2] = c; o[3] = d; }
  std::string text() const override { return std::to_string(o[0]) + "." + std::to_string(o[1]) + "." + std::to_string(o[2]) + "." + std::to_string(o[3]); }
  String toString() const { return String(text()); }
};
struct WiFiStub {
  int  modeNow = 0; bool connected = false; int begins = 0; bool ap = false;
  int  sleepOffCalls = 0; bool sleepOffBeforeJoin = false;
  IPAddress apIp = IPAddress(192, 168, 4, 1);        // what a real ESP32 uses until told otherwise
  std::function<void(WiFiEvent_t, WiFiEventInfo_t)> onDisconnect;
  void setHostname(const char *) {}
  void mode(int m) { modeNow = m; }
  void setAutoReconnect(bool) {}
  bool setSleep(bool on) { if (!on) { sleepOffCalls++; if (!connected) sleepOffBeforeJoin = true; } return true; }
  void begin(const char *, const char *) { begins++; }
  int  status() { return connected ? WL_CONNECTED : WL_DISCONNECTED; }
  IPAddress localIP() { return connected ? IPAddress(10, 0, 0, 42) : IPAddress(); }
  IPAddress softAPIP() { return apIp; }
  int  RSSI() { return -60; }
  bool softAPConfig(IPAddress ip, IPAddress, IPAddress) { apIp = ip; return true; }
  bool softAP(const char *, const char *) { ap = true; return true; }
  bool softAPdisconnect(bool) { ap = false; return true; }
  int  softAPgetStationNum() { return 0; }
  void onEvent(std::function<void(WiFiEvent_t, WiFiEventInfo_t)> fn, int) { onDisconnect = fn; }
};
extern WiFiStub WiFi;
