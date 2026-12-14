# Fourfall · Wayfarer Gate

**Now playing** — A solo shrine with a timed spell in Godot. **Next** — Choose [terrain, castle and bridge styles](vault/images/valley-options.png) for one 3D river valley. The caster design is open. Story, leveling and multiplayer can wait.

[Visual study](vault/Visual%20study.md) · [Prototype scope](vault/Prototype.md) · [Vault](vault/Start.md)

## Open the game on Windows

Double-click **Play Fourfall** on the development PC desktop, or open the repository folder in File Explorer and double-click **Play Fourfall.cmd**. Allow a few seconds for the asset import. Markdown previews may open the script as text or ignore the click.

From PowerShell in the repository folder, run `& ".\Play Fourfall.cmd"`. For editor work, open **game/project.godot** in Godot 4.8, select **shrine.tscn** and press **F5** to play. Open **art/shrine.blend** in Blender for the editable model.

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
