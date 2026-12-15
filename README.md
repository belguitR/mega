# Fourfall · Sunfire

The next environment is a fixed, handcrafted valley. [Review the three Fallen Sanctuary concepts](vault/Sanctuary.md) before the Godot build begins.

Double-click **Play Fourfall** or press F5 in Godot. One caster has two spells. Move with WASD, drag with the right mouse button to orbit and aim with the pointer. Escape cancels, R resets the scene and V toggles survey mode.

- **2 · Sunfire** — Hold left to channel a growing beam. Sweep across the meadow or keep it on a target to break it. The plume reaches full width in about two seconds. Above 80% heat, impacts also fracture loose stone nearby. Release stops the beam immediately. Quick taps retain some heat.
- **1 · Gravity** — Hold left for up to 1.65 seconds to eclipse the sky. Release when ready. The camera pulls back while the selected target stays locked until you move the mouse or character.

| Ignition | Full heat |
| --- | --- |
| ![Ignition](vault/images/spark.png) | ![Sunfire](vault/images/fire.png) |

[Character close-up](vault/images/portrait.png) · [Editable Blender model](art/caster.blend) · [Art sources and export](art/Caster.md)

Training coordinates input and aiming. Actor attaches Blender meshes to the caster's moving joints and drives the blink, hood, hair and cape. The legs, left arm and sentinel still use Godot primitives. Fire owns the beam, light and audio. Oak transfers tree motion to rigid bodies on impact. Destruction builds collision shapes from shared scenery batches and splits breakable bounds into convex cells. Each fragment uses its own vertices for collision and rendering. At most 90 loose fragments remain.

Meadow oaks, field stones, ruin pillars and selected palace and bridge pieces break. The sentinel falls as one body. Terrain, large foundations, bridge arches and distant conifers stay intact. The caster still walks by terrain height and can pass through debris.

![Fallen oak](vault/images/fallen.png)

![Gravity training in Godot](vault/images/gravity.png)

After import run `godot --headless --path game --script verify_fire.gd` and `godot --headless --path game --script verify_combat.gd` for the spell checks.

## Summer Vale · survey mode
![Summer Vale in Godot](vault/images/summer-vale.png)

**Phase 1** is a free-camera art scene. The river, three-arch bridge and royal palace stay put while the landscape and vegetation change. Explore the [environment notes](vault/Valley.md) or [design vault](vault/Start.md).

| Key | Action |
| --- | --- |
| 1–5 | Meadow, bridge, river, aerial, gate |
| WASD, drag with left mouse | Fly and look |
| Q / E, Shift | Down / up, faster |
| T / H | Change sunlight / hide or show controls |
| N / R | Next seed / reset to 427 |

Run `godot --headless --path game --import` then `godot --headless --path game --script verify_valley.gd` to check the environment with Godot 4.8 on PATH. Create test-results at the repository root and run `godot --path game --script verify_valley.gd -- --capture --benchmark` for five screenshots and a short 1080p render check.

## Earlier shrine study

Open game/shrine.tscn and press F6 to try the spell scene.
Tap Space as the sphere shrinks and turns gold. Three successful casts release a pulse and reset the challenge. Arrow keys orbit. M toggles music.

For a fresh checkout run godot --headless --path game --import then godot --headless --path game --script verify.gd with Godot 4.8 on PATH. The test checks misses, duplicate casts, completion and reset. The original Blender scene lives in art/shrine.blend. Running art/shrine.py with Blender overwrites the generated scene, render and GLB. Running tools/sound.py regenerates the audio.
## Earlier web demo · Sunspire Hollow

[Open the design vault](vault/Start.md) or open the vault folder in Obsidian. The story follows four displaced gods. The first build is a solo training exercise with two borrowed powers. Campaign structure, online hosting and competitive play remain open.

## Play locally
Use Node 24 and run npm ci once, then npm run dev. Open the local URL printed by Vite in desktop Chrome. The arena layout stays the same on every reset.

Move with WASD, drag to orbit and press Space to dash. Click or press F to shatter every pillar within seven units. Try standing between pillars to break several with one cast. Q reverses all broken pillars. R resets the arena. Clear all six before rewinding.

## Engineering
Run npm run check for Biome, unit tests, strict TypeScript and the production build. With the dev server on port 5173 and Chrome installed, run npm run smoke in a second terminal for the browser test. The screenshot goes to test-results/meadow.png.

Three.js draws the scene. Vite serves and bundles it. src/land.ts batches fixed scenery. src/rules.ts isolates movement, spell reach and fragment trajectories. src/main.ts connects input, audio, simulation and rendering. Time samples the same fragment trajectories backward. Rubble is decorative and has no collision. The scene uses generated geometry. Blender is optional for future custom models.

The next engineering test is two players sharing a single pillar state. Keep permanent landmark layouts separate from the decision to save or reset damage.
