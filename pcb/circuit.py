"""The custom controller board, as data: every part, where it sits, and what each pin connects to.
This file is the single source for the schematic, the board layout and the order files
(see build.py). Pins are named as in KiCad's own symbol libraries, so pin numbers come from
those libraries rather than from memory.

Coordinates are millimetres from the board's top-left corner, y downwards; rot in degrees."""

BOARD_W, BOARD_H = 80.0, 58.0
HOLES = [(3.5, 3.5), (76.5, 3.5), (3.5, 54.5), (76.5, 54.5)]      # M3

NC = None   # pin deliberately left unconnected

R, C = "Device:R", "Device:C"
R0603, C0603 = "Resistor_SMD:R_0603_1608Metric", "Capacitor_SMD:C_0603_1608Metric"
C0805, C1206 = "Capacitor_SMD:C_0805_2012Metric", "Capacitor_SMD:C_1206_3216Metric"
SOT23 = "Package_TO_SOT_SMD:SOT-23"

def two(a, b):
    return {"1": a, "2": b}

# ref: (symbol, footprint, value, manufacturer part, LCSC number or "", x, y, rot, {pin: net})
PARTS = {
    # ---------------- 12 V in ----------------
    "J1": ("Connector:Barrel_Jack_Switch", "Connector_BarrelJack:BarrelJack_Horizontal", "12V 5.5x2.1",
           "DC-005 (5.5 x 2.1 mm)", "C16214", 13.6, 39.0, 0, {"1": "VIN", "2": "GND", "3": "GND"}),
    "F1": ("Device:Polyfuse", "Fuse:Fuse_1812_4532Metric", "1.1A", "SMD1812P110TF/24 (1812 PTC, 1.1 A hold, 24 V)", "C20999",
           19.5, 33.0, 90, two("VIN_F", "VIN")),
    "D1": ("Device:D_Schottky", "Diode_SMD:D_SMA", "SS34", "SS34", "C8678", 24.5, 33.5, 90, {"K": "+12V", "A": "VIN_F"}),
    "D2": ("Device:D_Zener", "Diode_SMD:D_SMA", "SMAJ15A", "SMAJ15A (one-directional)", "C113958", 21.5, 44.5, 90, {"K": "+12V", "A": "GND"}),
    "C1": (C, C1206, "10u 25V", "1206 X5R/X7R 10 uF 25 V or more", "C13585", 25.5, 44.0, 90, two("+12V", "GND")),
    # ---------------- 12 V -> 5 V ----------------
    "U1": ("Regulator_Switching:TPS54202DDC", "Package_TO_SOT_SMD:SOT-23-6", "TPS54202", "TPS54202DDCR", "C191884",
           24.0, 50.5, 0, {"GND": "GND", "SW": "SW", "VIN": "+12V", "FB": "FB", "EN": NC, "BOOT": "BOOT"}),
    "C2": (C, C1206, "10u 25V", "1206 X5R/X7R 10 uF 25 V or more", "C13585", 19.5, 51.0, 90, two("+12V", "GND")),
    "C3": (C, C0603, "100n", "0603 X7R 100 nF 50 V", "C14663", 24.0, 54.5, 0, two("BOOT", "SW")),
    "L1": ("Device:L", "Inductor_SMD:L_Sunlord_SWPA5040S", "10uH", "SWPA5040S100MT (10 uH, 2.1 A)", "C84608", 12.5, 51.5, 0, two("+5V_BUCK", "SW")),
    "C4": (C, C0805, "22u", "0805 X5R 22 uF 10 V or more", "C45783", 5.5, 49.0, 90, two("+5V_BUCK", "GND")),
    "C5": (C, C0805, "22u", "0805 X5R 22 uF 10 V or more", "C45783", 8.0, 49.0, 90, two("+5V_BUCK", "GND")),
    "R1": (R, R0603, "100k", "0603 1 %", "C25803", 28.5, 53.5, 90, two("+5V_BUCK", "FB")),
    "R2": (R, R0603, "13k", "0603 1 %", "C22797", 28.5, 49.5, 90, two("FB", "GND")),
    # ---------------- 5 V rail (from the buck or from USB) and 3.3 V ----------------
    "D3": ("Device:D_Schottky", "Diode_SMD:D_SOD-123", "B5819W", "B5819W", "C8598", 4.5, 31.0, 90, {"K": "+5V", "A": "+5V_BUCK"}),
    "D4": ("Device:D_Schottky", "Diode_SMD:D_SOD-123", "B5819W", "B5819W", "C8598", 10.5, 26.5, 0, {"K": "+5V", "A": "VBUS"}),
    # Same pins and package as the common AMS1117, but made for ceramic capacitors and needing only
    # about 0.35 V of headroom, so the board also runs properly from USB alone.
    "U2": ("Regulator_Linear:AMS1117-3.3", "Package_TO_SOT_SMD:SOT-223-3_TabPin2", "LDL1117S33R", "LDL1117S33R", "C435835",
           22.5, 25.0, 0, {"GND": "GND", "VO": "+3V3", "VI": "+5V"}),
    "C6": (C, C0805, "10u", "0805 X5R 10 uF 16 V or more", "C15850", 16.0, 27.5, 90, two("+5V", "GND")),
    "C7": (C, C0805, "10u", "0805 X5R 10 uF 16 V or more", "C15850", 29.25, 28.5, 0, two("+3V3", "GND")),
    # ---------------- controller ----------------
    "U3": ("RF_Module:ESP32-S3-WROOM-1", "RF_Module:ESP32-S3-WROOM-1", "ESP32-S3-WROOM-1-N8", "ESP32-S3-WROOM-1-N8", "C2913198",
           40.0, 12.75, 0, {
               "GND": "GND", "3V3": "+3V3", "EN": "EN", "IO0": "BOOT0",
               "IO19": "USB_DM", "IO20": "USB_DP",
               "IO4": "FAN_PWR", "IO5": "FAN_PWM", "IO6": "FAN_TACH", "IO7": "SERVO",
               "IO8": "SDA", "IO9": "SCL",
               "IO10": "TC1_CS", "IO11": "TC2_CS", "IO12": "TC_SCK", "IO13": "TC_SO",
               "IO2": "LED",
               "IO1": NC, "IO3": NC, "IO14": NC, "IO15": NC, "IO16": NC, "IO17": NC, "IO18": NC, "IO21": NC,
               "IO35": NC, "IO36": NC, "IO37": NC, "IO38": NC, "IO39": NC, "IO40": NC, "IO41": NC, "IO42": NC,
               "IO45": NC, "IO46": NC, "IO47": NC, "IO48": NC, "RXD0": NC, "TXD0": NC}),
    "C8": (C, C0805, "10u", "0805 X5R 10 uF 16 V or more", "C15850", 27.5, 8.5, 90, two("+3V3", "GND")),
    "C9": (C, C0603, "100n", "0603 X7R 100 nF 50 V", "C14663", 25.0, 8.5, 90, two("+3V3", "GND")),
    "R3": (R, R0603, "10k", "0603 1 %", "C25804", 27.5, 12.5, 90, two("+3V3", "EN")),
    "C10": (C, C0603, "1u", "0603 X5R 1 uF 16 V or more", "C15849", 25.0, 12.5, 90, two("EN", "GND")),
    "SW1": ("Switch:SW_Push", "Button_Switch_SMD:SW_Push_1P1T_XKB_TS-1187A", "RESET", "TS-1187A-B-A-B", "C318884",
            23.0, 17.25, 0, two("EN", "GND")),
    "SW2": ("Switch:SW_Push", "Button_Switch_SMD:SW_Push_1P1T_XKB_TS-1187A", "BOOT", "TS-1187A-B-A-B", "C318884",
            55.5, 24.0, 0, two("BOOT0", "GND")),
    "R6": (R, R0603, "1k", "0603 1 %", "C21190", 53.0, 10.0, 0, two("LED", "LED_A")),
    "LED1": ("Device:LED", "LED_SMD:LED_0603_1608Metric", "red", "KT-0603R (0603 red LED)", "C2286", 57.0, 10.0, 180, {"K": "GND", "A": "LED_A"}),
    # ---------------- USB-C (loading firmware, and power on the bench) ----------------
    "J2": ("Connector:USB_C_Receptacle_USB2.0_16P", "Connector_USB:USB_C_Receptacle_HRO_TYPE-C-31-M-12", "USB-C", "TYPE-C-31-M-12", "C165948",
           3.7, 17.0, 270, {"GND": "GND", "VBUS": "VBUS", "CC1": "CC1", "CC2": "CC2", "D+": "USB_DP", "D-": "USB_DM",
                            "SBU1": NC, "SBU2": NC, "SHIELD": "GND"}),
    "R4": (R, R0603, "5.1k", "0603 1 %", "C23186", 11.0, 11.0, 0, two("CC1", "GND")),
    "R5": (R, R0603, "5.1k", "0603 1 %", "C23186", 11.0, 23.0, 0, two("CC2", "GND")),
    "U4": ("Power_Protection:USBLC6-2SC6", "Package_TO_SOT_SMD:SOT-23-6", "USBLC6-2SC6", "USBLC6-2SC6", "C7519",
           15.5, 17.0, 0, {"I/O1": "USB_DM", "I/O2": "USB_DP", "GND": "GND", "VBUS": "VBUS"}),
    # ---------------- fan: power switch, speed signal, tach ----------------
    "J3": ("Connector_Generic:Conn_01x04", "Connector:FanPinHeader_1x04_P2.54mm_Vertical", "FAN", "Molex 47053-1000", "C240840",
           36.0, 53.5, 0, {"1": "GND", "2": "+12V_FAN", "3": "TACH_HDR", "4": "PWM_HDR"}),
    "Q1": ("Transistor_FET:AO3401A", SOT23, "AO3401A", "AO3401A", "C15127", 33.0, 41.5, 90, {"G": "FAN_GATE", "S": "+12V", "D": "+12V_FAN"}),
    "R8": (R, R0603, "10k", "0603 1 %", "C25804", 29.5, 39.0, 0, two("+12V", "FAN_GATE")),
    "R9": (R, R0603, "10k", "0603 1 %", "C25804", 33.0, 36.5, 0, two("FAN_GATE", "FAN_GATE_LO")),
    "Q2": ("Transistor_FET:2N7002", SOT23, "2N7002", "2N7002", "C8545", 33.0, 32.5, 270, {"G": "FAN_PWR", "S": "GND", "D": "FAN_GATE_LO"}),
    "R10": (R, R0603, "100k", "0603 1 %", "C25803", 29.0, 32.5, 90, two("FAN_PWR", "GND")),
    "D5": ("Device:D_Schottky", "Diode_SMD:D_SOD-123", "B5819W", "B5819W", "C8598", 34.5, 46.5, 0, {"K": "+12V_FAN", "A": "GND"}),
    "C11": (C, C0603, "100n", "0603 X7R 100 nF 50 V", "C14663", 39.5, 46.5, 0, two("+12V_FAN", "GND")),
    "Q3": ("Transistor_FET:2N7002", SOT23, "2N7002", "2N7002", "C8545", 47.5, 46.0, 90, {"G": "FAN_PWM", "S": "GND", "D": "PWM_OD"}),
    "R11": (R, R0603, "100k", "0603 1 %", "C25803", 47.5, 42.0, 0, two("FAN_PWM", "GND")),
    "R12": (R, R0603, "100R", "0603 1 %", "C22775", 46.5, 50.5, 90, two("PWM_OD", "PWM_HDR")),
    "R13": (R, R0603, "10k", "0603 1 %", "C25804", 42.0, 42.0, 90, two("+3V3", "TACH_HDR")),
    "R14": (R, R0603, "1k", "0603 1 %", "C21190", 42.0, 38.0, 90, two("TACH_HDR", "FAN_TACH")),
    "C12": (C, C0603, "10n", "0603 X7R 10 nF 50 V", "C57112", 39.0, 36.0, 0, two("FAN_TACH", "GND")),
    # ---------------- optional damper servo ----------------
    "J4": ("Connector_Generic:Conn_01x03", "Connector_PinHeader_2.54mm:PinHeader_1x03_P2.54mm_Vertical", "SERVO", "2.54 mm pin header, 1x3", "C49257",
           53.0, 54.5, 90, {"1": "GND", "2": "+5V_BUCK", "3": "SERVO_HDR"}),
    "R15": (R, R0603, "220R", "0603 1 %", "C22962", 53.5, 50.0, 0, two("SERVO", "SERVO_HDR")),
    # ---------------- two thermocouple inputs ----------------
    "U5": ("Sensor_Temperature:MAX31855KASA", "Package_SO:SOIC-8_3.9x4.9mm_P1.27mm", "MAX31855K", "MAX31855KASA+T", "C52028",
           65.0, 16.5, 180, {"GND": "GND", "T-": "TC1_N", "T+": "TC1_P", "V_CC": "+3V3", "SCK": "TC_SCK", "~{CS}": "TC1_CS", "SO": "TC_SO", "8": NC}),
    "C13": (C, C0603, "100n", "0603 X7R 100 nF 50 V", "C14663", 65.0, 12.0, 0, two("+3V3", "GND")),
    "C15": (C, C0603, "10n", "0603 X7R 10 nF 50 V", "C57112", 70.5, 21.5, 0, two("TC1_P", "TC1_N")),
    "J5": ("Connector_Generic:Conn_01x02", "TerminalBlock_Phoenix:TerminalBlock_Phoenix_PT-1,5-2-3.5-H_1x02_P3.50mm_Horizontal", "PIT", "KF350-3.5-2P (3.5 mm screw terminal, 2-way)", "C474892",
           75.0, 14.75, 90, {"1": "TC1_N", "2": "TC1_P"}),
    "U6": ("Sensor_Temperature:MAX31855KASA", "Package_SO:SOIC-8_3.9x4.9mm_P1.27mm", "MAX31855K", "MAX31855KASA+T", "C52028",
           65.0, 32.5, 180, {"GND": "GND", "T-": "TC2_N", "T+": "TC2_P", "V_CC": "+3V3", "SCK": "TC_SCK", "~{CS}": "TC2_CS", "SO": "TC_SO", "8": NC}),
    "C14": (C, C0603, "100n", "0603 X7R 100 nF 50 V", "C14663", 65.0, 28.0, 0, two("+3V3", "GND")),
    "C16": (C, C0603, "10n", "0603 X7R 10 nF 50 V", "C57112", 70.5, 37.5, 0, two("TC2_P", "TC2_N")),
    "J6": ("Connector_Generic:Conn_01x02", "TerminalBlock_Phoenix:TerminalBlock_Phoenix_PT-1,5-2-3.5-H_1x02_P3.50mm_Horizontal", "FOOD", "KF350-3.5-2P (3.5 mm screw terminal, 2-way)", "C474892",
           75.0, 30.75, 90, {"1": "TC2_N", "2": "TC2_P"}),
    # keep both readers off the shared data line until the controller has started
    "R18": (R, R0603, "10k", "0603 1 %", "C25804", 59.5, 14.5, 90, two("+3V3", "TC1_CS")),
    "R19": (R, R0603, "10k", "0603 1 %", "C25804", 59.5, 31.0, 90, two("+3V3", "TC2_CS")),
    # ---------------- Qwiic / I2C socket (a display, or anything else) ----------------
    "J7": ("Connector_Generic:Conn_01x04", "Connector_JST:JST_SH_SM04B-SRSS-TB_1x04-1MP_P1.00mm_Horizontal", "QWIIC", "JST SM04B-SRSS-TB", "C160404",
           76.0, 46.5, 90, {"1": "GND", "2": "+3V3", "3": "SDA", "4": "SCL", "MP": "GND"}),
    "R16": (R, R0603, "4.7k", "0603 1 %", "C23162", 69.5, 44.0, 0, two("+3V3", "SDA")),
    "R17": (R, R0603, "4.7k", "0603 1 %", "C23162", 69.5, 48.5, 0, two("+3V3", "SCL")),
}

# Words printed on the board: (text, x, y, size in mm)
LABELS = [
    ("EGG r1", 10.5, 2.6, 1.2), ("USB", 4.0, 10.4, 1.0), ("12V", 13.4, 47.0, 1.0), ("FAN", 36.0, 49.0, 1.0),
    ("SERVO", 63.5, 54.5, 1.0), ("G 5V S", 55.6, 51.9, 0.8),
    ("PIT", 68.8, 9.3, 1.0), ("+", 70.3, 11.25, 1.2), ("-", 70.3, 14.75, 1.2),
    ("FOOD", 68.6, 25.3, 1.0), ("+", 70.3, 27.25, 1.2), ("-", 70.3, 30.75, 1.2), ("QWIIC", 70.3, 52.0, 1.0),
    ("RST", 21.3, 13.3, 0.9), ("BOOT", 55.5, 28.0, 0.9),
]

# Nets that carry real current get wide tracks.
# (VBUS is left narrow: it has to leave between the fine pins of the USB socket, and only
# carries the board's own few hundred milliamps on the bench.)
POWER_NETS = ["VIN", "VIN_F", "+12V", "+12V_FAN", "SW", "+5V_BUCK", "+5V", "+3V3"]
