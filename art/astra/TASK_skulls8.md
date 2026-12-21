# Skulls — fix 8: lichen

Same branch `astra-skulls`, same rules as before. Report: add a section "Правка 8 — лишайник" to
`art/astra/REPORT_skulls.md` with the start time. **Hard stop 2 hours after you start**; commit after each step. When
done, stop. Only lichen — do not change moss, plants, butterflies, crystals, bone or rock.

The owner looked at the skulls on rock live: everything is fine except **lichen**. See `art/astra/skull_lichen_owner.png`
(Raven Skull with alexandrite on rock): the lichen is flat yellow blotches painted on the rock, "just some stains".
It does not read as a living thing.

Lichen is drawn by the shared life bed (`godot/scripts/astra/life_moss.gd` with `crust`, `godot/shaders/astra/life_bed.gdshader`),
so the same lichen is on your stones too — fix it there, for every stone and skull.

What lichen is (look at photos of Xanthoria, Rhizocarpon map lichen, Parmelia, Lecanora on rock):
- **A rosette that grows outward**: lobes at the edge, small fingered or rounded, slightly raised and curled; older and
  darker, cracked into tiny areoles in the middle; sometimes the centre died away leaving a ring.
- **Relief and light**: a crust a fraction of a millimetre thick — it catches light at the lobe edges, casts a hairline
  shadow, never a flat decal. Fruiting cups (apothecia) — small discs with a rim, darker or more orange, in the older
  middle.
- **Colour by kind, rolled per stone**: sunburst orange-yellow (Xanthoria), map-lichen yellow-green with black borders
  between colonies, grey-green leafy (Parmelia), pale grey-white crust (Lecanora). Not one flat yellow.
- **Where it grows**: on exposed, light-facing rock, colonies touching and merging, smaller ones around a big one;
  avoids crevices (moss lives there). Size of a colony — a few percent of the rock's width, several per patch.
- On loose skulls the small lichen patch on bone follows the same look.

## Done when (then stop)
- `art/astra/lichen_fix.png`: before/after on the same seeds — the skull in the owner's screenshot, 3 more on-rock
  skulls with lichen, 2 loose skulls with a lichen patch, 3 of your stones with lichen (quartz, garnet, pyrite); plus 2
  close-up cards zoomed on lichen.
- Report: what changed, cost (life layer time, triangles), what is still weak.
- `astra_time.gd` on human and wolf wrappers for 2 minerals, seeds 1–12, no errors.
- One more polishing round. Commit. Then stop.
