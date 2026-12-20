# Common genes, wave 2 (prototype on rock crystal)

A task on branch `astra-quartz`. Rules of `art/astra/TASK.md` hold. A Russian note **"Вторая волна генов"** at the
top of `art/astra/REPORT_quartz.md`. Hard stop 21:30; a budget may stop you earlier — commit after each step. When
done, stop.

The owner checked your seven species against the genes our old generator had. Some common genes are missing. These
are **common genes**: build each as a shared module (next to `scripts/astra/common/`, `shaders/astra/common/`) with a
small set of parameters, try it on rock crystal, and write in the report exactly what each other species
(smoky, amethyst, gold, alexandrite, calcite, pyrite) must add to use it. Each species will later keep its own look
of the gene under the same name. Fantasy geology: need not be real, must not look like a toy.

1. **Rainbow film — one gene, by area.** Our old generator had two genes for one thing: *rainbow film* (a thin
   iridescent film on some faces, seen at angles, common) and *aurora* (the whole crystal in strong rainbow, rare).
   Make them one gene, **rainbow film** (key `irid`), whose area varies: most finds a few patches on a few faces,
   rarely the whole crystal blazing. Store the share as a number (`irid_area`, 0–1) so the price can follow it; the
   card label stays "Rainbow film".
2. **Phantom** for rock crystal (it only has the chlorite one now). Same key `phantom`.
3. **Zoned** (key `zoned`): colour or clarity zones in the crystal; on rock crystal e.g. a milky foot, smoky bands,
   a faint tinted tip.
4. **Floater** (key `floater`): a crystal grown free in clay — no rock at all, terminated at both ends, often with a
   few small crystals grown onto it. Rock spots, companion slot, weight must be honest (no rock).
5. **Living druse** (key `sprout`): on a tap on the card small crystals of the find grow out of the rock in a few
   pulses, glow faintly and go back. Read how our version does it (`godot/scripts/specimen/spec_view.gd`, `_sprout`;
   the builder part in `specimen_builder.gd`, search `sprout`) and make yours on your rock and your crystal bodies.
   Rare (about 5% of finds on rock).
6. **Coral** (key `coral`): a small growth of coral on the rock, among or under the crystals — yours to design.
7. **Bubbles** (key `bubbles`): take **ours** as they are (glass beads on the rock: `spec_accents.gd`, search
   `bubbles`) and grow them through the life bridge you made for our layer, on your rock spots.
8. **Atypical must be rare again.** On your species `atypical` now shows on half the finds or more (smoky 72%) because
   ordinary layouts were labelled atypical. In our game it was ~6% and costly. Keep `atypical` for the genuinely odd
   ~5–8%; the ordinary layouts and compositions are just looks, with no chip and no price. Fix it on rock crystal and
   write how the others should do the same.

Gold flecks are not wanted. Colour clouds = your *iris veil* (keep that name).

## Done when (then stop)
- A sheet `wave2_quartz.png`: each new gene on 3 seeds in the game card, plus 4 seeds mixing 4–5 genes.
- Frequencies over 1–2000 seeds: each gene's share; `atypical` within 5–8%.
- `astra_time.gd name=quartz seeds=1-48`, one run, no errors. Commit.
