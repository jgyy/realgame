# realgame

A procedural 3D terrain demo built with **Godot 4.6** (Forward+ renderer).

Generates a realistic mountain landscape at runtime from layered noise — peaks,
ridgelines, and valleys — with altitude/slope-based vertex coloring, a procedural
sky, sun, and fog. You explore it on foot as a first-person walker that stands on
the terrain under gravity. No external assets required.

## Run

Open the folder in Godot 4.6+ and press Play, or from the CLI:

```sh
godot --path .
```

## Controls

| Input            | Action          |
|------------------|-----------------|
| `W` `A` `S` `D`  | Walk            |
| `E` (Space)      | Jump            |
| Mouse            | Look            |
| `Shift`          | Run (2.2×)      |
| `Esc`            | Release mouse   |

## How it works

| File                   | Role                                                          |
|------------------------|--------------------------------------------------------------|
| `scenes/Main.tscn`     | Wires terrain + sun + player + environment                   |
| `scripts/Terrain.gd`   | Heightmap mesh from `FastNoiseLite` (FBM), vertex coloring   |
| `scripts/Player.gd`    | First-person `CharacterBody3D` walker (gravity + collision)  |
| `default_env.tres`     | Procedural sky, fog, ambient, tonemap, SSAO                   |

The terrain mesh is built in `Terrain.gd` by sampling fractal Brownian-motion
noise on a grid, then emitting two triangles per cell with per-vertex color and
planar UVs (so PBR textures can be added later). The material is **double-sided**
(`cull_mode = CULL_DISABLED`) — an open terrain strip exposes back faces at
grazing angles, which would otherwise be culled and appear see-through. A
`ConcavePolygonShape3D` collider is generated so the player can stand on it.

The player spawns just above the surface (y≈48, terrain peak at origin ≈46 m).
Spawning far above would let the capsule build up speed and **tunnel** through
the thin concave collider in a single physics step — Godot does not do
continuous collision detection by default.

## Tuning

Edit the exported vars on the **Terrain** node (or the defaults in `Terrain.gd`):

| Var            | Default | Effect                                          |
|----------------|---------|-------------------------------------------------|
| `height_scale` | 140     | Peak height (vertical relief)                   |
| `size`         | 400     | World size per side, in meters                  |
| `resolution`   | 256     | Mesh detail; vertices = `(resolution + 1)²`     |
| `noise_seed`   | 1337    | Change the entire landscape                     |

Noise character (octaves, frequency, lacunarity, gain) lives in
`_configure_noise()`; the lower the `frequency`, the broader the mountains.

## Status

Working: loads with zero errors on Forward+, generates varied mountain terrain
(height range ~13–97 m), explorable on foot. The player spawns and stands stably
on the surface (verified: settles at ~46.7 m at origin, where terrain ≈46 m) and
the terrain renders solid from all angles.

Known limitations:
- `is_on_floor()` does not latch on the concave terrain collider even though the
  capsule rests on it (a known capsule-on-trimesh quirk). Walking, looking, and
  standing work; **jump currently won't fire** until this is resolved.
- Terrain coloring is muted by the blue ambient sky light — green/rock/snow bands
  read greyer than intended.

