# Residual Pressure Bridge · compound puzzle design v0.4 (implementation review)

- Date: 2026-10-05
- Status: the first version is integrated into the game and has passed automated movement checks using the game's physics. A first-time human playtest is still pending. See section 11 for implementation verification.
- Location: after acquiring the Echo Anchor and before leaving the outer research facility.
- Target experience: about 8–12 minutes on a first exploration. This is a design target. Completion time has yet to be measured.
- Scope: three floors, Present and Memory, existing movement/jump/Q to switch/E to interact. No new player abilities, combat, countdowns, item carrying or password system.
- Basis: the main design's full-body switching, mapping to the same coordinates, collision refusal, preservation of injury and momentum, and the constraint that "Memory is not the historical past."
- Refinements this round: retain the five mechanisms' rules and specify actual movement, the return from the lowered bridge, save migration and sightlines.

## 1. The player's problem

A direction sign at the maintenance shaft entrance identifies the exit on the far bank. From the west valve station on the second floor, the player can see the entire bridge and the exit. Restoring the pump really does open the exit, but the bridge leading to it is still at the bottom of the shaft. Diverting pressure raises the bridge and closes the exit again.

The solution is to raise the bridge hydraulically, cross to the other side, climb the Memory stairs to the maintenance platform and insert the load-bearing pin in Present. Then return to the distributor valve and send pressure to the gate. The pin supports the deck, allowing both bridge and door to remain passable.

Three discoveries matter:

1. The normal line visible in Memory is damaged in Present. Inspect its present condition to adapt the old procedure.
2. The gate and bridge compete for one pressure supply. Operating the controls in sequence alone cannot achieve the goal.
3. Mechanical support can take the load from the hydraulics. Once the bridge is locked, the pressure is available for the exit.

## 2. Design boundaries

- The exit checks actual pressure alone. The route should make the pin necessary without a hidden "pin task complete" flag.
- The central Memory partition and the Memory exit door must both stay closed. Removing either may allow the player to bypass locking the bridge.
- The third-floor pin station is on the east. In Present it is safe to drop from it to the second floor, but the broken stairs cannot be climbed. The ascent requires Memory.
- The distributor valve stands on the fixed west platform, out of reach from the bridge deck. Keep all handles that can change pressure separate from moving parts.
- The pin locks itself on insertion. This section has no removal interaction. Once mechanically secured, the bridge stays that way even if pressure is misrouted later.
- Introduce neither combat nor time pressure before the first crossing. The challenge comes from interpreting information and spatial relationships.

## 3. Space and routes

| Node | Floor/location | Present | Memory |
|---|---|---|---|
| W0 | F1 west pump room | Pump P, valves A/B, entry recovery point | Intact pipe labels identify the normal line and maintenance bypass |
| W1 | F2 west station | Pressure distributor V faces the bridge and exit | West stairs lead here. The central partition is closed. |
| E1 | F2 east landing | Far bridgehead and exit gate G | East stairs lead up. The access-controlled exit stays closed. |
| E2 | F3 east maintenance platform | Load-bearing pin L, with a safe landing below | Stairs reach the same coordinates |
| B0 | Lowered bridge at shaft bottom | Stand on the lowered deck and jump west to W0. There is no climb out to the east. | The solid central partition occupies this position and blocks switching into it. |

All four paired nodes need fixed platforms present in both layers. The player must be able to stand still there through the switch cooldown. The entire shaft must be impassable in Memory alone.

This diagram shows connections and is not to scale:

