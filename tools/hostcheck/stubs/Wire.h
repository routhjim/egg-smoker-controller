#pragma once
#include "Arduino.h"
// I2C master stand-in. The simulated devices live in firmware_sim.cpp: a write sets the
// register pointer (and may write a value), a read returns bytes from that register.
bool simI2cWrite(uint8_t addr, const std::vector<uint8_t> &bytes);            // false = no answer
bool simI2cRead(uint8_t addr, uint8_t n, std::vector<uint8_t> &bytes);
struct WireStub {
  uint8_t addr = 0; std::vector<uint8_t> tx, rx; size_t rxPos = 0;
  void begin(int, int) {}
  void setClock(uint32_t) {}
  void beginTransmission(uint8_t a) { addr = a; tx.clear(); }
  size_t write(uint8_t b) { tx.push_back(b); return 1; }
  uint8_t endTransmission() { return simI2cWrite(addr, tx) ? 0 : 2; }
  uint8_t requestFrom(int a, int n) { rx.clear(); rxPos = 0; return simI2cRead((uint8_t)a, (uint8_t)n, rx) ? (uint8_t)rx.size() : 0; }
  int available() { return (int)(rx.size() - rxPos); }
  int read() { return rxPos < rx.size() ? rx[rxPos++] : -1; }
};
extern WireStub Wire;
