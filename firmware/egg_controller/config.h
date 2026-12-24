// Build-time settings. Everything you tune during a cook (target, slope rule, fan limits, WiFi)
// is set from the web page and saved on the board instead.
#pragma once

// ---- which board ----
#define BOARD_FANCONTROLLER 1   // the plug-together alternative: Arthofer / Elecrow "WiFi Fancontroller" rev 3.x
                                // + SparkFun Qwiic MCP9600 reader (docs/plug-together.md)
#define BOARD_EGGBOARD      2   // the custom board in pcb/ (EGG r1). This is the default.
#ifndef BOARD
#define BOARD BOARD_EGGBOARD
#endif

#define TC_MCP9600  1           // thermocouple reader on I2C
#define TC_MAX31855 2           // thermocouple reader on SPI; can tell when its probe is unplugged

#if BOARD == BOARD_FANCONTROLLER
// Pin numbers are from the maker's published schematic and ESPHome configuration.
// Arduino IDE board: "ESP32S2 Dev Module".
#define TC_CHIP         TC_MCP9600
#define PIN_I2C_SDA     33   // Qwiic socket: the thermocouple reader plugs in here
#define PIN_I2C_SCL     34
// The fan may be plugged into any of the four headers: all four are driven alike and
// whichever one reports a speed is the one that is read.
#define FAN_PORTS        4
static const int8_t PIN_FAN_PWM[FAN_PORTS]  = {12, 13, 14, 15};
static const int8_t PIN_FAN_TACH[FAN_PORTS] = {16, 17, 18, 21};
#define PIN_FAN_POWER   -1   // no switch in the fan's supply: it is stopped by asking for 0 % on its PWM pin
#define FAN_PWM_INVERTED 0
#ifndef USE_FOOD_PROBE
#define USE_FOOD_PROBE   0   // 1 = a second reader, at a higher I2C address, for the meat
#endif

#elif BOARD == BOARD_EGGBOARD
// Pin numbers are those in pcb/circuit.py. Arduino IDE board: "ESP32S3 Dev Module",
// USB CDC On Boot: Enabled, Flash Size: 8MB.
#define TC_CHIP         TC_MAX31855
#define PIN_TC_SCK      12
#define PIN_TC_SO       13
static const int8_t PIN_TC_CS[2] = {10, 11};   // PIT, FOOD
#define PIN_I2C_SDA      8   // Qwiic socket, free for a display
#define PIN_I2C_SCL      9
#define FAN_PORTS        1
static const int8_t PIN_FAN_PWM[FAN_PORTS]  = {5};
static const int8_t PIN_FAN_TACH[FAN_PORTS] = {6};
#define PIN_FAN_POWER    4   // high = fan powered. Pulled low on the board, so the fan is off until the firmware says otherwise.
#define FAN_PWM_INVERTED 1   // the speed signal goes through a transistor that turns it upside down
#define PIN_SERVO        7   // spare header for a damper servo; not used by this firmware
#define PIN_LED          2
#ifndef USE_FOOD_PROBE
#define USE_FOOD_PROBE   1   // the FOOD input; reads as "no probe" when nothing is connected
#endif
#else
#error "Unknown BOARD"
#endif

#define FAN_PWM_HZ       25000   // what 4-pin PC fans expect

// ---- optional display ----
#ifndef USE_OLED
#define USE_OLED         0   // 1 = a 128x64 SSD1306 OLED on the Qwiic / I2C socket (Adafruit product 326, STEMMA QT).
                             // Needs the "Adafruit SSD1306" and "Adafruit GFX Library" libraries.
#endif
#define OLED_ADDR        0      // 0 = find it. Or name it: 0x3C (most four-pin modules) or 0x3D (Adafruit's and SparkFun's plug-in ones).
#define OLED_FLIP        0      // 1 turns the picture upside down, if that is how yours ends up mounted

// ---- limits ----
#define SETPOINT_MIN_F   100.0f
#define SETPOINT_MAX_F   450.0f  // printed parts at the vent: keep this a low-and-slow tool
#define PIT_ALARM_F      550.0f  // above this the fan is stopped regardless of mode
#define PROBE_FAULT_S    5       // seconds without a reading before the fan is stopped
// A struggling fire never stops the fan: see the fire watch in control.h (EggControl). The fan
// is stopped only if the pit READS under 140 F after 10 minutes of hard fan, which is a probe
// outside the grill or a fire that is out, and it restarts by itself once the reading rises.

// ---- network ----
#define HOSTNAME         "egg"           // http://egg.local once it is on your WiFi
#define AP_SSID          "EggController" // hotspot it raises when it cannot join a network
// The hotspot's own address. Deliberately not the usual 192.168.4.1: some home routers (eero, for
// one) sit at that exact address, and a phone then opens the router instead of the controller.
#define AP_IP            192, 168, 71, 1
#define AP_PASSWORD      "lowandslow"    // change this; 8 characters minimum
