# v0.11 Separating foreground freight from the rideable platform

The user clarified that players can ride the platform, while the foreground transport is purely animated. Earlier work treated the foreground effect and the short-range maintenance shuttle as one requirement. The previous smoothness test also used a fixed camera and missed the foreground parallax under a moving viewpoint.

## Implementation in this pass

- TR-02 is the suspended maintenance shuttle in the playable space at y520. Players can ride or jump off it. It travels back and forth over a short distance, docks at either end and supports layer switching and pause/resume.
- FRT-01 is the near-side loading conveyor. Cargo silhouettes sit below the player's ground level. Its independent Node2D takes no part in collision, riding or occupancy checks during a layer switch.
- In Memory, three foreground carts run continuously right at 320 px/s without stopping or reversing. The route extends from 1260 to 2860. Opaque supply and discharge housings at either end hide the entire loop seam.
- Present shows stalled carts and broken rails. The gap follows the same F-02/H-01 structural opening. No cargo runs over the broken track.
- Removed foreground clutter that overlapped carts in the conveyor area. Debris, ducts and rails elsewhere remain.

## Cause of the remaining stutter

environment_layer.gd snapped foreground offsets to a 2×2 pixel grid. Under continuous camera motion the foreground accumulated displacement, then jumped two pixels at once, producing a periodic hitch. Position rounding was removed while retaining the pixel graphics.

In a 144 FPS check with the actual smooth follow camera, the old version produced 34 extra jumps over 0.25 px in 399 samples, with a maximum error of 1.8374 px. After the fix, 399 samples yielded 0 jumps and a maximum error of 0.0001 px. Error measures deviation from the foreground parallax expected for the camera displacement. It gives no system-wide frame-rate guarantee.

## Checks

An independent read-only review checked both platforms' shapes, heights, loading states and track alignment. The foreground has no collision and the receiving housing covers the whole cart in width and height. No new actionable problems were found. Dynamic regressions also checked constant one-way speed, recycling at the seam, freezing on pause, immediate resumption and shutdown in Present.

See VERIFICATION.txt for the full results and exported-build playthrough. The nine-second, 50 FPS foreground-and-shuttle.gif preview uses actual gameplay and the game's follow camera. It shows the character riding the upper platform while the freight below keeps moving right. The preview sampling rate differs from the runtime frame rate.
