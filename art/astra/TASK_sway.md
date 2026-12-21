# Living things answer the hand

A task on branch `astra-sway` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_sway.md` and a short before/after video or frame strip of a turned stone. Hard stop 2 hours after
you start; commit after each step. Do not open Godot windows other than for your shots.

The owner asks: ferns, flowers, seaweed and the other living things on a find stand frozen while the stone is
turned — stone and plants behave as one rigid cast. Give the living things a small response to the stone's motion
when the player turns it, so the hand feels what is rock and what is alive. **It must feel restrained: life is felt,
but it never pulls attention from the find.** How they move — what answers, how strongly, how it settles, what
stays still — is your call. Stiff things (mushrooms, moss, lichen) may stay as they are if that reads truer.

Where: our life layer on your stones and on ours — `godot/scripts/astra/our_life.gd` and its helpers, the shaders
that draw the plants (`godot/shaders/fungi_model.gdshader` and the flora/fern/sea-life ones it shares with the
game). The card's stone turn lives in `godot/scripts/specimen/spec_view.gd` (`spin_v`, the finger drag, the throw):
you may add the smallest hook there that passes the motion out; describe it in the report. One shared mechanism,
not per species. Cost on the phone: near nothing (no per-frame CPU over all plants).

Checks: no script errors; a finger turn and a throw on a few stones with ferns, flowers, seaweed (a sea-floor fossil)
and mushrooms; the idle drift of the card must not set things moving all the time.

## Added: butterflies sitting on flowers
From time to time a butterfly lands on a flower (and on other living things). When that flower answers the hand, the
butterfly must stay on it — move with its perch, not hang in the air where the flower was — or, if the turn is
strong, take off, as a startled butterfly would. Your call which and when; check both on a stone with a butterfly on
a flower.
