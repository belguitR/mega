# The Fallen Sanctuary

The playable map combines the first two panels below. Follow the cobbled market road to the bridge. The mill is on the right, with the falls beyond it. Use V and 1–5 for fixed camera views.

![Market approach in Godot](images/arrival.png)
![Abbey approach](images/abbey.png)
![Mill](images/mill.png)

## Construction

The relief is a fixed height field. [The offline bake](../game/bake_vale.gd) reshapes the original valley into a market terrace and a raised eastern escarpment. Run `godot --headless --path game --script bake_vale.gd` only when editing that source. Rendering, walking and collision use the same samples. The N key no longer regenerates the world. Fine vegetation and field stones use repeatable scatter.

The abbey, market row, bridge, mill and cascades have fixed positions. The buildings are exteriors with approximate collision. The merchants reuse caster meshes and have idle poses only. They are scenery. The waterwheel and falls are visual effects.

## Texture sources

[Poly Haven CC0 assets](https://polyhaven.com/license) include [Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08), [Grass Path 2](https://polyhaven.com/a/grass_path_2), [Rock Face 03](https://polyhaven.com/a/rock_face_03), [Wood Table 001](https://polyhaven.com/a/wood_table_001) and [Rough Plaster 03](https://polyhaven.com/a/rough_plaster_03). The ground blends 1K color, normal and roughness maps.

## Performance

A local 120-frame check at 1920 × 1080 on the RTX 3050 Laptop GPU averaged 55 FPS in the market survey and 49 FPS with a full Sunfire plume held on the sentinel. Both use a stationary camera. These are short rendering samples with a 60 FPS target. Run `godot --path game --script verify_valley.gd -- --benchmark` and `godot --path game --script verify_fire.gd -- --benchmark` separately.

## Original concept board

![Three alternative approaches to the bridge](images/sanctuary-concepts.png)
