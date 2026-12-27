# Fossil Fern · split-plane data

- **Digital Atlas of Ancient Life, Cornell University, CC0**. The museum fossil scans supplied with this task are the source of `fern`, `eremopteris`, `ginkgo`, `redwood`, `calamites` and `lepido`. The Maidenhair arrangement combines fan impressions from the ginkgo and a branching section of Eremopteris. It is an interpretation, not a scan of Adiantum.
- **ffish.asia / floraZia.com, CC0**. [Asian Royal Fern, Osmunda japonica](https://sketchfab.com/3d-models/86c2963c7e4c4f719caf11f70d025b66) from `assets/specimen/fern3d` (both fronds, including the 3D casts) and the young Osmunda and western bracken from `assets/astra/life/shoots` (curl_a, curl_b, bracken_a, bracken_b, bracken_c).
- Palm, Annularia and insect are existing game prints in [fern_prints](../../specimen/fern_prints/CREDITS.md). Their textures are referenced in place.
- The bed also uses the project's **Poly Haven** CC0 rock face scan.

The game reads R as coverage, G as relief and B as local mineral variation. Rebuild with `art/astra/proval/fern/bake.py`, import the PNG files with mipmaps, then run `art/astra/proval/fern/pack.gd` headlessly. The packed resources retain a 48×48 CPU footprint, a reference to the original texture and, for the two adult fronds, the scanned vertices and triangles.
