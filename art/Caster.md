# Caster art

Open [caster.blend](caster.blend) for the editable meshes and packed textures. Sleeve, Bracer and Crook are authored at their joint origins. Godot assembles them in [Actor](../game/combat/actor.gd). The Portrait mesh has a Blink shape key.

From the repository root, `blender -b --factory-startup -P art/caster.py` regenerates both the Blender file and game/assets/caster.glb. Save manual edits separately before regenerating. Import in Godot 4.8 and run `godot --path game --script verify_fire.gd -- --capture` with a test-results directory and a focused game window.

## Playable skeleton

Run `blender -b --factory-startup -P art/rig.py` from the repository root after changing caster.blend. This rebuilds [wayfarer.blend](wayfarer.blend), the full-density player skin and a reduced townsfolk GLB. The script keeps the portrait, hair and staff in the shared caster asset. Godot assembles them at runtime. Animation is procedural in [Gait](../game/combat/gait.gd). There are no baked animation clips in the blend file.

To inspect stride and landing, create test-results and run `godot --path game --script verify_gait.gd -- --capture`. It samples 72 frames from the side at 30 frames per simulated second. The camera and player advance deterministically. Ambient effects use engine time.

## Sources

- [MakeHuman base mesh](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/3dobjs/base.obj) from the MakeHuman team, CC0. face.json contains the head and neck crop, face indices and corner UVs.
- [MakeHuman Skins 02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html), CC0. The face uses Toigo's Freckles diffuse map and Mindfront's Aksel normal map. Both crops cover U 0.7–1 and V 0.2–0.8.
- The hood, mantle, chains, staff, sleeves, hair and eye geometry are generated in [caster.py](caster.py).
