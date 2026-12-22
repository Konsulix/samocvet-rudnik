# Last touch before the build: 12 minutes

`astra-main` is merged (heat in `gem_carve.gdshader` — keep it). `_specialise` now goes through `program()` / `ShaderFiles` (baked for the phone, warmed) — keep
that shape: a new define must depend only on the key set and `sid`, and be in the name `program()` returns. **TIME LIMIT 12 minutes, commit after each, stop.**

Everything else is excellent. Seen on phone cards, face on, these fall behind:
1. **Phantom in garnet** (337, 408, 566; 10% of garnets): a flat orange coin with a woolly rim lying on the table. In the rough it is a glowing amber *heart*
   deep in the red — volume, facets of an older crystal, light from within.
2. **Phantom in calcite** (163, 190, 267; 24% of calcites): a paper rhombus with a frame. I have switched it off (`SKIP` in `gem_inside.gd`); if you make it a
   joy, take it out of `SKIP`; if not, leave it there.
3. **Zoned**: emerald 176 — the rough goes green to blue, the gem green to colourless; quartz 7 — the zones can hardly be seen in the gem; cuprite 62 and
   calcite 155 — check that the second colour is that rough's.

Shots: `bash art/gem_genes/cards.sh art/gem_genes/_p6 garnet:337 calcite:163 …` then `python art/gem_genes/sheet.py art/gem_genes/_p6 <out.png> "garnet_337:Phantom" …`
(rough / gem now / with genes, as the phone card shows them). Gems without genes stay to the pixel (`same.py`). Three lines on top of the report.
