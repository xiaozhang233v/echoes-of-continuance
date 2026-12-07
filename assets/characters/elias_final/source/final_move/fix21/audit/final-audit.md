# Independent final review

Reviewed only the task scope, generator and outputs for this pass. No changes to generator or game files.

- All 48 native frames are present. Independent RGBA comparison found only indices 5, 27, 28 and 29 changed, by 61, 58, 59 and 98 pixels respectively, 276 total. The other 44 PNGs match fix18 byte for byte.
- All changed coordinates match edits.json and lie in the recorded polygons. Each new RGB matches its recorded same-leg donor pixel in the original. All translations are zero.
- All 48 alpha planes are identical. RGBA is identical for y<80 and y>=105. Full-character comparisons for 5/27/28/29 confirmed edits remain in the pads without touching the upper body, arms, weapon or feet. No new holes or seam changes.
- Independent visible-spot measurements before: 93 measurable adjacent pairs, maximum 10.235493 px, 4 exceed 5. After: 85 pairs, maximum 4.910507 px, 0 exceed 5. Invisible points remain null. These measurements establish neither per-tick hidden knee motion nor anatomical identity after overlap.
- Independently recomputed inventory and SHA-256 for all 2,837 game/ files. Exact match with the starting snapshot. Current branch and HEAD match initial-git.json.
- All 4 GIFs contain 48 frames. Normal lasts 2180 ms, slow4 lasts 8720 ms. Decoded RGB hashes and timing checks passed for alternating 30/40 ms plus an extra 500 ms on the final frame.
- Ground displacement uses round(tick*6.14), identical in both columns with no reset across the two loops at ticks 0–94. Ground y=157 uses current manifest pivot 133 plus paste offset 24. Decoded ground pixels and ground-final-check.png confirm the ground is below the boots.
- An earlier preview put the ground through the boots and cropped soles in review. The primary reviewer fixed and rebuilt it. Review crop (60,18,160,135) now contains all 48 alpha bounds and each of the 48 review images is 800×496. Opening final frame-15 and frame-29 confirmed intact rear toes and soles.

Conclusion: no remaining file-scope, pixel preservation or preview-format issues found. Keep visible-pad checks distinct from unmeasured hidden knees. Runtime feel was not tested.
