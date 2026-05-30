# realgame

A procedural 3D terrain demo built with **Godot 4.6** (Forward+ renderer).

Generates a realistic mountain landscape at runtime from layered noise — peaks,
ridgelines, and valleys — with altitude/slope-based vertex coloring, a procedural
sky, sun, fog, and a free-fly camera to explore it. No external assets required.

## Run

Open the folder in Godot 4.6+ and press Play, or from the CLI:

```sh
godot --path .
```

## Controls

| Input            | Action          |
|------------------|-----------------|
| `W` `A` `S` `D`  | Move            |
| `E` / `Q`        | Up / Down       |
| Mouse            | Look            |
| `Shift`          | Sprint (4×)     |
| `Esc`            | Release mouse   |

## How it works

| File                   | Role                                                          |
|------------------------|--------------------------------------------------------------|
| `scenes/Main.tscn`     | Wires terrain + sun + camera + environment                   |
| `scripts/Terrain.gd`   | Heightmap mesh from `FastNoiseLite` (FBM), vertex coloring   |
| `scripts/FlyCamera.gd` | WASD/mouse free-fly camera                                    |
| `default_env.tres`     | Procedural sky, fog, ambient, tonemap, SSAO                   |

The terrain mesh is built in `Terrain.gd` by sampling fractal Brownian-motion
noise on a grid, then emitting two triangles per cell with per-vertex color and
planar UVs (so PBR textures can be added later). A `ConcavePolygonShape3D`
collider is generated so the surface is solid.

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
(height range ~13–97 m), explorable with the fly camera.

Known limitation: terrain coloring is currently muted by the blue ambient sky
light — the green/rock/snow bands read greyer than intended. Brightening the
palette is a planned follow-up.
