# Gemcore geode

[Comparison](cmp.png) · [Front](preview_front.png) · [Three-quarter](preview_34.png) · [Burst](preview_exploded.png) · [Mask](preview_mask.png)

## Godot handoff

Import geode.glb with +Y up, the front facing +Z. Bounds are centered at zero and measure 2.00 × 1.83 × 1.26 game units along X, Y, Z. The scale follows the game brief. All nine nodes have identity rotation and unit scale. Show Whole alone initially. Swap it for Chunk0 through Chunk7 at the last hit. Both sets occupy the same surface in the file.

Use the Rind base texture for albedo. **Disable vertex color as albedo** on Whole. Its COLOR_0 contains shader data, so a generic glTF viewer that multiplies vertex color into albedo can show black, red and green. Read COLOR.rg in the custom shader for the fallback. The full texture resolves finer veins than vertex interpolation.

The separate 1024² geode_mask.png uses UV0. Sample as linear data without sRGB conversion. Red follows the mineral deposits with a soft edge of about 0.008 units, close to the texel scale. Green is computed from shortest 3D distance to the actual exterior split segments, peaking at 1 on the line and reaching 0 at 0.08 units. Blue is unused. Filtering can reduce peaks between texel centers.

Rind uses six padded UV charts. Each chunk inherits its exterior triangles, UVs and shading normals. Break has independent planar projections in UV0 on the internal faces, intentionally reusing texture space. Both materials embed JPEG base color, tangent normal and roughness maps. Rind is 1024² and Break is 512². Read roughness from green. Rind targets 0.88, mineral 0.50.

## Rest origins and geometry

Whole is at (0, 0, 0). Each closed solid rotates around its volume centroid. Coordinates below are in glTF space.

| Node | X | Y | Z | Volume |
|---|---:|---:|---:|---:|
| Chunk0 | -0.490907 | -0.534385 | 0.211041 | 0.1685 |
| Chunk1 | 0.200375 | -0.461571 | 0.30293 | 0.2100 |
| Chunk2 | -0.001484 | -0.554539 | -0.248044 | 0.3735 |
| Chunk3 | 0.60294 | -0.210514 | -0.027927 | 0.3172 |
| Chunk4 | -0.347881 | 0.19902 | 0.242442 | 0.3759 |
| Chunk5 | 0.365161 | 0.326171 | 0.222692 | 0.1977 |
| Chunk6 | -0.535573 | -0.02117 | -0.198949 | 0.3397 |
| Chunk7 | 0.106142 | 0.33175 | -0.236376 | 0.3443 |

Whole has 35,630 triangles. The eight chunks total 42,438 triangles. The GLB is 4,452,836 bytes (4.45 MB), including six JPEG maps. The PNG mask stays separate.

The rind has 850 recessed mesh pits with irregular rims. Their centers were inset by 0.024 to 0.068 units, about 1.3 to 3.7 mm at the sheet's 11 cm width. Smaller pores and the slight rise along the veins use the tangent normal map. Some mineral branches follow the actual fracture edges, while others cross them.

Eight scattered seeds define Voronoi cells in a cube. The entire partition is rounded and deformed together. Each shared interface gets a single triangulation with stepped displacement, used in reverse winding by its neighbor. Break uses a lighter granular surface with fine pits and additional relief in the normal map.

Blender 5.2 reimport matched every exterior triangle and its UVs. Maximum corresponding vertex separation was 7.53e-08 units, also bounding the distance over each matched triangle. All 3,404 internal triangle pairs matched with opposite winding. Closed-edge, volume, bounds, centroid and nonincident triangle intersection checks passed with zero crossings. See [verification.log](verification.log).

## Reference differences

The silhouette, veins, pores and fragment shapes are procedural approximations. The burst render uses individually spaced and rotated pieces for a clear eight-piece silhouette, with larger offsets than a uniform 0.6-unit push. The exported nodes remain assembled. Previews use warm Cycles lighting. Godot runtime shading and phone performance were not tested.

## Rebuild

Run python textures.py with NumPy and Pillow to generate surface.npz, maps and the mask. Keep common.py, cells.py, distance.py and bake.py alongside it. Run Blender 5.2 headless with -b --factory-startup --python-exit-code 1 -P script.py to build, export and render via render.py. Run python compare.py to make cmp.png. Run Blender with the same flags and -P verify.py to validate the exported file.
