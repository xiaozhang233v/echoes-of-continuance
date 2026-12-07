# Lower-left cooldown ring and objective box · v0.14

Health and the Q layer-switch cooldown moved to the lower left. Health still has five segments. The cooldown ring refills clockwise from the top using the game's existing one-second cooldown.

On each successful switch the ring expands slightly to 112% over 0.11 seconds, retracts over 0.24 seconds and shows a faint outer glow. Blocked switches and cooldown refusals do not trigger the success effect. Pausing freezes the animation. Loading or restoring a checkpoint clears old animation state. The Q in the center remains steady.

The objective sits toward the upper left of center, with its left edge at x=236 and top at y=28 at the 1280×720 reference resolution. The text is yellow and increased from 15 to 18. A local black background at 62% opacity wraps the text with padding. Long text wraps at the width limit. Initial sizing was checked to ensure that the background does not extend into the center of the scene when it first appears.

The game title, chapter name, layer name and bottom controls remain hidden. Controls are still in the pause menu. Necessary E prompts and failure feedback appear on demand.

Checks covered Present and Memory, damage and cooldown UI, pause and record panels, successful and failed layer switches, repeated switching, checkpoint restoration and a full exported-build playthrough. The live animation recording shows three switches using actual Q input.
