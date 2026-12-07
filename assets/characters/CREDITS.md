# Characters

Passengers, the baggage handler and the desk agent in the arrivals hall.

| File | Used as |
| --- | --- |
| passenger_youngwoman.glb | passenger |
| passenger_businessman.glb | passenger, baggage-services agent |
| passenger_grandma.glb | passenger |
| passenger_student.glb | passenger |
| passenger_athlete.glb | passenger |
| passenger_oldgentleman.glb | passenger |
| worker_handler.glb | porter |

## Source and licence

Made in Blender 5.3 with MPFB (MakeHuman Plugin for Blender) and the
"MakeHuman system assets" pack. Every asset in that pack (body, skins, eyes,
eyebrows, eyelashes, hair, clothes, shoes) is released under CC0 1.0, so the
models can ship in the game without attribution. Credit anyway:
MakeHuman Community, https://static.makehumancommunity.org/

## How they were made

1. MPFB builds each person (body shape, skin, hair, outfit) with the
   `game_engine` rig.
2. A Blender script bakes the body shape, removes hidden skin and helper
   geometry, decimates to about 7-9k vertices, shrinks textures to 1024 px
   (WebP) and exports one .glb per person, about 1-1.4 MB each.
3. In game, `scripts/art/character_art.gd` loads them and poses the skeleton
   in code (arms down from the A-pose, walk cycle, carrying, phone, waiting).
   The files have no baked animations.

To preview them in Godot: `godot --path . -s res://tools/character_test.gd`
(saves `user://cast.png`).