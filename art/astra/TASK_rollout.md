# Common modules rollout — native gold

A task on branch `astra-gold`. Rules of `art/astra/TASK.md` hold. A Russian note **"Общие модули"** at the top of
`art/astra/REPORT_gold.md`. Hard stop: 3 hours after you start; a budget may stop you earlier — commit after each step. When
done, stop.

Several common genes and parts were built and approved on one species each, as prototypes. Now every species gets
them the same way. The prototypes live in sibling worktrees (other branches of this repository) — read them there,
port them here (copy the shared files under `scripts/astra/common/`, `shaders/astra/common/`, and wire them in the way
each prototype's report says). Do not edit the sibling worktrees.

- **Living anomaly** (tendrils like ink in water, a breathing core, a rare colour wave) — `C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees\astra-smoky`,
  shared include `godot/shaders/astra/common/eclipse.gdshaderinc`; how to switch it on: top of `art/astra/REPORT_smoky.md`.
- **Enhydro variety and pockets along the axis** — `C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees\astra-amethyst`, `godot/scripts/astra/common/enhydro.gd`;
  top of `art/astra/REPORT_amethyst2.md`.
- **Wave 2** (rainbow film by area with the share in the label, e.g. "Rainbow film 63%"; one **Phantom** gene with
  variations — chlorite/green ghosts fold into it, no separate chlorite gene; zoned; floater; living druse; coral;
  our bubbles; `atypical` rare again at 5–8%, ordinary layouts are looks with no chip and no price) and the **life
  bridge** (our moss, plants, mushrooms and butterflies on your rock, our sizes, butterflies landing mostly on rock
  and plants, never inside anything) — `C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees\astra-quartz`; top of `art/astra/REPORT_quartz.md` (sections
  «Вторая волна генов», «Вторая волна: правка 1», «Жизнь на камне», «Жизнь на камне: правка 1») and its table of what
  each species should do.

For native gold: Gold is opaque metal: no inner phantom, no zones in glass, no enhydro. Rainbow film = your Peacock film, by area, label with the share. Floater = a gold crystal/nugget grown free without rock where it makes sense (river gold already has no rock). Living druse = small gold octahedra growing out of the rock on a tap. Anomaly: on metal, your own colour of it, with the shared motion if it reads on metal; if it cannot read on opaque gold, leave anomaly off and say so.

On a sceptre (a head on a stem), the anomaly and its living motion cover the **whole** crystal — the stem too, not only the head.

Keep everything the owner already accepted on this species as it is.

## Done when (then stop)
- A sheet `rollout_gold.png`: each new or changed gene on 2–3 seeds in the game card, 4 seeds mixing 4–5 genes,
  2 seeds with the life layer on.
- Frequencies over 1–2000 seeds: each gene's share; `atypical` within 5–8%.
- `astra_time.gd name=gold seeds=1-48`, one run, no errors; the life layer's cost on 48 seeds. Commit.
