# Egg smoker temperature controller

A fan controller for a kamado ("egg") smoker, built from two ready-made boards that plug together. A K-type thermocouple reads the pit, the controller board runs the control loop, and a 120 mm 4-pin PC fan pushes air into the fire when it needs more. A printed damper with a click lever, which you set by hand, limits how much air gets in when the fan is off. You set the target from your phone.

![Exploded view](docs/exploded.png)

There are two ways to build the electronics. This page covers the plug-together one: two bought boards, no wiring. The other is a single custom board you would have manufactured; it is in [`pcb/`](pcb/README.md) with its own guide. The fan, damper, printed parts and firmware are the same for both.

**Status: the custom-board version is built and working on the bench (15 December 2026); the plug-together version described on this page has not been built.** Nothing has run on a real fire yet. See [What has and has not been tested](#what-has-and-has-not-been-tested) before you trust it with a brisket.

## How it works

Air path: fan → spacer holding the shutter disc → fixed damper plate → funnel → printed coupler (or 38 mm hose) → vent plate in the grill's bottom vent.

- **You set the damper, the fan does the rest.** Leave the lever open just far enough that, with the fan off, the pit settles a little *below* your target. The controller then makes up the difference with the fan.
- **The fan runs slow and steady when it can, in bursts when it cannot.** A PC fan will not turn below some minimum setting (30 % by default). Less air than that is given as bursts at the minimum: "6 %" is two seconds on in every ten.
- **The web page tells you when something needs your hands.** Pit above target with the fan idle: "close the damper a click or two". Fan flat out and still below target: "open the damper, or check the fuel". Fan not turning, or reader unplugged: it says so.
- **Lid-open detection** stops the fan when the pit temperature plunges, so the controller does not stoke the fire while you are spritzing.
- **Fail-safes:** no reading from the thermocouple reader, or a pit above 550 °F, stops the fan. So does ten minutes of full fan that fails to raise the pit, which is what a probe lying outside the grill looks like.
- **Survives a power blip:** mode and target are saved and restored.

The controller can only **add** air. It cannot shut the air off; only the lever (and your top vent) can. What that means in practice is under [Safety and limits](#safety-and-limits).

### The damper lever

![Damper with the plate removed](docs/damper.png)

The shutter disc sits in a pocket in the spacer and turns 45° between wide open and shut. Its lever comes out through a slot in the side and clicks along a row of ridges, 18 clicks from end to end. A raised wedge beside the ridges shows the direction: the thick end is more air.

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

About **$100** before shipping, from two or three shops, plus roughly 300 g of filament.

From the drawer: four **M4 × 50 mm** bolts with nuts and washers (the stack), ten **M3 × 8 mm** screws (four for the controller board, two for the reader, four for the lid), a USB-C **data** cable, and a small screwdriver.

**Nothing to wire.** The fan, the reader, the probe and the power supply each have a plug, and each plug fits only its own socket.

### Your 4-pin fan

It plugs straight onto any of the board's four fan headers; the plug is keyed and only goes on one way. The board drives the fan's speed pin and reads its tach pin, so the page shows the fan's speed in rpm.

One thing depends on your particular fan: **whether it stops when told 0 %.** Most do. Some keep idling at their minimum speed, and this board has no switch in the fan's power to force the matter. The page tells you if yours is one of those; the cure is to close the damper a few clicks further, so that the idling fan plus natural draft still falls short of your target.

### Measure before you print the case

Both boards are modelled from their makers' published design files, so the hole positions should be right. Two things are worth checking with the parts in hand:

| Check | Modelled as | Variable in `cad/egg_controller.scad` |
|---|---|---|
| Height of the thermocouple socket under the reader board | 8.0 mm | `tc_socket_h` |
| Thickness of the controller board | 1.6 mm | `fc_thk` |

Then print **`fit_test.stl`** first. It is a thin plate with the six screw posts and takes a few minutes: lay each board on its posts and look down through the holes.

## Printed parts

STLs are in `stl/`, generated from `cad/egg_controller.scad`. All print without supports.

| File | Print orientation | Notes |
|---|---|---|
| `fit_test.stl` | Flat | Throwaway check of both boards' screw posts |
| `box.stl` | Floor down | Electronics case, 120 × 119 × 30 mm including its mounting ears |
| `lid.stl` | As exported (outer face down) | The small tongue fills the slot above the 12 V jack |
| `lid_oled.stl` | As exported (outer face down) | Use instead of `lid.stl` if you add the display |
| `box_pcb.stl`, `lid_pcb.stl`, `lid_pcb_oled.stl` | Floor down / outer face down | Only for the custom board in `pcb/` |
| `spacer.stl` | As exported (ridges up) | 139 × 120 mm. Holds the disc; the shelf with the click ridges sticks out one side |
| `shutter_disc.stl` | As exported (plain face down) | 143 × 115 mm with its lever. The plain face is the sealing surface |
| `damper_plate.stl` | Flat | Plain plate with four windows |
| `funnel.stl` | Flange down | |
| `coupler.stl` | Upright | Joins funnel to vent plate. Skip it if you would rather use 38 mm hose |
| `vent_plate.stl` | Plate down | **Measure your grill first**, see below |

**Material:** PETG or ASA/ABS for everything. **Not PLA** – it softens in a hot car, never mind next to a grill. The vent plate touches the grill: print it in ASA/ABS if you can, and cover its grill-facing side with foil tape either way. 0.2 mm layers, 3 walls, 25 % infill is plenty.

**If the lever clicks too hard or too soft:** `finger_thk` (the springy strip in the lever, 1.2 mm) and `ridge_h` (ridge height, 1.0 mm) near the top of the CAD file set the feel. Thinner finger or lower ridges = softer.

### Fit the vent plate to your grill

`vent_plate.stl` is a **placeholder** (140 × 64 × 2 mm). I could not find published dimensions for the bottom vent of the Louisiana Grills 24" kamado (K24), so three measurements are needed: slide the vent door fully open, then measure the **width and height of the door** that slides in the track, and its **thickness**. Regenerate with:

```
cd cad
./build.sh -D vent_w=YOUR_WIDTH -D vent_h=YOUR_HEIGHT -D vent_t=YOUR_THICKNESS
```

The plate slides into the same track as the door. If the track is curved, a 2 mm PETG plate flexes into it; if yours will not, set `vent_curve_r` to the track radius in mm to print it pre-curved (that version prints standing on a long edge). `stub_od` sets the hose size.

## Plugging it together

![Hookup](docs/hookup.png)

1. **Reader.** Lay the thermocouple reader on its two posts, socket underneath and pointing at the opening in the left wall, a few millimetres to the right of where it will end up. Slide it left until the socket fills the opening, then fasten it with two M3 screws. Snug only: the posts are plastic.
2. **Controller board.** Lower it onto its four posts with the 12 V jack dropping into the slot in the left wall, fan headers toward the bottom wall. Four M3 screws.
3. **Qwiic cable** from the socket on the controller board's left edge to the reader's lower socket. Either end, either way round; it only fits one way up.
4. **Fan plug** onto any of the four headers, lead out through the notch in the bottom wall.
5. **Lid** on, tongue into the slot above the jack, four M3 screws.
6. **Probe** into the socket on the left: the plug's wide pin goes to the wide slot.
7. **12 V** last.

![Case with boards in place](docs/box_layout.png)

Clearances were checked in the CAD model with stand-ins for both boards, their screws, plugs and cable bends: nothing touches the case, the lid or the other board.

## Assembly

![Assembled](docs/assembly.png)

1. **Electronics.** Print `fit_test.stl`, check both boards, then print the case. Load the firmware (next section) and try everything on the bench with the lid off before bolting anything to the grill.
2. **Damper.** Lay the spacer on the bench with the ridges facing up. Drop the shutter disc into its pocket, plain face up, with the lever lying in the slot and its small pip resting among the ridges. Slide the lever end to end: it should click at every step and not bind. Then lay the damper plate on top.
3. **Stack and bolt:** case ears → fan (arrow on the frame pointing toward the damper) → spacer with disc → damper plate → funnel. Tighten the four M4 bolts evenly, and only until snug: the disc has 0.3 mm of float and a bowed plate will pinch it. Check the lever still clicks freely.
4. **Connect to the grill.** Slide the vent plate into the bottom vent's track with the door fully open, and join funnel to plate with the printed coupler. Tape over any leftover gap – air that sneaks around the damper is air neither you nor the controller can control. Prop the unit on a block so its weight does not hang on the plate.
5. **Probe.** Clip the thermocouple at grate level, a couple of inches from the meat, tip in free air (not touching metal) and not directly over the coals.

## Firmware

The board arrives running its maker's own firmware, which is for cooling server racks. This replaces it.

1. Arduino IDE → Boards Manager → install **esp32 by Espressif** (2.x or 3.x). Board: **ESP32S2 Dev Module**. No other libraries are needed.
2. Open `firmware/egg_controller/egg_controller.ino`.
3. With the lid off, connect USB-C. Put the board in download mode: **hold BOOT, tap RESET, release BOOT** (the buttons are labelled on the board). Pick the port that appears and upload. Press RESET when it finishes.
4. On your phone, join the WiFi network **EggController** (password `lowandslow` – change it in `config.h`) and browse to **http://192.168.71.1**. (Not the usual 192.168.4.1: some home routers use that address themselves.)
5. Optional: under *WiFi*, enter your home network. The controller restarts, joins it, and is then at **http://egg.local**. If it cannot reach your network it raises the hotspot again, so it always works in the yard.

There is no login on the page. Anyone on the same network can change your pit temperature, so keep it off guest WiFi.

To go back to the maker's firmware, use their web installer (linked from the board's product page).

![Web page](docs/web_ui.png)

### Bench check

With the fan plugged in and 12 V connected, choose **Manual**:

- **100 %:** the fan runs flat out and the page shows its speed.
- **Slide down slowly:** note the setting below which the fan stops turning steadily. Put a number a little above that in *Settings → Fan minimum %* (30 is the default).
- **Off:** the fan should stop within a few seconds. If the page says it keeps turning, see [Your 4-pin fan](#your-4-pin-fan).
- **Probe:** warm the tip in your hand; the pit reading should rise. If it falls, the plug is in backwards (only possible if forced).

## First cook

1. **Top vent nearly shut** – open about 1/8"–1/4". The top vent sets the ceiling on how much air the fire can draw.
2. **Lever about 6 clicks up from shut.** The first three clicks from the shut end overlap and let nothing through. Six is a starting guess, not a setting; step 4 corrects it.
3. Light a **small** fire in the middle of the charcoal, close the lid, and put the controller in **Auto** straight away. Let the fan bring the pit up; do not let the fire get going with the vents open first.
4. Once it reaches the target, watch the Fan number for 15 minutes. Somewhere between 5 % and 40 % is ideal.
   - **Fan at 0 % and the pit still climbing:** natural draft alone is too much. Close the lever a click or two. The page shows a note when this goes on for a few minutes.
   - **Fan above 70 % and the pit still short:** open the lever a click or two, or check the fuel. The page notes this too.
5. Note where the lever ended up. For the same target and similar weather it will be right next time.

### Tuning

Defaults are Kp 1.0, Ki 0.002, Kd 150. They are deliberately gentle on P and heavy on D, because a kamado cannot shed heat – the controller has to brake before the target, not correct after it. They came from a simulation, so expect to adjust.

| What you see | Try |
|---|---|
| Overshoots on the way up | Smaller fire, lever a click more closed, fan maximum down to 50 %, Kd up to 200–250 |
| Slow wave around the target (minutes per cycle) | Kp down to 0.7, or Kd up |
| Sits below target for a long time | Lever a click more open, Ki up to 0.003–0.004, or Kp up to 1.5 |
| Sits above target with the fan off | Lever more closed, then the top vent |
| Fan overpowers a small fire | Fan maximum down to 50 % |
| False lid-open pauses | Raise lid-open drop %; 0 turns detection off |

## Safety and limits

- **The controller cannot shut the air.** In Off mode, on a fault, or over 550 °F, it tells the fan to stop and that is all. Whatever the lever lets through keeps feeding the fire. Set as described, natural draft alone runs the pit a little *under* target, so a dead controller means a slightly cool pit rather than a runaway – but only if the lever is set that way.
- **It cannot cut the fan's power either.** This board stops a fan by signalling 0 % on its speed pin. A 4-pin fan with *nothing* driving that pin runs at full speed, and that is the state the board is in for the second or so it takes to start up, and would be in if its processor ever locked up with the pin released. The firmware sets the pin before doing anything else and restarts itself if its main loop hangs, but a brief burst of fan at power-up is normal.
- **This reader cannot tell that the probe is unplugged or has fallen out of the grill.** It just reads room temperature, and the controller responds with full fan. The stall guard stops the fan after ten minutes of that with no rise. In the simulation the pit reached about 420 °F before it did. Clip the probe where it cannot fall out, and stay within earshot for the first cooks.
- **Opening the lid costs more than it would with a motorised damper.** The fire gets a gulp of air and the controller can only wait it out. In the simulation a 90-second lid-open at 225 °F was followed by a peak about 50 °F over target before it came back. For a long look, push the lever shut first and reopen it to the same click afterwards.
- **To end a cook,** push the lever shut and close the top vent, then take the vent plate off and close the grill's own vent once you can. The printed shutter is not an airtight seal.
- This is a low-and-slow tool. The target is capped at 450 °F. **Take the unit and vent plate off before searing** – printed parts will not survive a 700 °F kamado.
- A fire that has been starved and then gets air flashes back. Burp the lid as you always do.
- Keep it out of the rain; nothing here is weatherproof.

## What has and has not been tested

Checked:

- **Housing:** every STL is a single watertight solid. In the model, the disc and lever touch nothing from open to shut (with the disc mid-way through its float), and the closed shutter leaves no through-path.
- **Display lid:** a stand-in for the display, with its plugs, hangs under the lid without touching the boards below.
- **Electronics case:** stand-ins for both boards, built from the makers' own design files (the controller's 3D model and schematic, the reader's board file), sit in the case with their screws, plugs and cable bends without touching the case, the lid or each other.
- **Firmware logic:** the actual sketch is compiled on a desktop against stand-in libraries (`tools/hostcheck/`) in seven builds (ESP32 core 2.x and 3.x, with and without a second reader, with and without the display, and for the custom board) and run through a simulated cook with a stand-in thermocouple chip and 4-pin fan. 42 to 45 checks pass in each build, depending on its options: finding and reading the thermocouple chip, warm-up, holding 225 °F, lid-open handling, target change, the damper notes, the stall guard (and that a normal warm-up does not trip it), reader unplugged and replugged, fan speed read from any header, bursts below the fan's minimum, fan-unplugged and fan-will-not-stop alarms, over-temperature stop, and settings surviving a restart.
- **Web page:** loaded in headless Chromium against a stand-in controller; it renders, each note and alarm shows and hides, and there are no console errors.

Not checked:

- **It has never been compiled for the ESP32-S2 board on this page.** The same firmware compiled unchanged for the custom board's ESP32-S3 (esp32 core 3.3.12) and runs there, which is a good sign but not the same thing. The first Arduino IDE build may throw an error I could not see; if it does, the message will most likely be about a library call and be quick to fix.
- **Nothing has run on hardware or been printed.** Pin numbers come from the board maker's published schematic and configuration, not from a board in hand.
- **The real thermocouple chip's quirks.** The MCP9600 is known to be fussy about I2C timing. The firmware follows the pattern of SparkFun's own library (including reading twice at start-up), but only a real board will show whether readings are steady.
- **The reader's socket height** (8.0 mm assumed) and that its socket is on the underside of the board, which is how the board file reads.
- **The lever's click** is a calculated guess (about 0.7 mm of flex in a 1.2 mm strip); it may need the adjustment described under Printed parts.
- **How well the printed shutter seals**, and how much air escapes through the lever slot when the fan runs.
- **The vent plate dimensions are a placeholder.** Measure your grill.
- **The PID defaults and the "6 clicks" starting point come from a rough model of a kamado.** Your grill is the real test.

## Adding a display

Your phone is the display by default. To have the pit temperature on the box as well, add a small screen:

| Part | Exact item | About |
|---|---|---|
| Display | **Adafruit Monochrome 0.96" 128x64 OLED – STEMMA QT** (product 326) | $18 |
| Cable | A second **Qwiic / STEMMA QT cable, 100 mm** | $2 |

![Display under the lid](docs/lid_display.png)

1. Print **`lid_oled.stl`** instead of `lid.stl`.
2. Push the display board onto the four pegs under the lid, screen toward the window, and fix it with a dab of hot glue on two pegs.
3. Plug the second cable from the thermocouple reader's spare (upper) Qwiic socket to either socket on the back of the display.
4. In the Arduino IDE's Library Manager install **Adafruit SSD1306** and **Adafruit GFX Library**; in `config.h` set `USE_OLED 1`; upload again.

It shows the pit temperature in large figures, the mode and target, fan percentage and speed, and the controller's address. If the picture is upside down, set `OLED_FLIP 1`. The firmware works out which of the two usual addresses the display uses.

The lid's pegs and window are from Adafruit's published board file for this exact product; other 0.96" OLED boards have different hole spacing. The price is from memory, not checked.

## A second probe for the meat

The firmware reads a second reader as the food probe (`USE_FOOD_PROBE 1` in `config.h`), chained from the first one's spare Qwiic socket. The catch is that two readers need different addresses, and on SparkFun's board changing the address means soldering a resistor. The custom board in `pcb/` has two thermocouple inputs for that reason.

## Files

```
cad/egg_controller.scad     all parts, parametric (OpenSCAD)
cad/build.sh                regenerates stl/ and the pictures
stl/                        ready-to-slice parts
firmware/egg_controller/    Arduino sketch: .ino, config.h (pins, options), control.h (PID), web_ui.h
firmware/web/index.html     the web page; run tools/embed_ui.py after editing it
tools/hostcheck/run.sh      desktop compile + simulated cook (needs g++ and python3)
tools/mock_server.py        serves the web page with a fake controller, for editing the page
tools/make_wiring_diagram.py  redraws docs/hookup.svg from the board positions in the CAD file
pcb/                        the custom board: design, KiCad files, order files, its own README
```
