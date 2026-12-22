# The plug-together alternative

The controller in the [main README](../README.md) is built around one custom board. This page describes the earlier alternative: the same fan, damper, printed air path and firmware, with **two bought boards that plug together** in place of the custom one. It needs no board order and costs about $100 in parts.

**Status: this version has not been built.** The custom-board version has. Nothing here has run on hardware.

Everything not mentioned on this page (how it works, the damper, the printed air path, the vent plate, the first cook, tuning) is the same as in the main README.

## Parts to buy

Prices are from search results in December 2026; I could not open the shop pages themselves, so check stock and price before ordering.

| # | Part | Exact item | Confirm in the listing | About |
|---|---|---|---|---|
| 1 | Controller board | **Arthofer Engineering WiFi Fancontroller**, rev 3.x, sold by Elecrow (SKU PIA10400P) | ESP32-S2, 12 V barrel jack, four 4-pin fan headers, USB-C, Qwiic socket. Board only; you do not need their case | $36 |
| 2 | Thermocouple reader | **SparkFun Qwiic Thermocouple Amplifier – MCP9600 (PCC Connector)**, SEN-16294 | The version with the thermocouple socket, not the screw-terminal one | $40 |
| 3 | Cable between them | **Qwiic cable, 100 mm** (4-pin JST-SH both ends) | 100 mm: the 50 mm one is too short for this case | $2 |
| 4 | Pit probe | **K-type thermocouple with a miniature flat-pin plug** ("mini K connector"), 2 m lead | Lead sheathed in stainless braid or fibreglass (not PVC), rated 400 °C or more. The plug has two flat pins, one wider than the other | $10 |
| 5 | Wall adapter | **12 V DC, 1 A or more, 5.5 × 2.1 mm plug, centre positive** | | $8 |
| 6 | Heat shield | Aluminium foil tape | | $6 |

From the drawer: four **M4 × 50 mm** bolts with nuts and washers (the stack), ten **M3 × 8 mm** screws (four for the controller board, two for the reader, four for the lid), a USB-C **data** cable, and a small screwdriver.

**Nothing to wire.** The fan, the reader, the probe and the power supply each have a plug, and each plug fits only its own socket.

### The fan on this board

It plugs onto any of the board's four fan headers. One thing depends on your particular fan: **whether it stops when told 0 %.** Most do. Some keep idling at their minimum speed, and this board has no switch in the fan's power to force the matter. The page tells you if yours is one of those; the cure is to close the damper a few clicks further, so that the idling fan plus natural draft still falls short of your target.

## The case

| File | Print orientation | Notes |
|---|---|---|
| `fit_test.stl` | Flat | Throwaway check of both boards' screw posts |
| `box.stl` | Floor down | Electronics case, 120 × 119 × 30 mm including its mounting ears |
| `lid.stl` | As exported (outer face down) | The small tongue fills the slot above the 12 V jack |
| `lid_oled.stl` | As exported (outer face down) | Use instead of `lid.stl` if you add the display |

Both boards are modelled from their makers' published design files, so the hole positions should be right. Two things are worth checking with the parts in hand:

| Check | Modelled as | Variable in `cad/egg_controller.scad` |
|---|---|---|
| Height of the thermocouple socket under the reader board | 8.0 mm | `tc_socket_h` |
| Thickness of the controller board | 1.6 mm | `fc_thk` |

Then print **`fit_test.stl`** first. It is a thin plate with the six screw posts and takes a few minutes: lay each board on its posts and look down through the holes.

## Plugging it together

![Hookup](plug_together_hookup.png)

1. **Reader.** Lay the thermocouple reader on its two posts, socket underneath and pointing at the opening in the left wall, a few millimetres to the right of where it will end up. Slide it left until the socket fills the opening, then fasten it with two M3 screws. Snug only: the posts are plastic.
2. **Controller board.** Lower it onto its four posts with the 12 V jack dropping into the slot in the left wall, fan headers toward the bottom wall. Four M3 screws.
3. **Qwiic cable** from the socket on the controller board's left edge to the reader's lower socket. Either end, either way round; it only fits one way up.
4. **Fan plug** onto any of the four headers, lead out through the notch in the bottom wall.
5. **Lid** on, tongue into the slot above the jack, four M3 screws.
6. **Probe** into the socket on the left: the plug's wide pin goes to the wide slot.
7. **12 V** last.

