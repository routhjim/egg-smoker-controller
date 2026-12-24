# Egg smoker temperature controller

A fan controller for a kamado ("egg") smoker, built around one custom circuit board. A K-type thermocouple reads the pit, the board runs the control loop, and a 120 mm 4-pin PC fan pushes air into the fire when it needs more. A printed damper with a click lever, which you set by hand, limits how much air gets in when the fan is off. You set the target from your phone; a small display on the box shows the pit temperature.

![Exploded view](docs/exploded.png)

*Left to right: nozzle adapter (it screws into the metal fan adapter on the grill), funnel, damper plate, shutter disc and spacer, fan. The blue case on top holds the board, with the display under its lid.*

**Status: two boards are built and working on the bench (15 December 2026). Nothing has run on a real fire yet.** See [What has and has not been tested](#what-has-and-has-not-been-tested) before you trust it with a brisket.

The board's own design, order files and bring-up notes are in [`pcb/`](pcb/README.md). An earlier version of this project used two bought boards instead of the custom one; that is kept as an alternative in [`docs/plug-together.md`](docs/plug-together.md).

## How it works

Air path: fan → spacer holding the shutter disc → fixed damper plate → funnel → printed nozzle adapter → the metal fan adapter already on the grill's bottom vent.

- **You set the damper, the fan does the rest.** Leave the lever open just far enough that, with the fan off, the pit settles a little *below* your target. The controller then makes up the difference with the fan.
- **The fan runs slow and steady when it can, in bursts when it cannot.** A PC fan will not turn below some minimum setting (30 % by default). Less air than that is given as bursts at the minimum: "6 %" is two seconds on in every ten.
- **The web page tells you when something needs your hands.** Pit above target with the fan idle: "close the damper a click or two". Fan flat out and still below target: "open the damper, or check the fuel". Fan not turning, or probe disconnected: it says so.
- **Lid-open detection** stops the fan when the pit temperature plunges, so the controller does not stoke the fire while you are spritzing.
- **Fail-safes:** a disconnected or broken probe, or a pit above 550 °F, stops the fan. So does ten minutes of full fan that fails to raise the pit, which is what a probe lying outside the grill looks like.
- **Survives a power blip:** mode and target are saved and restored.

The controller can only **add** air. It cannot shut the air off; only the lever (and your top vent) can. What that means in practice is under [Safety and limits](#safety-and-limits).

### The damper lever

![Damper with the plate removed](docs/damper.png)

The shutter disc sits in a pocket in the spacer and turns 45° between wide open and shut. Its lever comes out through a slot in the side and clicks along a row of ridges, 18 clicks from end to end. A raised wedge beside the ridges shows the direction: the thick end is more air.

## Parts

![The custom board, top side](pcb/eggboard-top.png)

| # | Part | Exact item | Notes |
|---|---|---|---|
| 1 | Controller board | **EGG r1**, the custom board in [`pcb/`](pcb/README.md), ordered assembled from JLCPCB | ESP32-S3 with WiFi, 12 V jack, one 4-pin fan header with a power switch, two thermocouple inputs on screw terminals, USB-C, Qwiic socket. About $39 a board when five are assembled |
| 2 | Pit probe | **K-type thermocouple with bare wire ends**, 2 m lead | Lead sheathed in stainless braid or fibreglass (not PVC), rated 400 °C or more. An insulated-tip ("ungrounded") probe is the safer choice. Fork lugs do not fit the terminals: snip them off and strip 5 mm |
| 3 | Display (optional) | **0.96" SSD1306 I2C OLED, 128 × 64, four pins** labelled GND VCC SCL SDA | The common blue module sold in packs of five |
| 4 | Display cable | **Qwiic / STEMMA QT (JST-SH 4-pin) to female jumper wires** | One end clicks into the board, the other pushes onto the display's pins |
| 5 | Wall adapter | **12 V DC regulated, 1 A or more, 5.5 × 2.1 mm plug, centre positive** | Any modern switching adapter |
| 6 | Fan | Your **120 mm 4-pin PC fan**, 0.5 A or less on its label | |
| 7 | Heat shield | Aluminium foil tape | Only if you use the printed vent plate: for its grill-facing side |

From the drawer: four **M4 × 50 mm** bolts with nuts and washers for the stack (or print [bolts or clamps](#holding-the-stack-together) instead), eight **M3 × 8 mm** screws (four for the board, four for the lid), hot glue, a USB-C **data** cable, and a small screwdriver. Roughly 300 g of filament.

**No soldering.** The fan, the display cable and the power supply plug in; the probe's two wires go under screws.

### Your 4-pin fan

It plugs onto the board's FAN header; the plug is keyed and only goes on one way. The board drives the fan's speed pin and reads its tach pin, so the page shows the fan's speed in rpm. It also switches the fan's 12 V supply, so the fan stays still during start-up and stops completely when the controller says stop, even a fan that would otherwise idle at its minimum speed.

## Printed parts

STLs are in `stl/`, generated from `cad/egg_controller.scad`. All print without supports.

| File | Print orientation | Notes |
|---|---|---|
| `box_pcb_deep.stl` | Floor down | Case for the board, 86 × 79 mm and 40 mm tall, plus its mounting ears. The deep version leaves room for the display's pins and cable. The tops of the jack and USB windows are short bridges |
| `lid_pcb_oled_generic.stl` | As exported (outer face down) | Lid with a window and corner guides for the four-pin display. **Check your display first**, see [The display](#the-display) |
| `box_pcb.stl`, `lid_pcb.stl` | Floor down / outer face down | Use these two instead if you are not fitting a display: a shallower box (30 mm) and a plain lid with a hole over the status light |
| `spacer.stl` | As exported (ridges up) | 139 × 120 mm. Holds the disc; the shelf with the click ridges sticks out one side |
| `shutter_disc.stl` | As exported (plain face down) | 143 × 115 mm with its lever. The plain face is the sealing surface |
| `damper_plate.stl` | Flat | Plain plate with four windows |
| `funnel.stl` | Flange down | |
| `nozzle_adapter.stl` | Wide end down | Joins the funnel to the metal fan adapter on the grill. See [The nozzle adapter](#the-nozzle-adapter) |
| `bolt_set.stl` | As exported | Optional: four printed bolts and four thumb nuts for the stack's corner holes. Also as `stack_bolt.stl` and `stack_nut.stl`; `nut_fit_test.stl` has nuts in four looser fits, and `nut_m4_set.stl` has nuts for metal M4 screws |
| `clamp_set.stl` | As exported | Optional: four clips, four wedges and four pins that hold the stack together without bolts. Also there as separate files (`clamp_top`, `clamp_bottom`, `clamp_wedge`, `stack_pin_top`, `stack_pin_bottom`) |
| `vent_plate.stl`, `vent_fit_test.stl`, `coupler.stl` | Plate down / flat / upright | Only for a grill with no metal fan adapter: a plate for the draft door track and a coupler to join it to the funnel. See [the alternative](#alternative-a-vent-plate-for-a-grill-with-no-fan-adapter) |

`stl/plates_x1c/` has the main parts laid out on two 256 mm build plates (the nozzle adapter, bolts and clamps are separate files): `plate_1.stl` (funnel, spacer, damper plate) and `plate_2.stl` (deep box, shutter disc, display lid, coupler).

The other files in `stl/` (`box.stl`, `lid.stl`, `lid_oled.stl`, `fit_test.stl`) belong to the [plug-together alternative](docs/plug-together.md), and `lid_pcb_oled.stl` is a lid for a different display (see [`pcb/README.md`](pcb/README.md#a-case-for-it)).

**Material:** PETG or ASA/ABS for everything. **Not PLA** – it softens in a hot car, never mind next to a grill. The vent plate touches the grill: print it in ASA/ABS if you can, and cover its grill-facing side with foil tape either way. 0.2 mm layers, 3 walls, 25 % infill is plenty.

**If the lever clicks too hard or too soft:** `finger_thk` (the springy strip in the lever, 1.2 mm) and `ridge_h` (ridge height, 1.0 mm) near the top of the CAD file set the feel. Thinner finger or lower ridges = softer.

### The nozzle adapter

![Nozzle adapter](docs/nozzle_adapter.png)

The grill already had a metal fan adapter from an older blower, so the controller connects through that. `nozzle_adapter.stl` sleeves over the funnel's stub and ends in a copy of the old blower's threaded neck; the metal adapter screws onto it.

**The printed adapter has been tried and screws into the metal adapter well** (reported 15 December 2026). Its thread is 1.25" across the neck, 1.375" across the ridges, with a ridge every 1/8", right-handed, drawn 0.3 mm undersize because printed outside threads come out a little large.

Print it wide end down, no supports, in ASA/ABS if you can: this part screws into metal that is attached to the grill.

For a different metal adapter, measure the old blower's neck and set `nozzle_root_d`, `nozzle_thread_d` and `nozzle_pitch` in the CAD file. `nozzle_test_set.stl` is a quick way to check the thread spacing first: three short necks at 1/8", 5/32" and 3/16", marked with one, two and three notches.

### Alternative: a vent plate for a grill with no fan adapter

![Vent plate](docs/vent_plate.png)

`vent_plate.stl` is sized like the fan adapter plates sold for a Large or Medium Big Green Egg: **92 mm wide, 76.5 mm high, and 1.6 mm thick at the edges** that ride in the draft door's track, thickened to 3.2 mm in the middle. Flame Boss lists its Large plate as 3-5/8" wide by 3" high, and Auber's is 77 mm high for an "80 mm tall sliding damper".

**It has not been tried on a grill, and this grill is not a Big Green Egg.** Owners report that the lower vent on the Pit Boss / Louisiana Grills 24" kamado is a different size from other brands', so print **`vent_fit_test.stl`** first. It is a thin outline of the plate and takes a few minutes.

To fit it, slide the draft door open, slide the plate into the same track from the open end with the stub pointing out, and close the door up against the plate's edge. Tape the joint between door and plate.

If the outline is too tall, too short or too thick for the track, measure the stock door's **height** and **thickness** and regenerate:

```
cd cad
./build.sh -D vent_h=YOUR_HEIGHT -D vent_t=YOUR_THICKNESS
```

`vent_w` changes the width, which only needs to cover the opening the door leaves. If the track is curved and the flat plate will not go in, set `vent_curve_r` to the track radius in mm to print it pre-curved (that version prints standing on a long edge). `stub_od` sets the hose size.

## Wiring it up

![Hookup](docs/hookup.png)

1. **Board.** Lower it onto its four posts with the 12 V jack and the USB socket at the openings in the left wall and the FAN header toward the fan. Four M3 × 8 screws. Snug only: the posts are plastic.
2. **Fan plug** onto the FAN header, lead out through the notch in the wall nearest the fan. (The smaller notch beside it is for the unused SERVO header.)
3. **Pit probe.** Lay its two wires in the upper slot in the right wall and put them under the screws of the **PIT** terminal: **yellow (+) to the upper screw, red (−) to the lower**. Those are the colours of US-coded K-type wire. If yours are different, try it; a probe connected backwards reads *lower* when you warm the tip, and swapping the wires fixes it.
4. **Display.** Drop the module between the four corner guides under the lid, screen against the window, **pin row toward the lid edge farthest from the fan**, and fix it with a dab of hot glue at two corners. Click the cable into the QWIIC socket and push its four wires onto the display's pins: **black to GND, red to VCC, yellow to SCL, blue to SDA**, going by the labels printed on the module, not the order of the wires. Yellow and blue end up crossed. Getting those two the wrong way round just gives a blank screen; nothing is damaged.
5. **Lid** on, four M3 × 8 screws.
6. **12 V** last.

A second probe for the meat goes on the **FOOD** terminal the same way round, through the lower slot.

![Case with the board in place](docs/box_layout.png)

Clearances were checked in the CAD model with stand-ins for the board, its screws, plugs and wires, and the display with its cable: nothing touches the case, the lid or anything else.

## Assembly

![Assembled](docs/assembly.png)

1. **Electronics.** Load the firmware (next section) and try everything on the bench with the lid off before bolting anything to the grill.
2. **Damper.** Lay the spacer on the bench with the ridges facing up. Drop the shutter disc into its pocket, plain face up, with the lever lying in the slot and its small pip resting among the ridges. Slide the lever end to end: it should click at every step and not bind. Then lay the damper plate on top.
3. **Stack:** case ears → fan (arrow on the frame pointing toward the damper) → spacer with disc → damper plate → funnel. Fasten it with four M4 × 50 bolts, printed bolts or printed clamps, see [Holding the stack together](#holding-the-stack-together). Either way, only until snug: the disc has 0.3 mm of float and a bowed plate will pinch it. Check the lever still clicks freely.
4. **Connect to the grill.** Screw the nozzle adapter into the metal fan adapter on the grill, then push the funnel's stub into the adapter's wide end. (With the vent plate instead: slide the plate into the bottom vent's track with the door fully open, and join funnel to plate with the printed coupler.) Tape over any leftover gap – air that sneaks around the damper is air neither you nor the controller can control. Prop the unit on a block so its weight does not hang on the plate.
5. **Probe.** Clip the thermocouple at grate level, a couple of inches from the meat, tip in free air (not touching metal) and not directly over the coals.

### Holding the stack together

**Metal bolts:** four M4 × 50 mm bolts through the corner holes, with washers and nuts. This is the strongest way.

![Printed bolts in the stack](docs/bolts.png)

**Printed bolts and nuts:** print `bolt_set.stl` as it is laid out: four bolts lying down, four thumb nuts flat, no supports, four walls so the bolts come out solid. Do not stand the bolts up; printed upright they snap at a layer line. Each is 54 mm long under its head: a plain 4 mm shank with thread on the last 20 mm only, where the nut goes. Push a bolt through each corner hole from the funnel side, with its head lying across the corner, and spin a nut on from the fan side. Finger tight only. The fan's corner holes limit the rod to 4 mm, and an ordinary thread that thin does not print, so the thread is a rounded single ridge, as coarse and deep as 4 mm allows. It only fits these nuts. **The first printed set did not fit together well** (reported 15 December 2026): the nuts needed a wider hole. The set now has 0.4 mm of clearance in the nut instead of 0.2. If that is still not right on your printer, `nut_fit_test.stl` has four nuts with 0.3, 0.4, 0.5 and 0.6 mm of clearance, marked with one to four dots: use the one that turns freely without wobbling, and set `bolt_fit` in the CAD file to its value. The revised set has not been printed.

**Metal M4 screws or rod with printed nuts:** the printed bolts are not M4 and cannot be tapped to it. If you have M4 screws or threaded rod 50 mm or longer, print `nut_m4_set.stl`: four thumb nuts with a 3.3 mm hole, the M4 tap size. Tap them, or drive the screw in and let it cut its own thread.

**Printed clamps**, which need no holes at all:

![Printed clamps on the stack](docs/clamps.png)

1. Print `clamp_set.stl`: two long clips and two short ones, four wedges, two long pins and two short ones. No supports.
2. Drop a pin into each corner hole of the stack: the **long pins and long clips go at the two corners where the case's ears are**, the short ones at the other two. The pins only keep the layers lined up.
3. Slide a clip onto each corner from the side, plain jaw on the fan's face, the jaw with the window on the funnel's flange.
4. Push a wedge in through each clip's window, flat face against the flange, until it is firm. Thumb pressure is enough. A dab of hot glue on the wedge's head stops it working loose.

The clips cover the corner holes, so it is bolts or clamps, not both, and the pins take the place of the bolts. In the model they clear the lever, its shelf, the case and its plugs. They have not been printed; if a wedge bottoms out against its head before it is tight, your stack is thinner than drawn and `clamp_play` or `fan_thk` in the CAD file needs adjusting.

## Firmware

The boards arrive blank. `firmware/egg_controller/config.h` is already set for this board.

1. Arduino IDE → Boards Manager → install **esp32 by Espressif** (3.x; the bench boards were built with 3.3.12). Board: **ESP32S3 Dev Module**, *USB CDC On Boot: Enabled*, *Flash Size: 8MB*.
2. For the display: in Library Manager install **Adafruit SSD1306** and **Adafruit GFX Library**, and in `config.h` set `USE_OLED 1`. Without a display no libraries are needed.
3. Open `firmware/egg_controller/egg_controller.ino`, connect USB-C, pick the port that appears and upload. If the upload cannot connect, hold BOOT, tap RESET, release BOOT, and try again.
   - **If Windows reports "Device Descriptor Request Failed", change ports before suspecting the board.** That happened on a PC's USB-C / USB4 ports with every board; a plain USB-A port with an A-to-C cable worked at once.
4. On your phone, join the WiFi network **EggController** (password `lowandslow` – change it in `config.h`) and browse to **http://192.168.71.1**. (Not the usual 192.168.4.1: some home routers, eero among them, use that address themselves.) The red status light winks every three seconds in Off.
5. Optional: under *WiFi*, enter your home network. The controller restarts, joins it, and is then at **http://egg.local**. If it cannot reach your network it raises the hotspot again, so it always works in the yard.
   - If it will not join, watch the USB serial port at 115200: every ten seconds it prints the network name it is trying and the state, and each failed attempt prints a reason number. A name that a phone has capitalised or "corrected" is a common cause; send the line `ssid=Exact Name` over serial to set it exactly.

From a command line instead of the IDE:

```
arduino-cli core install esp32:esp32
arduino-cli lib install "Adafruit SSD1306" "Adafruit GFX Library"
arduino-cli compile --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=8M firmware/egg_controller
arduino-cli upload -p COMx --fqbn esp32:esp32:esp32s3:CDCOnBoot=cdc,FlashSize=8M firmware/egg_controller
```

There is no login on the page. Anyone on the same network can change your pit temperature, so keep it off guest WiFi.

![Web page](docs/web_ui.png)

### Bench check

1. **USB only, no 12 V.** The page loads and nothing gets warm.
2. **12 V in, fan plugged in.** The fan must stay still. Choose **Manual**:
   - **100 %:** the fan runs flat out and the page shows its speed.
   - **Slide down slowly:** note the setting below which the fan stops turning steadily. Put a number a little above that in *Settings → Fan minimum %* (30 is the default).
   - **Off:** the fan stops.
3. **Probe:** warm the tip in your hand; the pit reading should rise. If it falls, swap the two wires. With nothing connected the page shows a probe fault.
4. **Display:** pit temperature in large figures, the mode and target, fan percentage and speed, and the controller's address. If the picture is upside down, set `OLED_FLIP 1`. The firmware works out which of the two usual addresses the display uses.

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

- **The controller cannot shut the air.** In Off mode, on a fault, or over 550 °F, it cuts the fan's power and that is all. Whatever the lever lets through keeps feeding the fire. Set as described, natural draft alone runs the pit a little *under* target, so a dead controller means a slightly cool pit rather than a runaway – but only if the lever is set that way.
- **The fan is unpowered unless the firmware turns it on.** The board holds the fan's power switch off by itself, so the fan stays still while the controller starts up or resets. The firmware also restarts itself if its main loop hangs.
- **The board notices a probe that is disconnected or broken, but not one that has fallen out of the grill.** A disconnected probe is a fault and stops the fan. A probe lying on the patio just reads air temperature, and the controller responds with full fan. Because the reading is under 140 °F, the cold-pit stop turns the fan off after ten minutes of that with no rise, and turns it back on by itself once the reading climbs again. A fire that is merely struggling (pit above 140 °F) never has its fan stopped: the page warns "fire weak" or "fire dying?" instead and the fan keeps working. In the simulation the pit reached about 420 °F before it did. Clip the probe where it cannot fall out, and stay within earshot for the first cooks.
- **Opening the lid costs more than it would with a motorised damper.** The fire gets a gulp of air and the controller can only wait it out. In the simulation a 90-second lid-open at 225 °F was followed by a peak about 50 °F over target before it came back. For a long look, push the lever shut first and reopen it to the same click afterwards.
- **To end a cook,** push the lever shut and close the top vent, then unscrew the nozzle adapter and close off the grill's own vent once you can. The printed shutter is not an airtight seal.
- This is a low-and-slow tool. The target is capped at 450 °F. **Take the unit and its nozzle adapter off before searing** – printed parts will not survive a 700 °F kamado.
- A fire that has been starved and then gets air flashes back. Burp the lid as you always do.
- Keep it out of the rain; nothing here is weatherproof.

## What has and has not been tested

Checked:

- **On real boards (15 December 2026):** two boards assembled by JLCPCB were flashed with no hardware faults found. On the bench one of them serves its web page, switches the fan and reads its speed on 12 V, reads a pit probe, drives the display and joins a home network. It runs the firmware in this repository, built from it with esp32 core 3.3.12 and the display option (about 1.03 MB, 78 % of the program space).
- **The nozzle adapter's thread:** printed and screwed into the grill's metal fan adapter; reported as a good fit (15 December 2026).
- **The board design:** KiCad's rule check, a datasheet review of every chip, and the order files. The details are in [`pcb/README.md`](pcb/README.md#what-has-and-has-not-been-checked).
- **Housing:** every STL is a single watertight solid. In the model, the disc and lever touch nothing from open to shut (with the disc mid-way through its float), and the closed shutter leaves no through-path.
- **Electronics case:** stand-ins for the board, its connectors, plugs and wires, and for the display with its jumper sockets, sit in the deep case under the display lid without touching anything.
- **Firmware logic:** the actual sketch is compiled on a desktop against stand-in libraries (`tools/hostcheck/`) in seven builds (ESP32 core 2.x and 3.x, with and without the display, and for the plug-together boards) and run through a simulated cook with stand-in thermocouple chips and a 4-pin fan. The build for this board passes 47 checks, 48 with the display: reading the thermocouple chips, warm-up, holding 225 °F, lid-open handling, target change, the damper notes, the stall guard (and that a normal warm-up does not trip it), probe unplugged and replugged, fan speed, bursts below the fan's minimum, the fan power switch, fan-unplugged alarm, over-temperature stop, the hotspot address, WiFi handling, and settings surviving a restart.
- **Web page:** loaded in headless Chromium against a stand-in controller; it renders, each note and alarm shows and hides, and there are no console errors.

Not checked:

- **A cook.** Nothing has run on a fire, so noise on the thermocouple readings with the fan running, WiFi range from the yard, and behaviour over hours are unknown.
- **The FOOD input and the SERVO header** have not been reported as tried.
- **The rest of the nozzle adapter.** Its thread fits the metal adapter. Its other end on the funnel's stub, how it holds up to heat at the vent, and whether the joint is airtight have not been reported.
- **The printed parts.** None has been reported as printed and fitted, the clamps included, and the printed bolts and nuts did not fit each other at the first try: how well a wedge holds against the fan's vibration over a long cook is untested. The lever's click is a calculated guess (about 0.7 mm of flex in a 1.2 mm strip); it may need the adjustment described under Printed parts.
- **The display lid's window position.** The module's outline and screen size are published; where the lit area sits on the board is not, and the 6.8 mm used is an estimate. Check it as described under [The display](#the-display).
- **How well the printed shutter seals**, and how much air escapes through the lever slot when the fan runs.
- **The vent plate.** It is an untried alternative, sized from published Big Green Egg adapter plates, not from a measurement of this grill.
- **The control defaults and the "6 clicks" starting point come from a rough model of a kamado.** Your grill is the real test.

## The display

![Lid for the four-pin display, inside face up](docs/lid_display_generic.png)

Before printing `lid_pcb_oled_generic.stl`, check your module against the three sizes the lid assumes: board **27.3 mm wide and 27.8 mm tall**, and **6.8 mm from the board's top edge (the pin edge) to the top of the lit area**. If yours differs by more than about 1 mm, change `og_pcb` or `og_lit_top` in the CAD file and re-export.

The window sits closer to the pin end of the frame, which is why the pin row goes toward the lid edge farthest from the fan.

Your phone still does everything; the display only shows. To build without one, print `box_pcb.stl` and `lid_pcb.stl` and leave `USE_OLED` at 0.

## A second probe for the meat

The board has a second thermocouple input, FOOD, and the firmware reads it by default. With nothing connected the page shows a dash for Food; connect a second K-type probe and it shows the food temperature alongside the pit, and plots it on the chart.

## Files

```
pcb/                        the custom board: design, KiCad files, order files, its own README
cad/egg_controller.scad     all printed parts, parametric (OpenSCAD)
cad/build.sh                regenerates stl/ and the 3D pictures in docs/
stl/                        ready-to-slice parts; stl/plates_x1c/ has two ready-made build plates
firmware/egg_controller/    Arduino sketch: .ino, config.h (board, pins, options), control.h (the slope rule), web_ui.h
firmware/web/index.html     the web page; run tools/embed_ui.py after editing it
tools/hostcheck/run.sh      desktop compile + simulated cook (needs g++ and python3)
tools/mock_server.py        serves the web page with a fake controller, for editing the page
tools/make_wiring_diagram.py  redraws docs/hookup.svg from the board and case definitions
docs/plug-together.md       the alternative build from two bought boards
```
