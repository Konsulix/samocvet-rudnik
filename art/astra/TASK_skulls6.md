# Skulls — iteration 6: the owner's gene decisions and partial bone coats

Same branch `astra-skulls`, same rules as `TASK_skulls.md` … `TASK_skulls5.md`. Report: add a section "Итерация 6" to
`art/astra/REPORT_skulls.md` with the start time, keep it current. **Hard stop 3 hours after you start**; commit after
each step. When done, stop. Do not change crystals, feathers or growth unless a point below asks for it.

The owner looked at iteration 5 live in the inventory and decided what is a gene and what is only a look.

## 1. Chips (genes on the card) — the owner's decisions
- **Ordinary bone is not a gene**: no "Bone" chip.
- **The beast is not a chip** ("Human", "Wolf"…): it belongs in the find's name. Expose
  `static func title(seed_v: int, opts := {}) -> String` returning e.g. "Wolf Skull", "Skull" (human), and set it on the
  root as meta `astra_title` (the game will use it; do not edit the game's card code).
- **Layouts — no chip, no gene** (keep the looks, just no chip): Open suture (seam), Plume, Star sockets (iris),
  Violet scar, Twin lenses, Twin spires, Aureole (halo), Crystal teeth.
- **Bite down** (`maw`) keeps its chip (an achievement lives on it).
- **Blood star — remove** (it would fight the legendary "star heart" effect). Garnet keeps its grains.
- **Vault window** is fluorite's ordinary hopper — use the key and chip your fluorite species uses for its hopper form.
- **Vault sceptre** is the common `scepter` gene — key and chip as in your quartz species.
- **Morion comb** — morion is smoky's colour gene: key `morion`, chip "Morion" as in your smoky species; the comb
  itself is just a layout.
- **Inner tide** — the skull's own gene (not enhydro), keep. **Marrow pulse** — keep.
- Iceland spar, Pyrite sun, Wire curls — keep as the species' own forms, with the keys/chips your calcite, pyrite and
  gold species use for them where they exist.
- The mineral chip stays ("Quartz", "Fluorite"…).

## 2. Bone coats cover a share of the skull, not all of it
Now copper, silver, gold (and the others) usually cover the whole skull, and gold falls far too often (~16%).
- **Every coat** — nacre, gilt, kintsugi, glass, agate, opal, pyrite, geode, copper, silver, gold — covers **a share**
  of the skull, rolled per find, new key `skin_k` 0–1 (feathers already have `feather_k`; keep it as is). The coat
  spreads organically from a place that makes sense (the break bed, the sutures, the crown, a socket, the base) and the
  rest stays bone; the edge between coat and bone is a real transition (metal flowing into cracks, opal replacing bone
  grain by grain, a mineral front), never a painted line.
- Shares from ~20% to ~95%; **a full coat (100%) in at most ~10% of that coat's finds** — rare and special.
- Chip shows the share: "Silver 63%", and a full one simply "Silver" (or your better word for a whole cast skull).
- Equalise the coats: gold no more often than the others. Keep the `skin` key and its values (achievements: Three
  Kingdoms needs copper, silver, gold; another needs all twelve kinds).
- Marrow pulse and inner tide still work on partly coated skulls.

## Done when (then stop)
- `art/astra/skulls6_coats.png`: game cards — each of the 11 coats at a low, a middle and a full share (human or wolf,
  different minerals); a row of the same skull at skin_k 0.25 / 0.5 / 0.75 / 1.0.
- `art/astra/skulls6_chips.png`: 12 ordinary finds showing the new chips (no layouts, no beast, no Bone; name with the
  beast via `astra_title`).
- Report: chip list (key → chip, real/fantasy), coat shares over 2000 seeds (`genes()`): per coat count and full-coat
  share.
- `astra_time.gd` on human and wolf wrappers for 3 minerals, seeds 1–12, no errors; worst build < 1 s.
- One more polishing round after you think it is done. Commit. Then stop.

## Added by the owner while you work
- The coat chip names the bone in full: **"Silver bone 63%"**, "Opal bone 40%", "Gold bone" (full coat), "Nacre bone",
  "Kintsugi bone", "Glass bone"… — never just "Silver". (Feather chips stay "Magpie feathers" etc.)
- Feathers too: the share `feather_k` stays random as now, and the chip shows it — **"Magpie feathers 60%"**; "Fully
  Fledged" stays as its own chip at ≥ 75%.