```mermaid
flowchart TB
  subgraph Present[Present]
    PW0[F1 west: pump and A/B valves]
    PW1[F2 west: distributor V]
    PE1[F2 east: landing]
    PE2[F3 east: pin L]
    Exit[Exit]
    PB0[Shaft bottom: lowered deck]
    PW0 <-->|Drop or jump back with bridge down| PB0
    PW1 -->|Safe drop| PW0
    PW1 <-->|Bridge raised or locked| PE1
    PE2 -->|Safe drop| PE1
    PE1 -->|Gate supplied with effective pressure| Exit
  end
  subgraph Memory[Memory]
    MW0[F1 west]
    MW1[F2 west]
    ME1[F2 east]
    ME2[F3 east]
    MW0 <-->|Intact stairs| MW1
    ME1 <-->|Intact stairs| ME2
  end
  PW0 <-->|Switch in place| MW0
  PW1 <-->|Switch in place| MW1
  PE1 <-->|Switch in place| ME1
  PE2 <-->|Switch in place| ME2
```

Close off any cross-shaft path absent from the diagram with visible solid structure. Memory staff work only on their own side. They cannot open doors for the player to follow them through.

### Graybox dimensions

- Start with a clear central bridge span of about 320 px. Decide the final width by testing combinations of existing movement and layer switching.
- Provide no elevated takeoff on the west side of the slot. Use an actual beam/partition above, and leave no lower detour with a foothold leading up the east side.
- The current character measures 24×48 px and a stationary jump theoretically rises about 82 px. Build stair segments from steps or platforms around 45–50 px high with sufficient headroom. These estimates still need collision testing.
- Give shared landings at least 96 px of clear width in the first draft. The whole collider should occupy empty space after switching layers.
- Set the distributor interaction center at least 96 px from the deck edge, beyond the existing 72 px interaction range, to prevent rerouting while standing on the bridge.
- Initially space the interaction centers for A/B/P and the other controls at least 160 px apart, more than twice the interaction radius with a margin. This includes vertical distances between floors. Lay them out so adjacent or cross-floor targets cannot be in range simultaneously. Do not add a target-selection menu.
- Provide a clearly visible landing for dropping from east F3 to F2 so the return after locking the bridge does not require retracing the climb.

## 4. Mechanism rules

| Variable | Initial state | Operated at | Rule |
|---|---|---|---|
| A: old normal branch | Open | Present W0 | Upstream valve isolates the broken pipe in Present |
| B: maintenance bypass | Closed | Present W0 | Intact backup line to the distributor |
| P: pump | Stopped | Present W0 | E starts/stops it. Running it consumes no inventory item. |
| V: pressure distribution | Gate | Present W1 | E alternates supply between bridge and gate |
| L: load-bearing pin | Withdrawn | Present E2 | Can be inserted once the bridge reaches its upper stop, then stays inserted |

"Effective pressure" means usable pressure reaching the distributor, distinct from pump outlet pressure. The break in A prevents the system from building working pressure. With both branches closed, the pump's internal safety return protects it during experimentation.

Steady-state rules:

- Effective pressure = pump running AND A closed AND B open.
- Bridge raised = pin inserted OR (effective pressure AND distributor set to bridge).
- Exit open = effective pressure AND distributor set to gate.
- Insertion allowed = player at E2 in Present AND bridge at upper stop AND pin still withdrawn.

| Stable configuration | Bridge | Gate | What the player learns |
|---|---|---|---|
| No effective pressure, no pin | Down | Closed | Check the pump and pipework first |
| Gate pressurized, no pin | Down | Open | The gate works, but the route is missing |
| Bridge pressurized, no pin | Up | Closed | Only one device can receive pressure |
| Pump stopped after pinning | Held up | Closed | The bridge is mechanically supported |
| Gate pressurized after pinning | Held up | Open | The whole route is passable |

These formulas describe the state after motion ends. The pin cannot engage early while the bridge is moving. The graybox must separately verify actual movement, collision, pause and saving during intermediate frames. When switching the distributor, release the old supply before establishing the new one so no transitional loophole allows the same pressure to raise the bridge and open the gate simultaneously.

## 5. How the player learns the puzzle

### Evidence for the three deductions

