# The Fallen Sanctuary

The playable map combines the first two panels below. Follow the cobbled market road to the bridge. The mill is on the right, with the falls beyond it. Use V and 1–5 for fixed camera views.

![Market approach in Godot](images/arrival.png)
![Abbey approach](images/abbey.png)
![Mill](images/mill.png)
![River escarpment](images/falls.png)

## Construction

The relief is a fixed height field. [The offline bake](../game/bake_vale.gd) reshapes the original valley into a market terrace and a raised eastern escarpment. Run `godot --headless --path game --script bake_vale.gd` only when editing that source. Rendering, walking and collision use the same samples. The N key no longer regenerates the world. Fine vegetation and field stones use repeatable scatter.

The abbey, market row, bridge, mill and cascades have fixed positions. The buildings are exteriors with approximate collision. Four vendors greet shoppers at the stalls. Four shoppers follow short routes, yield to the player and stop to browse. They use a lighter version of the caster skeleton. These ambient characters have no trading or damage system. The waterwheel and falls are visual effects.

## Lighting and materials

The sky samples [Qwantani Late Afternoon](https://polyhaven.com/a/qwantani_late_afternoon_puresky), a 2K CC0 panorama. The sky shader aligns its solar disc with the moving directional light. The same direction drives river highlights. Charging Gravity shifts the sky, fog and lighting together. Damp patches on the cobbles catch low sun between the bridge shadows.

## Texture sources

[Poly Haven CC0 assets](https://polyhaven.com/license) include [Cobblestone Floor 08](https://polyhaven.com/a/cobblestone_floor_08), [Grass Path 2](https://polyhaven.com/a/grass_path_2), [Rock Face 03](https://polyhaven.com/a/rock_face_03), [Wood Table 001](https://polyhaven.com/a/wood_table_001) and [Rough Plaster 03](https://polyhaven.com/a/rough_plaster_03). The ground blends 1K color, normal and roughness maps.

The oak trunks use [Jolcham oak bark](https://polyhaven.com/a/jolcham_oak_bark_01). The rock and verge meshes are derived from [Boulder 01](https://polyhaven.com/a/boulder_01), [Fern 02](https://polyhaven.com/a/fern_02), [Gazania](https://polyhaven.com/a/flower_gazania) and [Heliophila](https://polyhaven.com/a/flower_heliophila). All are from the same CC0 collection. To rebuild those meshes, extract the 1K glTF downloads under test-results/ASSET_ID/ with their textures and run `blender -b --factory-startup -P art/botany.py`. The shipped meshes are already optimized.

## Performance

A local 120-frame check at 1920 × 1080 on the RTX 3050 Laptop GPU averaged 51 FPS in the market survey and 46 FPS with a full Sunfire plume held on the sentinel. Both use a stationary camera. These are short rendering samples with a 60 FPS target. Run `godot --path game --script verify_valley.gd -- --benchmark` and `godot --path game --script verify_fire.gd -- --benchmark` separately.

## Original concept board

![Three alternative approaches to the bridge](images/sanctuary-concepts.png)
