# Common module `common/rutile` — how a species connects it (22.12)

The rock crystal's threads, lifted out of `quartz.gdshader` / `quartz_cluster.gd` (its picture is the same to the pixel). Do not edit the
module: a species only sets it up. Files: `scripts/astra/common/rutile.gd`, `shaders/astra/common/rutile.gdshaderinc`.
Picture: `art/rutile_module_beryls.png` (a trial on emerald and aquamarine; their branches were not touched).

**Script**, where the gene's uniforms are bound (its own random stream — other genes and seeds do not move):

    const Rutile := preload("res://scripts/astra/common/rutile.gd")
    Rutile.bind(mat, sd, lead.frame, height, hand, {metal="gold",thick=1.3,width=0.9})

`frame` — the lead prism's axes, y along it; `height` — in the prism's radii, foot at y = 0; `hand` — ±1.
Settings: `metal` gold | copper | dark | silver, `density` 0..1, `thick` ×, `tilt` × (how far the fan spreads), `low` / `high` (the part of
the height it fills), `side` (across, in radii), `width` (× across and in depth: under 1 for a slender prism).

**Shader**: include it, then in the gene's branch (p, d — the refracted ray inside the prism, radius about 1, p.y from 0 at the foot):

    #include "res://shaders/astra/common/rutile.gdshaderinc"
    vec4 thread = rutile(p, d, reach, pixel, frame, 0.36);
    body = mix(body, thread.rgb * <the species' own tint of depth>, thread.a);

What the trial used (13 seeds of emerald with the gene, 10 of aquamarine: seen on every one):

- **Emerald**: `p` is centred, so pass `p+vec3(0,h,0)`; `height = lead.half*2.0`; tint `exp2(-dye*min(0.17,0.25*reach))`;
  `{metal="gold",thick=1.3,width=0.9}`. Goes: `rutile_spray`, `needles_a/b`, their binding in `_window`.
- **Aquamarine**: `p.y` is 0..h already; `height = lead.height`; tint `exp2(-absorption*reach*0.15)`; `{metal="copper",thick=1.3,width=0.85}`
  (copper is told from the blue at sight). Goes: `tubes`, `sample_id` if nothing else uses it.

Keep their own look (accepted): smoky `smoky_inside.spray`, amethyst `ink_needles`, alexandrite `copper_rain`.