| Player's question | Evidence they must be able to find | Deduction they can test |
|---|---|---|
| Why is the pump failing to drive either device? | Broken A pipe in Present, intact A/B routes in Memory and pressure at the Present distributor | Isolate the leak and connect the intact bypass. Memory provides the layout. |
| Why is the gate open but still unreachable? | At W1, operating one distributor causes the gate to close and the bridge to rise in succession | Both devices draw on one supply. Repeatedly switching cannot keep both working together. |
| How can the raised bridge stay up? | An east hanger rod runs to a fixed bracket upstairs with a horizontal pin and alignment mark | Hold the bridge mechanically, then send pressure to the gate. |

A clue must be accessible when its deduction is needed. Keep pump-room clues off the east bank. A detailed maintenance diagram can be on F3, but the clue leading to the load-bearing mechanism must already be visible at E1, giving the player a reason to explore upward.

### Standard route

| Stage | Player action | Evidence/feedback |
|---|---|---|
| Identify the goal | Read the exit direction and shaft structure at the entrance. From W1 inspect the bridge, hanger rod and far gate. | Identify the objective, obstacle and potentially movable equipment. |
| Compare layers | Identify normal A and bypass B in Memory, then examine the break in A in Present. | Memory supplies structural information. Present conditions determine which route works now. |
| Restore pressure | Close A, open B, start P. | Pressure builds and the distant gate opens. The bridge is still below. |
| Supply the bridge | Take the west Memory stairs to W1, return to Present and operate V. | The gate closes and the bridge rises. Both actions should be observable in a continuous view. |
| Find mechanical support | Cross the bridge in Present. Climb the east stairs to E2 in Memory, then return to Present. | The rod connects to the pin station. At the upper stop, the holes line up. |
| Insert the pin | Operate L with E. | The pin passes through the hanger and fixed bracket, and the "mechanically locked" indicator appears. Insertion remains visible even under pressure. |
| Verify the solution | Drop safely to E1, cross back to W1 and supply the gate. | The bridge stays up and the gate opens. The player tests the earlier deduction. |
| Leave | Cross again to the exit. | Complete the route through the facility, with no new ability reward. |

One short return trip to the distributor tests the allocation of pressure. The drop from F3 to F2 lies along the route. After the final crossing, the player leaves without climbing to the pin station again.

The main route requires at least four switches, entering and leaving Memory for the ascent on each side. Reading signs may add switches, but operating a device never depends on a hidden "clue read" condition.

### Free ordering and the reason for returning

The sequence above explains the solution without imposing a scripted order. Players may start the pump before checking the leak or visit W1 first to set the distributor. When effective pressure returns, the current valve position must take effect immediately. A player who recognizes the pin early may solve directly without first watching the "bridge down, gate open" demonstration.

The distributor connects the first half of the puzzle to its ending. Before pinning, supplying the bridge and supplying the gate are mutually exclusive. After pinning, supplying the gate leaves the deck up. The standard route shows the initial gate supply and first diversion to the bridge, then lets the player test mechanical support on the way back. No extra demonstration of the bridge dropping is required.

The standard route crosses the bridge three times: to find a support, to return and divert supply, then to leave along the completed route. Keep the bridgehead close to the valve station and allow a natural drop from the pin station back to the bridgehead. Avoid enlarging the room just to repeat walking. The 8–12 minutes is an initial observation target. Faster reasoning is a valid outcome.

## 6. Feedback and information placement

### Sightlines, routes and order of discovery

| Viewpoint | Information that must be visible | Purpose |
|---|---|---|
| W0 entrance and pump room | Exit direction, shaft structure and an obvious break in A. The corresponding broken west stairs can be found nearby. | Establish destination and equipment failure before trying a switch and repair. |
| W1 fixed valve station | Both distributor handle positions, bridge movement and exit gate changes | Compare "bridge up, gate closed" and "bridge down, gate open" from the same safe place. |
| E1 east bridgehead | Closed gate, load-bearing hanger extending upward from the bridge frame, broken stairs and "Load-bearing maintenance platform ↑" sign | Give a reason to investigate upstairs and connect with the intact Memory stairs. |
| E2 maintenance platform | Fixed bracket, hanger hole that moves with the bridge, horizontal pin captive in its guide, and a safe landing below | Show how the pin secures the hanger and how to return after inserting it. |

