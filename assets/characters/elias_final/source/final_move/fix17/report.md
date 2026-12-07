# fix17 in-between preview corrections — 2026-11-15

Offline preview only. No changes to game/ or fix16/, network, image generation, browser, computer-use, commits, pushes or branch switches.

## Result

Overall acceptance:**Some checks failed.** Weapon connections passed. Six frames still exceed the ±4 brightness tolerance, as shown below.

Import preview, timing and measurement functions from fix16/build_fix16.py and reuse saved color inputs, material masks and pose data. Change only the references for jr1/jr2/ja1/rsA/rsB/stA and the weapon positions for stA/stB.

## Brightness

Each reference pools pixels of the same material from the two specified neighbors, weighted by pixel counts rather than treating two means as distributions. Use frozen fix6 labels for L1/L2/L3 and fix15 labels for F1. Run/stop neighbors use the original tone-before/body inputs and classifier. Sample only surviving body pixels, excluding weapons and transparency. The six new frames retain fix16 labels, inputs and head_box.

Run the full original tone_correct.correct defaults, including the dark clothing brightness cap, face protection, palette mapping and hair treatment. Only the reference returned by idle_reference changes. No global brightening, parameter changes or reclassification.

Use fix16 mean brightness: all visible alpha>0 pixels including the weapon, Y=0.299R+0.587G+0.114B. The target is the average of the two neighboring frame means.

| Frame | Reference | fix16 brightness | fix17 brightness | Neighbor mean target | Difference | ±4 |
|---|---|---:|---:|---:|---:|---|
| jr1 | L1 + L2 | 78.1907 | 78.2393 | 86.4502 | -8.2110 | Fail |
| jr2 | L2 + L3 | 80.1954 | 80.2037 | 87.9222 | -7.7185 | Fail |
| ja1 | L3 + F1 | 80.5994 | 80.8888 | 87.6797 | -6.7909 | Fail |
| rsA | rs1 + rs2 | 74.6279 | 74.4335 | 80.6608 | -6.2273 | Fail |
| rsB | rs2 + rs3 | 75.5414 | 75.5341 | 81.6629 | -6.1288 | Fail |
| stA | st1 + st2 | 73.1774 | 73.0488 | 80.4672 | -7.4184 | Fail |

Changing the material reference alone cannot guarantee a whole-frame mean match. Across six neighbor groups the dark clothing reference means are 53.93–55.09, versus 55.14 for original idle; all leather references are also darker than idle. A brighter whole frame need not have brighter individual materials. The original dark clothing cap still maps overly bright pixels to a shade near source brightness minus 12, affecting 732, 452, 458, 726, 629 and 887 pixels respectively. Material proportions differ as well. Following "change only the reference, leave the algorithm and material masks alone", the failures remain recorded. tone-reference.json stores pooled distributions; build-state.json stores mappings and capped pixel counts.

## Braking weapon

Use the fix16 distance ordering, widening search to ±6 px only for stA/stB. Stop at the first position passing original connection assertions. Neither frame needed the fix10 trimming fallback. Positions are pixels from the top-left of the 200×175 canvas.

| Frame | Final top left | Offset from original anchor | Overlap/lower overlap | Exposed cut-end pixels | Trimmed pixels | Result |
|---|---|---|---|---:|---:|---|
| stA | [84, 54] | [4, 4] | 36/15 | 0 | 0 | Pass |
| stB | [85, 53] | [5, 5] | 55/22 | 0 | 0 | Pass |

The original weapon, visible weapon and character/weapon silhouette each form a single component. Body pixels retain the original color-corrected values pixel for pixel.

## Output, validation and scope

- jump_compare, run_compare and deflect_compare each have normal and _slow4 GIFs. Normal samples every 2 ticks at alternating 30/40 ms with a 500 ms final pause. Slow multiplies all durations by 4. Verify decoded RGB SHA256, frame count and timing frame by frame.
- new-frames.png places previous/new/next on 10 rows at 3× nearest-neighbor. frames/ holds 10 frames. review/ contains offline pages for all ticks.
- PNG bytes for jl2, dm1b and dm2b match fix16 exactly, as do both deflect GIFs. Color inputs, masks, pose parameters, timings and paths are unchanged.
- SHA256 recheck: 2837 game/ files and 5346 existing files in game/ plus final_move/, including all of fix16, retain identical contents and inventories. Branch and HEAD are unchanged. The baseline uses the actual starting files, preserving existing uncommitted changes.
- Structure, scope, timing, GIF and weapon attachment checks passed. Six brightness checks failed, so --check returns 1. verification.json records these failures.

Recheck from repository root:

```powershell
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix17/build_fix17.py --check
```

## Frame inspection

Opened all 29 preview pages with a local image tool and inspected each NOW/NEW panel, all 10 frames/ PNGs and the new-frames.png overview. No browser or computer-use.

- Jump: 10 pages from jump-001 to jump-073 cover ticks 1–74. No missing character, clipping or detached weapon. jr1 (ticks 18–20), jr2 (26–29) and ja1 (40–41) remain darker than neighboring original frames. The ja1→F1 scarf/leg change and jl2 tick 62→idle tick 63 rise remain visible as in fix16.
- Run: 12 pages from run-001 to run-089 cover ticks 1–89. Characters remain intact. rsA/rsB are still dark. Startup sway and the scarf/torso change from stop to idle persist. stA (ticks 72–73) and stB (tick 77) back weapons connect to the body, without floating cut ends. Numerical assertions confirm 0 exposed cut-end pixels.
- Dodge: 7 pages from deflect-001 to deflect-049 cover ticks 1–50. dm1b raises the weapon vertically on ticks 17–18; dm2b guards forward on ticks 27–28. No floating weapon, detached grip or character clipping. Both new frames and both deflect GIFs are byte-identical to fix16.

The visual review covers static compositions and offline frame sequences only. Runtime input response, foot sliding and game feel remain unverified.


Only static frames, offline previews and numerical checks are complete. Game feel remains unconfirmed.
