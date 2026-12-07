# Hound variants · Sources and rebuild

## Process

1. **Generation.** `run_variants.sh` asks GPT for two hounds on one ground line in each image, with 2 candidates:
   - **Left:** an exact copy of Hound idle for scale, using `refs/ref_hound_idle_x15.png`.
   - **Right:** the variant, referencing concept B2.

   Prompts are in `prompts/`. `0_common.txt` is the shared opening for the four variants.

   **Reason for the reference hound:** the variants differ in size, especially the larger Bulwark, so matching body area as in the Hound animations would be inappropriate. The reference in each image corresponds to the same 47 px Hound, providing one scale for all variants.
2. **Processing with `process_variant.py`:**
   1. Split at the widest empty column gap between the two hounds.
   2. Pixel grid size = reference hound height in the image ÷ Hound height from `manifest.json` (47 in the 10-15 edition, 65 in the 120-pixel edition).
   3. Align the variant to native pixels with this grid size.
   4. Start with the 31 Hound colors and add at most 8 for new materials such as copper and hazard stripes. The 120-pixel edition selects its new colors using the 10-15 grid (÷ 47) and the Hound base colors from `../../hound/source/hound_palette_2026-10-15.json`, preserving the 10-15 colors.
3. **Color rules:** additional colors must be copper, rust, amber or ochre (hue 0–60°, high saturation only to 48°, or gold), or near neutral gray. Drop noncompliant colors and remap those pixels to the nearest Hound color.
   - **Key spill:** green screen can bleed into small lights such as arcs. First map green-tinged pixels to the amber glow color with the closest brightness.
   - **Purple:** GPT tends to generate overly saturated purple. Reject all new purples and use the Hound's blue-violet.
4. **Export with `build_variants.py`:**
   - Use the selections in `variant_picks.json`, one canvas per variant, with paws aligned to the pivot.
   - Write the images and `manifest.json` under `../godot/`.
   - Generate scale lineups, enlarged views and silhouette tests under `../design/previews/`.

## Rebuild without regenerating artwork

`../godot/` now matches the 120-pixel Elias. Rebuild the Hound first with the same `ELIAS_BH`:

```bash
ELIAS_BH=120 bash rebuild_variants.sh
```

Use Python from the sprite-gen venv. The script imports Hound `../../hound/source/process_keys.py` and `enemy_scale.py` and reads the Hound Godot strips and manifest. The lineup also reads the Elias export.

With `ELIAS_BH` unset, this builds the 10-15 version. Use the 48-pixel Hound and point Elias to an 88-pixel export (`ELIAS_GODOT=<directory>`, see `../../../elias_final/source/readme.md`).

Verified 2026-10-26: the revised scripts rebuilt the 10-15 version byte-identically to the committed version. Two 120-pixel builds were byte-identical.

## Regenerate

`bash run_variants.sh` regenerates all four variants, 2 candidates each, and overwrites `raw/`. **This uses ChatGPT quota for the account signed into codex.** Select candidates again and update `variant_picks.json`.

## Selection record (2026-10-15, approved by the lead programmer)

| Variant | Selection | Reason |
|---|---|---|
| Scout Hound | Candidate 2 | More visible chassis and ribs, with clear stripes on the smoke canister |
| Bulwark Hound | Candidate 1 | Brightest heat exchanger (weak point), body size 1.36× |
| Arc Hound | Candidate 2 | Two large, distinct copper coils |
| Gun Hound | Candidate 1 | Forward-pointing barrel, clean silhouette |

The first generation of Bulwark candidate 1 also encountered a codex error (`image_gen` returned failed). One retry succeeded.