Show the goal and obstacle at the entrance. Save pin details for the east side. Use existing follow-camera behavior and scene layout without taking camera control or adding objective arrows. The viewport is 1280×720. Check graybox readability with the actual HUD, camera offset and follow smoothing. An editor overview is insufficient.

When operating the W1 distributor, the bridge and gate should fit in one view without foreground or HUD concealing the important movement. If the first layout does not fit, shorten the distance between banks and clear obstructions first, then retest the crossing boundaries. Keep the character's scale and avoid adding observation functions.

The central Memory partition and access-controlled exit door are continuous solids. Treat them visually as non-interactive boundaries: no E prompt, climbable gaps or suggestion to "find a key." Align the broken Present stairs with the intact Memory stairs so players recognize the same route.

### Feedback on every input

Each E press should show, in order, a local action confirming the input, the device's state change and the distant result. A bare "complete" message is insufficient, and results must be legible without sound.

| Situation | Visible result | Short feedback |
|---|---|---|
| Pump not started | Pump stopped, no pressure at distributor | Pump stopped |
| Pump on, A not isolated | Continuous leak at the A break, distributor gauge below working pressure | Supply pressure lost |
| Pump on, A and B closed | Safety return indicator appears, output stays still | No branch connected. Safety return active. |
| Switching distributor without effective pressure | Handle and direction indicator change position. Pressure stays low and the bridge/gate do not move. | Distribution: bridge/gate. No effective pressure. |
| Correct circuit supplies bridge | Bridge rises, gate lowers | Supply: bridge |
| Correct circuit supplies gate | Gate rises. An unpinned bridge descends and a pinned bridge holds. | Supply: gate |
| Bridge below upper stop | Pin and hole misaligned | Pin hole misaligned |
| First pin insertion | Pin enters hole and local lock indicator changes. Bridge is already at upper stop and gate remains shut. | Pin inserted |
| Interacting with inserted pin again | Pin stays in its load-bearing position | Bridge mechanically locked |
| Attempting to switch inside central partition | Existing destination-blocked feedback | Destination obstructed |

Distinguish A/B by number, labels and traceable pipes. Use different device icons for bridge/gate supply, and pin position and a lock symbol for locking. Color is supplementary. Show valve selection separately from actual pressure: the pointer identifies the selected branch and the distributor pressure gauge shows whether it is receiving effective pressure.

Reuse the existing E prompt position. Give the object first, followed by its current state and the action. For example: "A normal branch | Open | E Close," "Pump | Stopped | E Start," and "Distributor | Supplying bridge | E Supply gate." The displayed and operated targets must match. One press changes only that mechanism once. Holding the key must not toggle it repeatedly. The pin has no pickup, carrying or crafting step.

In this section, the Memory counterparts show readable labels and visual references only. Do not reuse the Present switches' E prompts on them or propagate their appearance into the real A/B/P/V/L controls. This constraint is specific to the puzzle. Memory as a whole is not a non-interactive recording.

### Minimum text in the scene

| Location | Sign or device text | What the graphics must convey |
|---|---|---|
| Memory W0 | "A normal branch", "B maintenance bypass" | Both routes connect to the same pressure system. The bypass goes around the damaged section of A. |
| Present W0 | Retain A/B labels and expose the break itself | The break is recognizable even with the pump off. Leakage when it starts confirms the fault. |
| Present W1 | "Bridge", "Access gate", "Single supply" | The two selections are mutually exclusive and each pipe route can be traced. |
| Present E1 | "Load-bearing maintenance platform ↑" | Point toward the rod's upper end and the broken stairs, without listing the solution. |
| Memory E2 | "Confirm mechanical support before diverting pressure" | Show just the fixed bracket, hanger hole and inserted pin. Omit the complete walkthrough. |
| Present E2 | "Upper stop", "Mechanically locked" | Insertion requires aligned holes. The inserted state stays visible. |

