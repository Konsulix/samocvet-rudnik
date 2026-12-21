# Notes after build 128: richer life, our butterfly flight, more solar flares

A task on branch `astra-fix129` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_fix129.md` with a before/after sheet `art/astra/fix129_check.png`. Hard stop 3 hours after you
start; commit after each item. Do not open Godot windows other than for your shots.

The owner played build 128 on the iPhone. He loves the planets. Three notes.

1. **Life is too sparse.** Our life layer on your stones (`our_life.gd`, `life_plants.gd`, `life_survey.gd`) grows
   now, but on most stones there is little or nothing, and a rolled kind often gives one tiny tuft (a fluorite had
   chips Ferns, Flowers, Mushrooms — one small fern, one little flower, no visible mushroom). The owner thinks the
   placing rules are too strict. Measure first, on all nine species: per kind, how many places the survey offers,
   which check throws how many away (distance to crystals, slope, room for full size, triangle budgets, anything
   else), how many plants grow. Then loosen the checks that throw away most while saving little: a rolled kind must
   read as a group (a clump of ferns, a patch of flowers, a little troop of mushrooms), as on our old builder — and
   still no growing into crystals, no floating, no roots in the air. A chip only for a kind that grew visibly; a
   kind with no room grows nothing and has no chip. Report the numbers before/after.
2. **Butterfly flight: take ours.** The rhythm of our butterflies' flight (`SpecButterfly.Fly`: a push on each wing
   beat, fluttering from point to point, glides between) felt better; yours are a little jerky. Your landing places
   are good — keep them. Fly your butterflies with our flight (or match its rhythm exactly), land them on your
   places, and keep your new behaviour: a butterfly on a flower moves with the flower and takes off on a sharp turn.
3. **The Sun: a few more flares, out of step.** Now one event every 4–9 s. Let several happen at different places
   and overlap now and then, not in a beat — more alive, not busier than a calm sun. Your call how many.

## 4 (added): the planet too small in a big crystal
On a big honey calcite (a long crystal across the whole card) Earth & Moon came out a speck — Earth a few pixels,
the Moon barely seen. The size follows the clear window of the host crystal; in a large crystal it must read on the
card. Set a lower bound by the card (the planet's share of the stone's frame on screen), still inside the window and
keeping its margins. Check the biggest crystals of each species.

## 5 (added): anomaly falls too often
By 1500 seeds per species: garnet 8.0%, gold 7.8%, pyrite 7.6%, smoky 7.2%, fluorite 6.3%, quartz 5.5%,
alexandrite 4.5%, calcite 4.4%, amethyst2 2.1%. The owner's rule: **no more than 5% on any species** — thin those
above 5% down to 5%; leave those below as they are. One shared place if you can, without shifting the random
streams of the other genes (thin it with its own roll). Report the new shares on the same 1500 seeds.
Note: the owner sees the anomaly (the ball with tendrils inside) on about a quarter of the stones in play, far
above these chip counts. Count by what is drawn, not by the chip: the anomaly look may be drawn without the
"anomaly" key (another gene, a phantom style, a core, the admin path, the game wrapper). Find every path that draws
it and make the drawn share ≤5% per species; report how you counted.
