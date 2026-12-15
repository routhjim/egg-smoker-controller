#pragma once
#include "Arduino.h"
#include "Wire.h"
#define SSD1306_SWITCHCAPVCC 2
#define SSD1306_WHITE 1
// Records what was printed since the last clearDisplay(), so a test can read the screen.
struct Adafruit_SSD1306 : Print {
  std::string shown; uint8_t addr = 0;
  Adafruit_SSD1306(int, int, WireStub *, int) {}
  bool begin(int, uint8_t a) { addr = a; return true; }
  void clearDisplay() { printed.clear(); }
  void display() { shown = printed; }
  void setTextColor(int) {}
  void setTextSize(int) {}
  void setCursor(int, int) { printed += ' '; }
  void setRotation(int) {}
};
