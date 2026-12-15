#pragma once
#include "Arduino.h"
// Backed by one process-wide map so a simulated reboot keeps its settings.
extern std::map<std::string, std::string> g_nvs;
class Preferences {
  template <class T> T get(const char *k, T d) { auto i = g_nvs.find(k); return i == g_nvs.end() ? d : (T)atof(i->second.c_str()); }
 public:
  bool begin(const char *, bool) { return true; }
  float getFloat(const char *k, float d) { return get<float>(k, d); }
  int getInt(const char *k, int d) { return get<int>(k, d); }
  bool getBool(const char *k, bool d) { return get<int>(k, d) != 0; }
  uint8_t getUChar(const char *k, uint8_t d) { return get<uint8_t>(k, d); }
  String getString(const char *k, const char *d) { auto i = g_nvs.find(k); return String(i == g_nvs.end() ? std::string(d) : i->second); }
  void putFloat(const char *k, float v) { g_nvs[k] = std::to_string(v); }
  void putInt(const char *k, int v) { g_nvs[k] = std::to_string(v); }
  void putBool(const char *k, bool v) { g_nvs[k] = v ? "1" : "0"; }
  void putUChar(const char *k, uint8_t v) { g_nvs[k] = std::to_string((int)v); }
  void putString(const char *k, const String &v) { g_nvs[k] = v.s; }
};
