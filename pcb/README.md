# The custom controller board

The 80 × 58 mm board the controller is built around: 12 V in, a fan header, two thermocouple inputs, USB-C. The [main README](../README.md) covers the whole build; this page is about the board itself: what is on it, how to order it, and how to bring one up.

![Top side](eggboard-top.png)

**Status: built and working on the bench.** Two revision-1 boards, assembled by JLCPCB, were flashed on 15 December 2026 with no hardware faults found. On the bench one of them serves its web page, switches and reads the fan on 12 V, reads a pit probe, drives the display and joins a home network. It has not yet run a cook. See [What has and has not been checked](#what-has-and-has-not-been-checked).

## What is on it

- **ESP32-S3-WROOM-1** module, USB-C for loading firmware (no button-holding needed on this chip, normally).
- **12 V barrel jack** (5.5 × 2.1 mm), resettable fuse, reverse-polarity diode, surge clamp.
- **12 V → 5 V switching regulator (TPS54202), then a 3.3 V regulator (LDL1117).** The board also runs from USB alone, for the bench.
- **4-pin fan header with a real power switch.** The fan is unpowered until the firmware turns it on, so it stays off during start-up and any fan stops fully.
- **Two K-type thermocouple inputs** (PIT and FOOD) on screw terminals, each with its own MAX31855 chip. These chips report an unplugged probe, which the reader in the plug-together build cannot.
- **Qwiic socket** for an I2C display or anything else, **a 3-pin servo header** if you ever want a motorised damper back, a status light, RESET and BOOT buttons.
- Four M3 mounting holes, 3.5 mm in from each corner.

Thermocouple wires go under screws rather than into a plug: the miniature thermocouple socket is not a part the assembly houses stock. Use a probe with bare wire ends.

## Files

```
circuit.py              the design: every part, where it sits, what each pin connects to
build.py                turns circuit.py into everything below (needs KiCad 7)
router.py               the small track router build.py uses
eggboard.kicad_pcb      the board, for KiCad
eggboard.kicad_sch      the schematic, for KiCad (every pin carries a named label; no drawn wires)
eggboard-schematic.pdf  the same, to read
fab/eggboard-gerbers.zip   what the board house needs to make the bare board
fab/eggboard-bom.csv       parts list, in JLCPCB's layout
fab/eggboard-cpl.csv       where each part goes, in JLCPCB's layout
```

## Ordering assembled boards (JLCPCB)

1. **Upload `fab/eggboard-gerbers.zip`.** Leave the defaults: 2 layers, 1.6 mm, 80 × 58 mm. Quantity 5 is the minimum.
2. **Turn on PCB Assembly.** Top side, **Standard** (the Economic type will not place the radio module), and assemble 2 or all 5.
3. **Upload `fab/eggboard-bom.csv` and `fab/eggboard-cpl.csv`.**
4. **Check the parts match.** Every line has a catalogue number, and each was looked up on JLCPCB's own part pages on 7 December 2026 and matched the intended part. Stock was not checked: if a line shows as unavailable, pick the nearest equivalent with the same value and package. The thermocouple chip must be **MAX31855K**; the other letters are for other thermocouple types.
5. **Through-hole parts** (barrel jack, fan header, screw terminals, servo header) are soldered by hand at extra cost. Keep them in the order unless you want to solder them yourself. The servo header can be left off.
6. **Check the placement picture.** It shows each part as the machine will place it. Look at the ones with a right way round: U1, U2, U4, U5, U6 (dot or notch at pin 1), the diodes D1–D5 and the LED (bar toward the marked end), Q1–Q3, and the USB socket (opening at the board edge). Rotations in the placement file use the commonly published corrections for these packages, which is not the same as having been confirmed.
7. Tick **Confirm Parts Placement** if offered, so their engineers send you a final picture before building.

### What it costs

Worked out from JLCPCB's published fee table and part prices on 7 December 2026. It is a calculation, not their quote; the order page gives the real figure.

| | 2 assembled (of 5 boards) | 5 assembled | 10 assembled |
|---|---|---|---|
| Parts | $40 | $94 | $180 |
| Fixed fees for Standard assembly (set-up $25.56, stencil $8.21, hand-soldering $3.58, 30 surface-mount part types at $1.53) | $83 | $83 | $83 |
| Soldering per joint, packing, X-ray of the radio module | $5 | $12 | $23 |
| Bare boards (my assumption) | $4 | $4 | $7 |
| **Total before shipping and duty** | **about $130** | **about $195** | **about $295** |
| Per assembled board | $66 | $39 | $29 |

A fixture fee of about $16 may be added. Then roughly $15–30 shipping, and import duty where it applies (JLCPCB collects US duty up front; recent reports put it around a third of the order value).

The two thermocouple chips are $11–12 of each board's $18–20 in parts. Leaving the FOOD chip (U6) off saves about $5.50 a board.

## Bring-up, in this order

1. **USB-C only, no 12 V.** A computer should see a new serial device. Nothing should get warm.
   - **If Windows reports "Device Descriptor Request Failed", change ports before suspecting the board.** That happened on a PC's USB-C / USB4 ports with every board; a plain USB-A port with an A-to-C cable worked at once.
2. **Load the firmware.** `firmware/egg_controller/config.h` is already set for this board (`#define BOARD BOARD_EGGBOARD`). Arduino IDE board: **ESP32S3 Dev Module**, *USB CDC On Boot: Enabled*, *Flash Size: 8MB*. If the upload cannot connect, hold BOOT, tap RESET, release BOOT, and try again. From a command line:
   ```
   arduino-cli core install esp32:esp32
   arduino-cli compile --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=8M firmware/egg_controller
   arduino-cli upload -p COMx --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=8M firmware/egg_controller
   ```
3. **Join the EggController WiFi** and open **http://192.168.71.1**. The status light winks every three seconds in Off.
   - The address is deliberately not the usual 192.168.4.1, because some home routers (eero) use that one and a phone would open the router instead.
   - If the controller will not join your home network, watch its USB serial port at 115200: every ten seconds it prints the network name it is trying and the state, and each failed attempt prints a reason number. A name that a phone has capitalised or "corrected" is a common cause; send the line `ssid=Exact Name` over serial to set it exactly.
4. **12 V in, fan plugged in.** The fan must stay still. Manual 100 %: it runs and the page shows its speed. Off: it stops.
5. **Thermocouple into PIT:** the lead marked **+** (yellow, on US-coded K-type wire) goes to the terminal nearer the top corner of the board, **−** (red) to the other. Warm the tip in your hand; the reading should rise. If it falls, swap the two wires. With nothing connected the page should show a probe fault.

The status light is red. If you have a multimeter, before step 4 check for about 5.2 V between the middle and left pins of the SERVO header, and 3.3 V across the QWIIC socket's two left pins.

## What to plug into it

- **Power:** a *regulated* 12 V adapter (any modern switching "wall wart"), 1 A or more, 5.5 × 2.1 mm, centre positive. An old unregulated transformer type can sit at 16–18 V with no load, which the board's surge protection would fight.
- **Fan:** an ordinary 4-pin PC fan, rated 0.5 A or less on its label. The input fuse holds 1.1 A for the whole board; a high-power server fan could trip it.
- **Probes:** K-type, with **bare wire ends**. The screw terminals are the small 3.5 mm kind and take a stripped wire, not a fork lug; snip the lugs off a probe that has them and strip 5 mm. Insulated-tip ("ungrounded") probes are the safer choice: the chips flag a probe whose metal tip is electrically shorted to the board's ground or supply as a fault.

## A case for it

`stl/box_pcb.stl` and `stl/lid_pcb.stl` (from the same CAD file as everything else) hold this board on the fan: four M3 × 8 screws for the board, four for the lid. The openings were rechecked against the ordered parts on 14 December 2026: the 12 V jack's window is centred on the jack's barrel (6.5 mm above the board), and the lid has a 3 mm hole over the status light.

For a display there are two cases:

- **Adafruit OLED (product 326):** print `stl/lid_pcb_oled.stl` instead of the plain lid, plug the display into the QWIIC socket with one 100 mm cable, and set `USE_OLED 1` in `config.h`.
- **The common blue four-pin 0.96" OLED module** (pins labelled GND VCC SCL SDA, sold in multi-packs; this is the one the main README and its pictures show): print **`stl/box_pcb_deep.stl`** and **`stl/lid_pcb_oled_generic.stl`**. The deeper box is needed because the module's pins and the jumper sockets on them stick about 20 mm out of its back.
  1. Before printing the lid, check your module against the three sizes it assumes: board 27.3 mm wide and 27.8 mm tall, and 6.8 mm from the board's top edge (the pin edge) to the top of the lit area. If yours differs by more than about 1 mm, change `og_pcb` or `og_lit_top` in the CAD file and re-export.
  2. Drop the module between the four corner guides under the lid, screen against the window, **pin row toward the lid edge farthest from the fan**. The window sits closer to that end of the frame. Fix it with a dab of hot glue at two corners.
  3. Connect it with a "Qwiic to female jumper" cable: black to GND, red to VCC, blue to SDA, yellow to SCL, **going by the labels on the module, not the order of the wires**. These modules are labelled GND VCC SCL SDA, so the last two cross over compared with the cable. Swapped SDA and SCL just gives a blank screen; nothing is damaged.
  4. Set `USE_OLED 1` in `config.h`. The firmware finds the display's address by itself.

  ![Lid for the four-pin display, inside face up](../docs/lid_display_generic.png)

## What has and has not been checked

Checked:

- **KiCad's design-rule check passes:** nothing closer than 0.15 mm, no shorts, and every connection in the design is made on the board.
- **The schematic and the board agree.** Both are generated from `circuit.py`; KiCad's own reading of the schematic (177 pin connections) matches it exactly.
- **Pin numbers come from KiCad's symbol library**, looked up by pin name, for every chip. The fan header's pin order and the USB-C wiring match the bought fan controller's published schematic.
- **Datasheet review** (TI, Maxim, ST, Alpha & Omega, Espressif and others, fetched 7 December 2026):
  - *TPS54202 regulator:* pinout, 0.596 V reference, floating EN, 0.1 µF boot capacitor, 10 µF input and 2 × 22 µF output capacitors all match the datasheet's own 5 V example. Its example uses 13.3 kΩ where this board has 13 kΩ, giving 5.2 V instead of 5.0 V, which is deliberate headroom for the diode after it. The 15 V surge diode clamps at 24.4 V, inside the chip's 30 V limit.
  - *MAX31855 thermocouple chips:* pinout, 3.3 V supply, 0.1 µF bypass and the "strongly recommended" 10 nF across the inputs are as the datasheet says, and the firmware reads the 32-bit frame and its fault bits as documented.
  - *3.3 V regulator:* **changed as a result of the review.** The AMS1117 first chosen asks for a tantalum output capacitor and 1.1–1.3 V of headroom. The LDL1117S33R now fitted has the same pins and package, is specified for ceramic capacitors, and needs about 0.35 V, which also makes USB-only running sound.
  - *AO3401A fan switch:* gate limit is ±12 V; the board's divider gives it 6 V. On-resistance under 60 mΩ.
  - *USB protection chip, small transistors, radio module:* pinouts, USB pins (GPIO19/20) and start-up pin defaults agree with the design.
- **Every catalogue number** was checked against JLCPCB's part page and is the intended part.
- **Placement and rotation of every part** were checked in JLCPCB's 3D placement preview before ordering (7 December 2026), including pin-1 and polarity marks.
- **First-board checklist** (after ordering): no net with a single pin; power tracks 0.5 mm; the underside ground plane is one piece covering 85 % of the board; the Qwiic pin order matches SparkFun's boards; the barrel jack's datasheet confirms centre pin to the fuse and sleeve to ground. The jack's two in-line pins are 6.3 mm apart on its drawing against 6.0 mm on the footprint, which its 1 mm-wide slots absorb.
- **The firmware for this board** passes a simulated cook (46 checks, 47 with the display), with stand-ins for the MAX31855 chips, the fan power switch and the inverted speed signal.
- **The case** clears the board, its connectors and plugs in the CAD model.
- **On real boards (15 December 2026):** the firmware compiled unchanged with esp32 core 3.3.12 and runs. USB, the USB protection chip and regulator placement, the fan switch and speed reading on 12 V, a pit thermocouple, the display and WiFi all work on the bench. The screw terminals were fitted by the assembly house and a probe reads through the PIT one.

Not checked:

- **No second person has reviewed the circuit.** The datasheet review above is my own check of my own design.
- **The track routing is by a simple home-made router**, because the usual autorouter could not be run here. It is electrically valid by KiCad's rules, but it has not been looked at for noise: the switching regulator's layout is workable rather than tidy, and the thermocouple inputs run 10–15 mm from the radio module.
- **A cook.** Nothing has yet been run on a fire, so noise on the thermocouple readings with the fan running, WiFi range from the yard, and behaviour over hours are still unknown.
- **The FOOD input and the servo header** have not been reported as tried.
- **The exact firmware in this repository on a board.** The bench boards run the 7 December firmware plus WiFi fixes made on the bench, which is the same in function. This repository's copy compiled without errors with the real toolchain on 15 December 2026 (esp32 core 3.3.12, with the display option) and passes the desktop simulation, but it has not yet been flashed. Since that compile it selects this board by default and a compiler warning in the fan-speed counter was tidied.

## Changing the design

Edit `circuit.py`, then `python3 build.py all`. It places the parts, routes, pours the ground planes, runs KiCad's rule check, regenerates the schematic and compares it with the board, and rewrites `fab/`. It prints `RESULT: clean` when all of that passes.
