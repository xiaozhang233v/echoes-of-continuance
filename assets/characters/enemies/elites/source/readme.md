# Humanoid elites · Sources and rebuild

## Process

1. **Generation.** `run_elites.sh` asks GPT for two characters on a common ground line per image, with 2 candidates:
   - **Left:** an exact copy of Elias for scale, using `refs/ref_elias_idle_x12.png`.
   - **Right:** the elite, referencing concept C2.

   Prompts are in `prompts/` and `0_common.txt` is the shared opening.
2. **Processing with `process_elite.py`:**
   1. Split at the widest empty column gap between the two characters.
   2. Pixel grid size = height of the Elias copy in the image ÷ idle art height measured from the Elias export (87 at 88, 119 at 120).
   3. Snap the elite to native pixels using that grid.
   4. **Normalize height:** if `elite_picks.json` specifies `height_vs_elias`, resample using that height, yielding 1.08–1.13×. On 2026-10-15 the lead programmer specified that elites should be close to Elias in height, slightly taller at most, without towering over him.
3. **Colors:**
   1. **Green key spill.** Spill appears at paint edges on the elites. Restore ochre paint there rather than classifying it as a light.
   2. **Glow.** Treat only small amber areas (up to 14 pixels, scaled by area to 26 in the 120-pixel edition) or amber with a white-hot core as lights. Use only Hound amber glow colors.
   3. **Other pixels.** Use Hound colors plus at most 12 new colors, limited to copper, rust, amber, ochre or near-gray. The 120-pixel edition still selects new colors at the 10-15 grid size (÷ 87) and uses the Hound base palette in `../../hound/source/hound_palette_2026-10-15.json` to preserve the 10-15 colors.
   4. **Darkening.** Cap overly vivid paint saturation at 0.55 and bone-white brightness at 0.78.
4. **Export with `build_elites.py`:**
   - Use the selections in `elite_picks.json`. Put each elite on its own canvas centered between the feet at the pivot.
   - Write the images and `manifest.json` under `../godot/`.
   - Generate scale lineups, enlarged views and silhouette tests under `../design/previews/`.

## Rebuild without regenerating artwork

`../godot/` currently matches the 120-pixel Elias:

```bash
ELIAS_BH=120 bash rebuild_elites.sh
```

Use Python in the sprite-gen venv. The script imports `../../hound/source/process_keys.py` and `enemy_scale.py` and reads Hound strips and Elias idle. By default the Elias export is `../../../elias_final/godot/`. Its height must match `ELIAS_BH` or the script stops with a message.

Leaving `ELIAS_BH` unset builds the 10-15 version. Set `ELIAS_GODOT=<directory>` to an 88-pixel Elias export. See `../../../elias_final/source/readme.md`.

Verified 2026-10-26: the revised scripts rebuilt the 10-15 version byte-identically to the committed version. Two 120-pixel builds were byte-identical.

## Regenerate

`bash run_elites.sh` regenerates all three elites with 2 candidates each and overwrites `raw/`. **This uses ChatGPT quota for the account signed into codex.** Select the candidates again and update `elite_picks.json`.

## Selection record (2026-10-15, appearance and height approved by the lead programmer)

| Elite | Selection | Reason |
|---|---|---|
| Handler | Candidate 2 | Taller rear beacon and a clearer visor slit. The beacon commands the pack and needs to read clearly |
| Lineman | Candidate 1 | Lower pincer, cable trailing on the ground and a more distinct hunch |
| Isolation Orderly | Candidate 1 | Head hangs lower and the nozzle points down, making the pose more unsettling |

## Post-processing adjustments

- **First pass:** the Lineman's bright yellow paint was classified as light, covering the shell with amber "lights".
- **Correction:** distinguish lamps from paint by glow area and the presence of a white-hot core. Reduce saturation on overly vivid paint.
