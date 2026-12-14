# Wayfarer Gate

![River valley concept](images/valley.png)

This generated painting sets the target. Build one view across a river before expanding the map. Give the player a warm cloak, leave sky around the distant towers and reserve concentrated cyan for active magic. Check readability in greyscale and at thumbnail size.

## Reference notes

- [Nintendo's GDC presentation on Breath of the Wild](https://www.gdcvault.com/play/1024562/Change-and-Constant-Breaking-Conventions-with-The-Legend-of-Zelda-Breath-of-the-Wild) connects art direction to consistent world interactions. In Fourfall, repeat the same stone seams, cyan light and contraction cue whenever the same spell can affect a ruin.
- [Miyazaki on Elden Ring's field design](https://www.frontlinejp.net/2022/03/05/elden-ring-release-interview-with-director-miyazaki-part-1/) describes a landmark that makes the world instantly identifiable. Test a broken circle at three scales, from crystal setting to gate to distant aqueduct silhouette.
- [PlayStation's sound design discussion](https://blog.playstation.com/2022/12/20/ps-blog-game-of-the-year-2022-the-winners/) highlights combat impact and information carried by audio. Give each ability a distinctive anticipation, contact and fading sound. Test with music playing and again with sound disabled.

## Actual asset

![Blender studio render](../art/shrine.png)

![Godot runtime capture](images/runtime.png)

Blender source and GLB export share the same geometry. Studio lighting and procedural stone grain stay in Blender. Godot runs an additive pulse shader with a timed gold cue, a changing point light, a 16-second synthesized musical loop and separate cast, impact and completion sounds.

## Next art tests

1. Transfer the limestone detail into a lightweight real-time material. Compare the same camera angle in both tools.
2. Place the gate by a river bend. Test grass wind, bank foam and distance haze separately. Record frame times at 1080p before adding more geometry.
3. Compare a quick close-range action with a sustained spell. Give each a distinct silhouette, motion, contact sound and recovery. Keep the target visible throughout.

Return to [[Prototype]].

## Valley choices

![Terrain, castle and bridge concept pairs](images/valley-options.png)

Choose one per row. These are concepts for the next 3D scene. The playable build still opens at the shrine.

| Feature | A | B |
| --- | --- | --- |
| 1 Terrain | Rolling meadows and oaks | Steep highlands and waterfalls |
| 2 Castle | Limestone palace with copper spires | Basalt citadel with a split halo |
| 3 Bridge | Mossy stone arches | Floating slabs with luminous seams |

Keep the river route, crossing and castle site fixed. Let a seed vary smaller landforms, trees, grass and rocks. Compare the view from eye level and above. Test slope-based ground materials, wind, water and distance haze. Model the caster in Blender after the character brief.
