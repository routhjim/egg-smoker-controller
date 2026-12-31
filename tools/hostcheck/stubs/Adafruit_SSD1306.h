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
  using Print::print;
  void print(const String &t) { printed += t.c_str(); }
  int size = 1, x = 0, widest = 0; size_t mark = 0; std::string widestText;   // how far right small text has reached, in pixels of 128
  int bigStart[4] = {}, bigEnd[4] = {}, bigs = 0;                             // the size 3 numbers on the screen, left and right edges
  void measure() {
    int w = x + 6 * (int)(printed.size() - mark);
    if (size == 3 && printed.size() > mark && bigs < 4) { bigStart[bigs] = x; bigEnd[bigs++] = x + 18 * (int)(printed.size() - mark); mark = printed.size(); }
    if (size == 1 && printed.size() > mark && w > widest) { widest = w; widestText = printed.substr(mark); }
  }
  void clearDisplay() { printed.clear(); mark = 0; x = 0; size = 1; bigs = 0; }
  void display() { measure(); shown = printed; }
  void setTextColor(int) {}
  void setTextSize(int n) { measure(); size = n; mark = printed.size(); }
  void setCursor(int cx, int) { measure(); printed += ' '; x = cx; mark = printed.size(); }
  void setRotation(int) {}
};
