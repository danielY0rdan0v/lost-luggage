# Lost Luggage

A co-op "friendslop" game for Steam. Friends work the night shift in an airport
baggage hall, sorting increasingly cursed luggage with clumsy physics. Sort a bag
into the wrong cart and it bites back. Hit the quota before 6:00 AM.

**Status:** milestone 1, a single-player prototype built with Godot 4.7 and GDScript.
Everything is made from primitive shapes; there are no external assets yet.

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
| Move | WASD or arrow keys | Left stick |
| Grab / drop a bag | E or left click | X |
| Throw the bag you hold | F or right click | B |
| Jump | Space | A |
| Clock in / restart | Enter | Start |
| Quit | Esc | Back |

- Bags come out of the hatch on the left and ride the belt.
- Each bag has a colored tag (LHR red, JFK blue, NRT yellow). Carry or throw it
  into the cart with the same color.
- Wrong cart: the bag leaps out at you and knocks you over. That's a strike.
- Bags that ride off the end of the belt land in **UNCLAIMED**. That's a strike too.
- Sort 15 bags by 6:00 AM (a 4 minute night) to win. 6 strikes and you're fired.

Tuning numbers live at the top of `scripts/game/game_state.gd` (quota, night
length, strikes) and `scripts/main.gd` (belt speed, spawn rate).

## Project layout

```
project.godot              Godot project settings (Jolt physics, 1600x900)
scenes/main.tscn           Entry scene; everything else is built in code
scripts/main.gd            Wires a shift together: hall, belt, carts, bags, players
scripts/game/game_state.gd Rules only: clock, quota, strikes, win/lose
scripts/game/destinations.gd  Airport codes and colors
scripts/player/player.gd   Movement, grabbing, wobbly carrying, throwing
scripts/player/player_input.gd  One tick of a player's intent (move, jump, grab, throw)
scripts/player/local_input.gd   Keyboard/mouse/gamepad -> PlayerInput
scripts/bag/bag.gd         Luggage rigid body, destination tag, biting
scripts/world/conveyor.gd  The belt
scripts/world/sort_cart.gd Destination carts and the UNCLAIMED bin
scripts/world/hall_builder.gd  Floor, walls, lights, camera
scripts/ui/hud.gd          Clock, quota, strikes, messages, briefing/end screens
tests/smoke_test.gd        Headless test that plays a scripted shift
tools/screenshot.gd        Dev helper that renders screenshots
```

### Ready for co-op

Online co-op comes in a later milestone. The code is already split along the
lines networking needs:

- A `Player` never reads the keyboard. It acts on its `PlayerInput`, which
  `LocalInput` fills for the local player. Remote players will get theirs from
  network packets (`PlayerInput.to_dict()` / `apply_dict()`).
- Every rules decision goes through `GameState`, which only the host will run.
- Players are created with `add_player(peer_id)` and labelled P1–P4.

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
