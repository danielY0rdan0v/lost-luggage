# Lost Luggage

A first-person business sim for Steam. You start alone in a small airport's
baggage hall, sorting suitcases off the belt into the right flight containers.
Every bag pays. Spend the money on upgrades, hire porters who sort for you, and
expand the hall with a second belt and new routes.

**Status:** milestone 2, a playable single-player build made with Godot 4.7 and
GDScript. The airport, bags and props are generated in code. The people are
rigged MakeHuman models (CC0, public domain); see assets/characters/CREDITS.md.
Rebuild or tweak them with the Blender scripts described there.

## Play it on Windows

### Option A: download a build (no Godot needed)

1. Open the repository's **Actions** tab on GitHub and click the latest green
   **Test and build Windows** run.
2. Under **Artifacts**, download **LostLuggage-windows** and unzip it.
3. Double-click `LostLuggage.exe`. Windows SmartScreen may warn about an unknown
   app because the build isn't signed: click **More info → Run anyway**.

### Option B: run it in the Godot editor

1. Download **Godot 4.7.2** (the standard version, not .NET) from
   <https://godotengine.org/download/windows/> and unzip it. There is no installer.
2. Download this repository (**Code → Download ZIP** on GitHub) and unzip it.
3. Start Godot, click **Import**, pick the `project.godot` file from the unzipped
   folder, then **Import & Edit**.
4. Press **F5** (or the ▶ button at the top right) to play.

## How to play

| Action | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Move / run | WASD, hold Shift to run | Left stick |
| Look | Mouse | Right stick |
| Pick up / drop / use computer | E or left click | X |
| Throw the bag you hold | F or right click | B |
| Jump | Space | A |
| Start the day (from prep) | Enter | Start |
| Pause | Esc or Tab | Back |

- Each workday lasts 5 minutes (06:00 to 20:00). Bags come out of the flaps and
  ride the belt. Read the paper tag, carry the bag to the container for that
  flight and drop it in.
- Every bag you load correctly pays: duffels $6, suitcases $8, fragile boxes $12.
  Throw a fragile box and it breaks (-$15).
- Wrong container: -$10 and the bag gets pulled back out. Bags that ride off the
  belt end land in LOST BAGS and hurt your reputation. Higher reputation means
  more bags.
- At the end of the day you pay $60 rent plus porter wages and the game saves.
  Run out of money and the airport ends your contract.
- Between days, use the office computer (the desk with the glowing screen) to buy
  upgrades and hire porters: running shoes, grip gloves, a tag scanner, a faster
  belt motor, better airline contracts, and the terminal expansion (second belt,
  Paris route, room for 4 porters).

Prices and pay live in `scripts/game/catalog.gd`; day length and bag rate in
`scripts/game/business_state.gd`.

## Project layout

```
project.godot                    Godot settings (Forward+, Jolt physics)
scenes/main.tscn                 Entry scene; everything else is built in code
scripts/main.gd                  Builds the hall, spawns bags, wires events to the rules
scripts/game/business_state.gd   Rules: money, days, reputation, upgrades, staff
scripts/game/catalog.gd          Prices, pay and the upgrade list
scripts/game/save_game.gd        Save/load to user://save.json
scripts/player/player.gd         First-person movement, aiming, carrying, throwing
scripts/player/player_input.gd   One tick of player intent (move, look, buttons)
scripts/player/local_input.gd    Keyboard, mouse and gamepad -> PlayerInput
scripts/staff/porter.gd          Hired porter AI
scripts/bag/bag.gd               Luggage physics body, kind and tag
scripts/world/hall.gd            Building, lights and set dressing
scripts/world/conveyor.gd        Baggage belts
scripts/world/uld_container.gd   Airline containers and the lost-bag cage
scripts/world/office_desk.gd     The computer desk
scripts/art/                     Procedural meshes, materials and luggage models
scripts/ui/hud.gd                HUD, title, office computer, report, pause
tests/smoke_test.gd              Headless test that plays a scripted day
tools/screenshot.gd, fp_mockup.gd  Dev helpers that render screenshots
```

## Development

Headless checks (the same ones CI runs):

```
godot --headless --import
godot --headless --fixed-fps 60 -s res://tests/smoke_test.gd
godot --headless --export-release "Windows Desktop" build/windows/LostLuggage.exe
```

The export needs the Godot 4.7.2 export templates (Editor → Manage Export
Templates in the editor). The GitHub Actions workflow in
`.github/workflows/build.yml` installs them, runs the smoke test and uploads the
Windows build on every pull request and every push to `main`.
