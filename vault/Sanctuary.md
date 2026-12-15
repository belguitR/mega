# The Fallen Sanctuary

**Concept art for review.** The current playable build still uses Summer Vale. The next environment is one handcrafted map with fixed landmarks and no seed changes.

![Three alternative approaches to the bridge](images/sanctuary-concepts.png)

## Recommended composition

- **Top · Sun Abbey** sets the light and skyline. Use warm limestone, a cliffside cathedral, gold banners and waterfalls against cool mountain haze.
- **Middle · Crown March** gives the riverbank a purpose. Cluster timber homes, a working mill, merchants and travelers beside the bridge. Leave a clear path to the crossing.
- **Bottom · Drowned Cloister** frames the training area. Keep broken arches and dark foliage behind orange fire and violet gravity so both spells read in daylight.

## In-engine review

Compare the same shoulder-height view at spawn, on the bridge and in the clearing. Check the target silhouette and walking route at a glance. Inspect stone, wood and cloth at arm's length. Check that collision follows the walkable steps and arches and that loose fragments settle on the ground.

Measure frame times at 1080p on the laptop RTX 3050 while walking and casting at full heat. Aim for 60 fps, or 16.7 ms per frame. Start with one shadow-casting sun, distance-based detail and instanced foliage. Keep measured results separate from this target.