The detailed support diagram explains only how the bridge can stay up without hydraulics. Leave the player to deduce where to send the freed pressure. Reserve the complete procedure for the last level of human assistance, outside the default scene signs.

The horizontal pin stays captive in a fixed guide, and the hanger rod connects rigidly to the bridge frame. At the upper stop, the hole in the rod aligns with the bracket hole. E slides the pin through. The pin and bracket carry the load when the bridge line loses pressure. Rectangles, holes and labels are sufficient for the graybox without final mechanical models or sound effects.

Memory workers may reinforce these clues by inspecting the bridge height marker, checking the pin and confirming gate supply. They do not talk to Elias or open the gate for him. Signs and equipment states should make the graybox solvable before any new character animation is added.

## 7. Experimentation, retreat and recovery

- Valves can be adjusted repeatedly. An incorrect configuration consumes no items, costs no health and does no permanent damage.
- Fixing the circuit after the pump starts also works. There is no hidden requirement to restart the pump.
- Supplying the gate first with the bridge down is a reasonable experiment. Give no "wrong" prompt: the gate really opens, but the player cannot reach it yet.
- Before the pin is inserted, all controls that change supply are on the west side. Once the player is on the east, the bridge will not suddenly withdraw because of a random pressure loss or an NPC.
- Once pinned, the deck stays up through a power cut, a wrong pipe configuration or a layer switch. The mechanical state governs the actual collision.
- Memory demonstrations/interactions cannot change Present P/A/B/V/L. Ordinary objects are not transferred between layers.
- Falls use the existing death/recovery rules. Restore the character on the fixed W0 platform in Present, retain A/B/V and any inserted L, and safely stop pump P. Explicitly display "Pump stopped safely."
- First place the character at the stable entrance, then restore the bridge, door and interactions. Never leave the character on a moving part or inside a newly created solid.
- Restarting the pump applies the retained valve positions under the same rules. The player need not reinsert the pin and previously understood clues remain available.

These fallback prompts are for playtest facilitators or existing inspection text. They require no separate hint system:

| Sticking point | First direct attention | If still stuck, explain the relation | Last level of help |
|---|---|---|---|
| Pump running, equipment not working | "Trace the pipe in Present. Where is it broken?" | "Starting the pump doesn't guarantee pressure arrives. Is the leak isolated and is the intact branch connected?" | "Close A, open B and leave the pump running." |
| Repeated switching never makes bridge and gate usable together | "From here, what happens to each device when you divert the supply?" | "The bridge drops when it loses hydraulic pressure. Find another way to support it." | "Supply the bridge first. Look for the locking pin on the east maintenance platform." |
| Unsure where to go on the east bank | "Where does this hanger rod on the bridge frame lead?" | "The broken maintenance stairs are still intact in Memory." | "Switch at E1, climb to F3 in Memory and return to Present to insert the pin." |
| Pin inserted, still waiting at the gate | "Is pressure still the only thing holding up the bridge?" | "Once it is mechanically locked, pressure can go to the gate." | "Return to the west distributor, supply the gate, then cross the bridge to leave." |

The facilitator offers these progressively at the matching sticking point. They never pop up on a timer and players need not hear every level. Leave players to explore or try a new hypothesis, and stop prompting as soon as they have an idea for the next step.

## 8. Abstract state verification

In v0.2 an offline state graph enumerated combinations of A/B/P/V/L, eight corresponding spatial nodes and the exit node without loading or modifying game code. The table preserves the historical results for that eight-node model. It omitted the standable low deck B0 at the bottom of the shaft, so the figures do not represent complete physical coverage of the current room. See section 11 for the return-route problem discovered and fixed during implementation.