![Case with boards in place](plug_together_box.png)

Clearances were checked in the CAD model with stand-ins for both boards, their screws, plugs and cable bends: nothing touches the case, the lid or the other board.

To see this case in the assembly pictures, render `part="assembly_two_board"` or `part="exploded_two_board"` from the CAD file.

## Firmware

The board arrives running its maker's own firmware, which is for cooling server racks. This replaces it.

1. In `firmware/egg_controller/config.h` change the board line to **`#define BOARD BOARD_FANCONTROLLER`**. (It ships set for the custom board.)
2. Arduino IDE → Boards Manager → install **esp32 by Espressif** (2.x or 3.x). Board: **ESP32S2 Dev Module**. No other libraries are needed.
3. Open `firmware/egg_controller/egg_controller.ino`.
4. With the lid off, connect USB-C. Put the board in download mode: **hold BOOT, tap RESET, release BOOT** (the buttons are labelled on the board). Pick the port that appears and upload. Press RESET when it finishes.
5. Join the WiFi network and open the page as described in the main README.

To go back to the maker's firmware, use their web installer (linked from the board's product page).

## What is different about safety

- **It cannot cut the fan's power.** This board stops a fan by signalling 0 % on its speed pin. A 4-pin fan with *nothing* driving that pin runs at full speed, and that is the state the board is in for the second or so it takes to start up, and would be in if its processor ever locked up with the pin released. The firmware sets the pin before doing anything else and restarts itself if its main loop hangs, but a brief burst of fan at power-up is normal.
- **This reader cannot tell that the probe is unplugged.** It just reads room temperature, and the controller responds with full fan. Because the reading is under 140 °F, the cold-pit stop turns the fan off after ten minutes with no rise, and it restarts by itself once the probe is back in the grill.

## Adding a display

| Part | Exact item | About |
|---|---|---|
| Display | **Adafruit Monochrome 0.96" 128x64 OLED – STEMMA QT** (product 326) | $18 |
| Cable | A second **Qwiic / STEMMA QT cable, 100 mm** | $2 |

![Display under the lid](plug_together_lid_display.png)

1. Print **`lid_oled.stl`** instead of `lid.stl`.
2. Push the display board onto the four pegs under the lid, screen toward the window, and fix it with a dab of hot glue on two pegs.
3. Plug the second cable from the thermocouple reader's spare (upper) Qwiic socket to either socket on the back of the display.
4. In the Arduino IDE's Library Manager install **Adafruit SSD1306** and **Adafruit GFX Library**; in `config.h` set `USE_OLED 1`; upload again.

The lid's pegs and window are from Adafruit's published board file for this exact product; other 0.96" OLED boards have different hole spacing. The price is from memory, not checked.

## A second probe for the meat

The firmware reads a second reader as the food probe (`USE_FOOD_PROBE 1` in `config.h`), chained from the first one's spare Qwiic socket. The catch is that two readers need different addresses, and on SparkFun's board changing the address means soldering a resistor. The custom board has two thermocouple inputs for that reason.

## What has not been checked

- **It has never been compiled for this ESP32-S2 board.** The same firmware compiled for the custom board's ESP32-S3 and runs there, which is a good sign but not the same thing.
- **Nothing has run on these boards.** Pin numbers come from the board maker's published schematic and configuration, not from a board in hand.
- **The real thermocouple chip's quirks.** The MCP9600 is known to be fussy about I2C timing. The firmware follows the pattern of SparkFun's own library (including reading twice at start-up), but only a real board will show whether readings are steady.
- **The reader's socket height** (8.0 mm assumed) and that its socket is on the underside of the board, which is how the board file reads.

In the desktop simulation (`tools/hostcheck/`) the builds for these boards pass 45 to 46 checks, depending on options.

`tools/make_wiring_diagram_plug_together.py` redraws the hookup picture on this page.
