# fix21 frame-by-frame visual review

Read PNGs with local view_image. No computer-use, browser or network.

- The independent reviewer opened every frame from frames/run48_0.png through run48_23.png and also review/frame-04.png, frame-05.png and frame-06.png. Details are in audit/visual-0-23.md.
- The primary reviewer opened frames/run48_24.png through run48_47.png individually, covering the other 24 frames including all changed frames 27, 28 and 29 in this range. Frame 29 was reopened after removing one warm highlight.
- The primary reviewer opened run-knees.png, knee-track.png and review/frame-27.png, frame-28.png and frame-29.png to check pad edges, same-leg donor color and original poses across frame transitions.
- Opened decoded GIF samples to check NOW/NEW labels, native pixel proportions and scrolling ground. The first draft ground line was too high. Corrected it to y=157 from the current game pivot y=133 plus preview offset 24. Enlarged comparison crop to (60,18,160,135), retaining all 48 frames inside character bounds (64,26,153,133).

Visual findings: only the specified bright pad pixels on 5, 27, 28 and 29 changed to trouser color from the same leg, hiding the previously jumping beige spots. The gray patches look somewhat flat at 4×, but no new holes, broken legs, seam misalignment or sole displacement appeared. All other poses and parts match fix18.

Verified offline frame images and GIF encoding. No game interaction or confirmation of runtime feel. Actual knee positions between frames hidden by recoloring cannot be measured. Average endpoint speeds across hidden intervals do not establish per-tick physical motion.