| Check | Result |
|---|---|
| Stable states reachable in normal design | 197 |
| State transitions including normal interactions, walking, layer switching and recovery | 703 |
| States requiring death/forced reset before completion | 0 |
| Normal completion without pinning | Unreachable |
| Disable the pin interaction | Completion impossible, confirming the pin is necessary |
| Remove the central Memory partition | Completion without the pin becomes possible, bypassing the solution |
| Retain the partition but remove the Memory exit door | Completion without the pin is still possible, also a bypass |

The "no death required" check excluded recovery edges when finding subsequent completion paths. Jumping down to restart therefore cannot mask a softlock in this result.

Limit: the graph assumes the listed spatial connections and models only stable device states. It cannot verify real collision, jump limits, intermediate animation states, camera readability or the 8–12 minute experience.

## 9. Graybox acceptance checklist (automated coverage marked below)

- [x] The central partition spans the reachable height. Jumping, dodging, switching or dropping cannot bypass it to the east.
- [x] A solid door always blocks the Memory exit. Staff cannot open either critical door.
- [x] The west side has no higher takeoff for crossing the Present bridge slot or lower landing that bypasses it.
- [x] All four shared platforms fit the whole character and allow safe waiting through switch cooldown. A refused switch deals no damage and causes no movement.
- [x] Nonstandard orders follow the same rules, including starting the pump first, opening/closing both valves and supplying the gate first.
- [x] Changing direction without effective pressure changes the valve position and shows inadequate supply. Restoring pressure operates the equipment selected by the retained valve setting.
- [x] At each A/B/P control the E prompt matches the actual target. Nearby controls, controls on other floors and those behind walls cannot take priority. Holding E does not repeatedly toggle.
- [x] There are no hidden completion conditions such as "read the sign" or "visited F3."
- [x] Even when a test places the player on the east side, the gate responds only to supply. It cannot check an extra pin-completion flag.
- [x] The pin cannot be inserted while the bridge is moving. Layer switching rechecks actual collision whenever target geometry changes.
- [x] The pause and record screens freeze movement. Resuming does not replay the previous input.
- [x] Falling or recovering before pinning, after pinning, with the gate open or while the bridge moves produces neither a softlock nor contradictory states.
- [x] W1's fixed valve station frames both the bridge and gate in gameplay. Their initial mutual exclusion and simultaneous availability after pinning are visible.
- [x] E1 shows the hanger and the upper maintenance route, giving a reason to explore upstairs before reaching E2 by chance.
- [x] Memory counterparts and both closed doors have no misleading E interaction prompts. Physical states do not leak between layers.
- [ ] With sound off, players can still identify pipe routes, supply direction and mechanical locking from numbers and shapes.
- [ ] First-time players can explain why the bridge must be locked and distinguish information learned in Memory from equipment operated in Present.
- [ ] Reassess the target duration using actual movement and observation times, then decide whether to shorten distances. Do not pad the duration with waits.

## 10. First-time playtest plan (to run once the graybox is available)

Recruit 3 players who have not read this design but have completed the movement/Q/E tutorials. Test them individually. Give only the objective: "Cross the maintenance shaft and leave the facility." Do not announce that they need to repair pipes, lock the bridge or operate a particular number of devices.

The facilitator observes first. If a player asks for help, or repeats the same operations for about 90 seconds without a new hypothesis, first ask "What do you expect this action to change?" Then give the lowest relevant hint from section 7. The time is an observation guideline for the facilitator, not a game countdown. Normal reading, exploration and control practice are not stalls. Do not request an explanation for every input.

### What to record and how to select revisions

Record player number, location/layer, key actions and their times, expectation at the time, actual result, highest hint level used, incorrect targets/movement mistakes and total time. Manual notes suffice. Add no telemetry or statistics interface.

