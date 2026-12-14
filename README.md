# Fourfall · Gravity training

Double-click **Play Fourfall** or press F5 in the Godot project. Move with WASD. Hold the right mouse button and drag to orbit. Point at the sentinel or a meadow oak and hold left until the target label says Ready, then release. Tap for a glancing hit. Escape cancels a charge. R restores targets. V toggles the survey camera.

Hold for 1.65 seconds to see the full eclipse. The camera pulls back while an initially selected target stays locked until you move the mouse or character. The sky and river fade back to daylight on release. Oaks fracture, topple and settle using sampled terrain height. The fallen wood remains visible until reset or regeneration. It has no collision.

![Fallen oak](vault/images/fallen.png)

![Gravity training in Godot](vault/images/gravity.png)

Training coordinates input, movement and the cast. Actor builds and animates the two characters. Aim finds the nearest target along the mouse ray using approximate hit volumes and terrain height. Magic owns the shader, effects and synthesized spatial audio. Oak tracks an individual tree's slots inside shared rendering batches. Distant conifers, structures and rocks are scenery. Walls do not block spells yet.

After asset import run `godot --headless --path game --script verify_combat.gd` to test both charge states and target removal.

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
