// Desktop stand-in for the Arduino-ESP32 API, just enough to compile and run the sketch
// against a simulated smoker. Not for the board.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <map>
#include <string>
#include <vector>

#ifndef ESP_ARDUINO_VERSION_MAJOR
#define ESP_ARDUINO_VERSION_MAJOR 3
#endif
#define PROGMEM
#define HIGH 1
#define LOW 0
#define INPUT 1
#define OUTPUT 2
#define INPUT_PULLUP 5
#define FALLING 2
#define IRAM_ATTR
#define digitalPinToInterrupt(p) (p)
inline void noInterrupts() {}
inline void interrupts() {}
inline void enableLoopWDT() {}
void attachInterrupt(int pin, void (*isr)(), int mode);

class String {
 public:
  std::string s;
  String() {}
  String(const char *c) : s(c ? c : "") {}
  String(const std::string &c) : s(c) {}
  String(char c) : s(1, c) {}
  String(int v) : s(std::to_string(v)) {}
  String(unsigned v) : s(std::to_string(v)) {}
  String(long v) : s(std::to_string(v)) {}
  String(unsigned long v) : s(std::to_string(v)) {}
  String(float v, unsigned dec = 2) { char b[48]; snprintf(b, sizeof b, "%.*f", (int)dec, (double)v); s = b; }
  String(double v, unsigned dec = 2) { char b[48]; snprintf(b, sizeof b, "%.*f", (int)dec, v); s = b; }
  size_t length() const { return s.size(); }
  const char *c_str() const { return s.c_str(); }
  void reserve(size_t n) { s.reserve(n); }
  float toFloat() const { return (float)atof(s.c_str()); }
  char operator[](size_t i) const { return s[i]; }
  String &operator+=(const String &o) { s += o.s; return *this; }
  String &operator+=(const char *o) { s += o; return *this; }
  String &operator+=(char o) { s += o; return *this; }
};
inline String operator+(const String &a, const String &b) { return String(a.s + b.s); }
inline String operator+(const String &a, const char *b) { return String(a.s + b); }
inline String operator+(const char *a, const String &b) { return String(std::string(a) + b.s); }

class Printable { public: virtual ~Printable() {} virtual std::string text() const = 0; };
class Print {
 public:
  std::string printed;
  void print(const char *c) { printed += c; }
  void print(int v) { printed += std::to_string(v); }
  void print(const Printable &p) { printed += p.text(); }
  void println(const char *c) { printed += c; printed += '\n'; }
};
struct SerialStub : Print {
  std::string in; size_t inPos = 0;                  // what a test "types" over USB
  void begin(long) {}
  int available() { return (int)(in.size() - inPos); }
  int read() { return inPos < in.size() ? (unsigned char)in[inPos++] : -1; }
  void printf(const char *fmt, ...) __attribute__((format(printf, 2, 3))) {
    char b[256]; va_list ap; va_start(ap, fmt); vsnprintf(b, sizeof b, fmt, ap); va_end(ap); printed += b;
  }
};
extern SerialStub Serial;

struct EspStub { bool restarted = false; void restart() { restarted = true; } };
extern EspStub ESP;

// ---- simulated time and pins (implemented in firmware_sim.cpp) ----
uint32_t millis();
void delay(uint32_t ms);
void delayMicroseconds(uint32_t us);
void pinMode(int pin, int mode);
void digitalWrite(int pin, int level);
int  digitalRead(int pin);

#if ESP_ARDUINO_VERSION_MAJOR >= 3
bool ledcAttachChannel(uint8_t pin, uint32_t freq, uint8_t bits, int8_t channel);
bool ledcWrite(uint8_t pin, uint32_t duty);
#else
uint32_t ledcSetup(uint8_t channel, uint32_t freq, uint8_t bits);
void ledcAttachPin(uint8_t pin, uint8_t channel);
void ledcWrite(uint8_t channel, uint32_t duty);
#endif