| Observed difficulty | Check first | Revision allowed this round |
|---|---|---|
| Knows A should close, but repeatedly operates P or B | Target prompt, 72 px range and control spacing | Separate the interaction points and make the prompt agree with the actual target. |
| Pump runs and player keeps switching V without checking the leak | Visibility of the break and confusion between valve position and actual pressure | Make the break and the distributor's pressure state more legible. |
| Sees the bridge rise and gate close but thinks fast repeated inputs are needed | Whether both device responses appear in the same frame and clearly exclude each other | Remove obstructions and adjust local layout and the "single supply" sign. |
| Waits at the east door or jumps back and forth | Visibility of the upper hanger, maintenance sign and broken stairs at the matching coordinates | Reposition or reshape those existing clues. |
| Has inserted the pin but believes nothing changed | Whether the pin enters the hole and its state remains visible | Clarify the inserted pose and "mechanically locked" marking. |
| Expects operating a switch in Memory to repair Present | Confusing prompts on counterparts or similar appearance across the layers | Remove misleading interaction prompts and preserve the pipework available for comparison. |
| Can explain the mechanism, but walking consumes most of the time | Actual return distances between the bridgehead and valve station and between F3 and F2 | Shorten unnecessary routes while preserving a safe return, then repeat bypass testing. |

After completion ask only three prediction questions to assess causal understanding:

1. "What made you choose branch B? What did Memory tell you and what did Present tell you?"
2. "When you sent pressure to the gate, why did the bridge react differently before and after the pin was inserted?"
3. "If you stop the pump now, what happens to the bridge and gate? Would changing the equipment in Memory alone restore the broken Present pipe?"

Initial iteration guideline: at least 2 of 3 players should finish without a rules hint or direct answer and explain the mechanical support. If anyone accidentally activates the wrong control, encounters a misleading clue or must die to continue, address that issue first. This sample is for discovering obvious issues and cannot statistically validate difficulty. Players may complete the puzzle by guessing. Use the follow-up questions to detect weaknesses in how the design communicates. Do not add a reading requirement or quiz as a gate.

If the run exceeds the target time, distinguish reasoning, getting lost, mistaken inputs and plain walking. Accept a shorter experience when the reasoning works. Tune difficulty through placement and presentation of information before anything else. Add no valves, collectibles, waits or mandatory return trips.

## 11. Implementation review and fixes (2026-10-05)

- The puzzle follows the original powered gate and uses the existing movement, jump, Q and E inputs. It adds no player abilities, enemies, items or timed challenges.
- Actual floors: W0 at y=610, W1/E1 at y=430 and E2 at y=250. The bridge slot spans x=4100–4420 and the lowered deck is at y=680. V=(3990,400), pin=(4830,220), east gate x=4900.
- The first east Memory stair flight starts at x=4520, leaving at least 96 px of bridgehead shared by both layers. W1 uses a forward offset on the existing follow camera to show the bridge and gate together. Operation does not cut to another camera.
- **Reproduced and fixed the low-deck return softlock.** Filling W1 solid all the way to the pump room floor trapped a player who landed on the lowered bridge between the two banks. W1 is now a fixed 16 px thick platform, leaving space below to return to the pump room. The rise from the lowered bridge to the west floor is 70 px, and the return passed a real jump test. The east bank remains solid, closing off a bypass to the exit.
- The central Memory partition spans the full reachable height and width of the bridge slot and the Memory exit remains sealed. In addition to the static graph, 30 test combinations cover jumping, dodging, layer switching and attempts to race the supply change.
- The bridge and gate have actual moving positions. Pin insertion is blocked until the upper stop. A lowering gate waits for the character to clear it to prevent crushing them inside the solid. Pause and reading screens freeze the mechanisms.
- v2 saves retain A/B/distributor direction/pin state and stop the pump on recovery. v1 saves retain previous device, record and circuit progress. Old completed saves continue from the original exit checkpoint to enter the new content.
- Memory equipment shows static reference states by default and does not mirror Present handles or pressure changes. The pump is labeled running/stopped and valves open/closed.
- Current automated checks and real-input route results are recorded in the [v0.5 review report](../../pressure-bridge-v0.5.md). The first-time human playtest in section 10 is still required.
