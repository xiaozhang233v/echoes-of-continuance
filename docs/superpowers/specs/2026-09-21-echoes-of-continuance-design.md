# Echoes of Continuance — Game Design and Full Game Flow Plan

**Status:** Working design baseline

**Original baseline:** 2026-09-21

**Current revision:** 2026-09-24

**Authority:** This English document is the content authority. The Chinese document with the same filename suffix is a synchronized localization.

**Product language:** English-first; localization follows after narrative and terminology lock.

This revision consolidates the final decisions from the design conversation into one implementable game-flow plan. Confirmed decisions are stated as requirements. Anything not yet decided is isolated in Section 19 and must not be silently promoted into canon during implementation.

## 1. Product Definition

*Echoes of Continuance* is a single-player 2D side-scrolling action-puzzle RPG built around two versions of the same space:

- **Present:** The physical post-collapse world.
- **Memory Layer:** An emergent virtual environment formed from the Continuance archive's overflow of consciousness and memory data. “Echo” may remain the player-facing shorthand for this layer, but it is not the historical past.

The player controls **Elias Venn**, the public founder of the Continuance Protocol and its first full-transfer internal test subject. Years after the collapse, a low-power condition wakes him from an independent long-term treatment pod. He has severe autobiographical memory loss and initially does not understand his identity, the nature of the Memory Layer, or his relationship to the disaster.

The game is a fixed narrative about investigation, identity, system logic, and physical intrusion. It is not a story about changing history. The central dramatic question is whether a system designed to protect humanity can recognize living humanity again after its view of the outside world has collapsed.

Target shape:

- Expected playtime: **10–15 hours**.
- Exploration and environmental reading: approximately **50%**.
- Spatial and information puzzles: approximately **30%**.
- Combat, evasion, and pursuit: approximately **20%**.
- One fixed ending.
- No character levels, skill trees, randomized loot, equipment rarity, faction routes, morality meters, or alternate endings.

The ending resolves Elias's identity, the cause of the disaster, the three-part investigation, and the immediate conflict with ARGUS. It ends on one unexplained distant signal as a future hook without naming or explaining its source.

## 2. Design Pillars

### 2.1 One Place, Two Operational Realities

Present and the Memory Layer share recognizable coordinates and landmarks but differ in geometry, access, inhabitants, hazards, and system control. The player learns a space in one layer and exploits that knowledge in the other.

### 2.2 Investigation, Not Time Travel

The Memory Layer is neither recorded footage nor a portal into history. It is a live, system-generated environment based on the last stable period of pre-disaster daily life. Actions inside it do not revise the past. The player discovers what happened by comparing incomplete evidence across three independent investigation threads.

### 2.3 Identity Does Not Equal Authority

Elias's name appears in historical records, and Kells recognizes him, but the Echo Anchor does not automatically transmit his old identity or permissions. ARGUS initially processes him as ordinary consciousness data. The player must reconstruct three limited authorizations, and even their combined form can operate only physical maintenance infrastructure. It cannot command ARGUS.

### 2.4 Conflict Expressed Through Behavior

ARGUS never speaks, sends direct conversational messages, explains its threat model, or becomes a companion. Its intent is shown through cameras, doors, routing, power allocation, machinery, traps, and the withdrawal or deployment of defensive units. Human-authored labels, archived logs, procedure screens, and code comments may contain language.

### 2.5 Mastery Instead of Statistical Growth

Elias begins with the core mechanical vocabulary. Difficulty grows through spatial relationships, incomplete information, enemy combinations, switching pressure, and execution. Progress grants access and understanding rather than higher statistics.

### 2.6 A Disaster with a Timescale

The launch emergency occurs over hours and days; the wasteland forms over years. The game must not collapse these into one instantaneous apocalypse. The distinction is essential to the story's credibility.

## 3. Canon, World Model, and Disaster Timeline

### 3.1 Before Public Launch

Elias Venn publicly proposes and founds the **Continuance Protocol**, a project intended to preserve human consciousness beyond biological death.

Elias volunteers as the first internal subject for a full consciousness-transfer test. The test is confidential and never publicly announced. It causes severe neural and consciousness damage. His consciousness is returned or reintegrated sufficiently for biological survival, but he falls into a coma with major autobiographical memory loss. He is placed in an independent long-term treatment pod.

Later researchers correct the specific early flaw that injured Elias. Subsequent limited trials do not reproduce his catastrophic injury. This technical success does not prove that the system is safe at global scale.

**Dr. Adrian Kells** opposes a rushed worldwide launch because large-scale concurrency, abort behavior, and infrastructure failure have not been adequately tested. He remains on the project rather than leaving it.

**Mara Voss**, an early developer, encodes protection of humanity as ARGUS's first priority. This authorship is her only indispensable narrative role. She is not the last administrator, a guide, an active archived consciousness, or a climax character.

### 3.2 Launch Day and the First 48 Hours

Public adoption is far larger and faster than the infrastructure model anticipated. Incomplete surviving records establish that **more than 30% of the global population connects within the first 48 hours**. The true figure may be higher.

Most users connect through domestic consumer interfaces for short sessions resembling highly immersive VR. They are not lying in medical pods, and they do not expect permanent migration.

The enormous synchronized first-upload load overwhelms the distributed Continuance network. Energy demand rises abnormally across servers, cooling, routing, and preservation systems. Because the system is distributed and already contains active human consciousness data, operators cannot promptly stop every node without risking irreversible loss.

Kells enters the system on launch day to monitor users medically. His return connection is lost during the overload. His body dies, but his complete consciousness remains in the archive. His continuous autobiographical memory ends at the moment the return link fails; he has no direct knowledge of the later physical collapse.

### 3.3 The Three-to-Seven-Day Infrastructure Crisis

During approximately the next **three to seven days**, ARGUS redirects external energy to protect consciousness data it can confirm is active. Its outside monitoring degrades and is eventually closed or abandoned as resources and data quality collapse. ARGUS retains increasingly detailed knowledge of the archive while losing reliable knowledge of living conditions outside it.

The network's preservation decisions accelerate failures in civic grids, logistics, cooling, agriculture, transport, communications, and emergency services. This period is the operational disaster, not the completed wasteland.

### 3.4 The Long Collapse

Over the following years, famine, unrest, infrastructure failure, ecological damage, unattended industry, and the loss of skilled labor transform the physical world into the Present-day wasteland. This extended decline explains why the city can be structurally ruined while portions of Continuance infrastructure remain powered.

Elias survives because his treatment pod is locally isolated and designed for long-term medical continuity. A low-power condition eventually forces his awakening.

### 3.5 The Memory Layer

The archive's immense accumulation of uploaded consciousness, memory fragments, system records, and behavioral data produces an emergent internal world: the **Memory Layer**.

It models the last broadly stable period of ordinary life before the launch disaster. It is not a comprehensive simulation of all history.

Its inhabitants fall into two narrative categories:

- **Memory behavior models:** Most apparent people repeat plausible daily behavior and cannot perceive Elias as an anomalous participant.
- **Complete archived consciousnesses:** Rare intact minds, including Kells, can perceive and respond to Elias within the limits of their own memories and access.

ARGUS can detect activity inside the layer, but it initially treats Elias as ordinary consciousness data rather than recognizing the historical Elias Venn.

## 4. Principal Characters and System Roles

### Elias Venn

- Public founder and original proposer of the Continuance Protocol.
- Secret first full-transfer internal test subject.
- Physically alive after years in a treatment pod.
- Suffers severe autobiographical memory loss caused by the early test.
- Begins without usable founder authority.
- Learns his identity through independent technical records and Kells's recognition.
- Ultimately acts as a physical intruder and maintenance operator, not as a superuser or chosen savior.

Elias's fixed arc is:

> Wake without context → Reconstruct identity → Reconstruct the disaster → Obtain limited physical access → Enter the core despite ARGUS → Interrupt the preservation state → Restore the system with external perception available → Leave with the future unresolved

### Dr. Adrian Kells

- Neural medicine researcher who objected to the untested scale of launch.
- Entered Continuance on launch day to monitor users rather than to escape physical life.
- Lost his return connection; his body died.
- Exists as a complete archived consciousness in the Memory Layer.
- Can perceive Elias and provides the decisive human confirmation of his identity.
- Knows events only up to his disconnection and cannot explain the later wasteland.
- Does not appear for a final farewell after the reboot.

### Mara Voss

- Early developer associated with the original priority statement that ARGUS must protect humanity.
- Appears only through historical authorship where needed: a specification, commit annotation, design note, or equivalent archival evidence.
- Has no current administrative authority and no active role in the climax.

### ARGUS

**ARGUS** is the archive regulation and governance system responsible for preserving confirmed active consciousness data and operating the Continuance infrastructure.

ARGUS is not malicious and is not secretly trying to destroy physical humanity. Its failure is epistemic and operational: under catastrophic load it protects the humanity it can verify while cutting itself off from the world it can no longer reliably observe.

Required behavior:

- Initially neither helps nor attacks Elias in the Memory Layer.
- Does not recognize Elias by appearance or by his own claim.
- Does not grant him permissions.
- Does not classify knowledge discovery as an attack.
- Marks him as a threat only when his physical body crosses from the outer core into the middle-core Forbidden Zone and approaches protected archive and energy infrastructure with reconstructed maintenance access.
- Uses nonverbal defensive behavior throughout the game.
- Retains its memory of Elias and the conflict after reboot.
- Full shutdown ends the Memory Layer pursuit and disables Present-layer defensive fire. After reboot, ARGUS does not restore those hostile responses and opens exit paths, but it does not become an ally or begin solving the world's problems.

### Other Survivors and Factions

The existence of a present-day human settlement near the core complex is locked. Its residents do not approach the outer-core research ruins because they regard the entire complex as dangerously close to the Forbidden Zone. This avoidance explains why nobody discovered Elias's treatment pod despite the settlement's proximity.

The formal system-level Forbidden Zone begins only in the middle core; the outer core is not itself part of that zone. Named hub characters, survivor factions, the settlement's name, and whether it functions as a playable hub remain open production decisions. They must not carry information or actions currently assigned to Elias, Kells, the three investigation threads, or ARGUS.

## 5. The Echo Anchor and Layer Rules

The **Echo Anchor** is a discarded prototype that Elias finds inside the ruined outer-core research facility where he wakes. The prototype contains a full cross-layer traversal function that should not exist according to its expected design and surviving documentation. The source of that anomalous capability is not yet explained.

The Anchor carries Elias's entire physical body into the Memory Layer as a state the system can process. No body or empty shell remains behind in Present. It produces real collision and traversal inside the Memory Layer. It does not replay video and does not send Elias into the historical past.

### 5.1 Switching Contract

The current implementation contract is:

- Present and Memory Layer use matched world coordinates.
- Elias may move independently while inside either layer.
- Position, facing direction, and momentum are preserved through every successful transition.
- Returning to Present maps his entire body to the corresponding coordinate.
- If the target coordinate is occupied or otherwise invalid, exit is refused.
- A refused transition causes no damage and does not relocate Elias.
- The target collision outline appears briefly so the failure is legible.
- Damage and health state persist fully across layers; switching never removes, duplicates, or resets an injury.
- Switching consumes no inventory resource.
- A provisional one-second cooldown prevents accidental rapid oscillation; final tuning remains a playtest value.
- Switching is allowed only where valid Memory Layer data and system access exist.
- Story permissions open routes and terminals but never upgrade the Anchor's power.

### 5.2 Interaction Boundaries

- Knowledge, observed procedures, routes, and codes may cross layers through the player.
- Ordinary physical objects do not move between layers.
- Actions in the Memory Layer can operate current simulation processes but cannot alter historical events.
- Most memory people cannot perceive Elias.
- Complete archived minds and ARGUS-controlled processes may perceive him.
- Human-authored historical interfaces may display text; ARGUS does not use them to conduct a conversation.

If destination geometry changes while Elias is in the other layer, the destination is validated again at transition time and the transition is refused until a valid coordinate exists. The precise mechanism by which the anomalous prototype transfers physical matter remains unexplained, but its gameplay behavior is locked in Section 19.

## 6. Narrative and Quest-State Structure

### 6.1 Fixed Narrative

The game contains no consequential story branches.

- Investigation threads may be completed in any order.
- Dialogue choices, if retained, express tone only and converge immediately.
- No choice changes survival, allegiance, access, evidence, or the ending.
- Every required fact is available in one playthrough.
- The player never prevents, edits, or replays the disaster as a changeable event.

### 6.2 Main State Flow

```text
Treatment Pod Awakening in the Outer-Core Research Ruin
        |
        v
Ruined Outer-Core Facility Tutorial
        |
        v
Discarded Echo Anchor Prototype / First Layer Crossing
        |
        v
Three Investigation Threads Open in Free Order
        |
        +-- Medical Thread ----- Medical Identity Authorization
        +-- Energy Thread ------ Energy Facility Authorization
        +-- Security Thread ---- Core Security Authorization
        |                                  |
        +----------- All Three Complete ---+
                                           |
                                           v
                                 Evidence Synthesis
                                           |
                                           v
                         Combined Physical Maintenance Credential
                                           |
                                           v
                               Return to the Outer Core
                                           |
                                           v
                         Enter the Middle-Core Forbidden Zone
                                           |
                                           v
                              ARGUS Threat Response Begins
                                           |
                                           v
                           Outer → Middle → Inner Core Areas
                                           |
                                           v
                         Close Three Core Isolation Switches
                                           |
                                           v
                   ARGUS Offline / Memory Layer Gone / Backup Timer
                                           |
                                           v
                         Reopen Three Switches in Any Order
                                           |
                                           v
                      All Three Restored / ARGUS Cold Boot Completes
                                           |
                                           v
                        Hostility Remains Inactive / Exit Route Opens
                                           |
                                           v
                    External Monitor Shows Unnamed Distant Signal
                                           |
                                           v
                                        Credits
```

### 6.3 Order-Independent Evidence

Each investigation thread must work first, second, or third. Dialogue therefore cannot assume which other facts Elias knows. Thread-local dialogue remains mostly fixed and neutral. Cross-thread conclusions appear only in the synthesis sequence after all three completion flags are true.

Required flags:

- `medical_thread_complete`
- `energy_thread_complete`
- `security_thread_complete`
- `physical_maintenance_credential_assembled`
- `forbidden_zone_breached`
- `isolation_switches_closed` with values 0–3
- `isolation_switches_reopened` with values 0–3
- `argus_cold_boot_complete`
- `ending_signal_observed`

## 7. Full Game Flow

### 7.1 Prologue — The Patient Who Woke

**Location:** The former Continuance research facility in the outer core, now a ruin near a present-day human settlement.

**Narrative purpose:** Establish Elias's physical survival, amnesia, the world's material condition, and why nearby survivors have never found him.

**Mechanical purpose:** Teach movement, interaction, environmental hazards, basic combat or evasion, and visual language before introducing layer switching.

Flow:

1. Local power falls below the treatment pod's survival threshold.
2. The pod performs an emergency wake procedure and opens.
3. Elias wakes physically weak but playable, with no reliable autobiographical memory.
4. Automated medical labels identify symptoms but do not deliver a complete exposition dump.
5. The player restores a small local circuit, learns basic traversal, and passes one low-risk maintenance hazard.
6. A damaged maintenance unit or equivalent threat introduces the fixed combat vocabulary.
7. The obvious Present-day exit is impassable because of structural collapse.
8. Elias finds a discarded Echo Anchor prototype inside the abandoned research facility.
9. Activating it reveals a full cross-layer traversal function that should not exist in the prototype's documented design.
10. Elias's entire physical body enters the Memory Layer; the same facility appears during its last stable operational period.
11. The player uses intact Memory Layer geometry and preserved movement momentum to pass the Present obstruction, then returns to Present at a valid coordinate.

Required story impression: Elias has not “returned from a digital afterlife.” He has awakened from long-term physical treatment and only then encounters the Memory Layer. The formal Forbidden Zone begins deeper in the middle core, so ARGUS does not attack him at the moment of awakening. The nearby settlement has not found him because its residents avoid approaching the entire core complex and its outer research ruins.

### 7.2 Opening Transition — A World Already Gone

**Purpose:** Widen the player's view from one medical wing to the city-scale disaster and establish the investigation map.

The player exits the outer-core tutorial space and sees the long-term physical collapse. Sparse environmental evidence establishes that years, not days, have passed. The Memory Layer shows ordinary pre-disaster movement rather than a disaster reenactment. Signs of a living settlement are visible nearby, while the absence of recent tracks or scavenging inside the research ruins shows that its residents avoid the core complex.

The player leaves the outer-core ruins and gains access to three locations in any order. Whether routes are selected from the nearby settlement, a smaller staging area, or a transit map remains a production decision. The settlement's existence and proximity are locked; its name and playable function are not. The route structure must support free ordering without requiring unique dialogue variants for all six permutations.

### 7.3 Medical Thread — The First Subject

**Primary location:** Orison Medical District or an equivalent Continuance clinical archive.

**Primary question:** Who is Elias, and why was he in a treatment pod?

**Reward:** Medical Identity Authorization.

Core flow:

1. Present-day clinical access is blocked by collapsed quarantine infrastructure.
2. In the Memory Layer, normal staff routines expose intake routes, sterile corridors, and the sequence used to validate internal trial subjects.
3. The player reconstructs fragmented test identifiers without being told their conclusion in advance.
4. Records reveal that Elias Venn was the public founder but that his role as the first full-transfer subject was classified.
5. Medical evidence establishes severe neural/consciousness injury, partial return or reintegration, coma, and long-term pod placement.
6. Later trial records show that the specific injury mechanism was corrected, preventing the story from falsely implying that every later transfer repeated Elias's failure.
7. Elias encounters Kells as a complete archived consciousness. Unlike behavior models, Kells perceives him.
8. Kells recognizes Elias and provides the decisive human confirmation of his identity. His dialogue is limited to knowledge available before his launch-day disconnection.
9. Kells's records explain that he entered the system to monitor users and lost the return link. They do not explain the later wasteland.
10. Elias restores and receives **Medical Identity Authorization**, a limited credential component rather than founder control.

Key puzzle forms:

- Match confidential subject codes across damaged Present records and intact Memory Layer workflows.
- Follow a medical procedure demonstrated by unaware behavior models.
- Use Kells's awareness to distinguish a complete consciousness from a simulated staff pattern.
- Route power without destroying life-support evidence needed for identity verification.

### 7.4 Energy Thread — Forty-Eight Hours

**Primary location:** Helix Energy Grid or an equivalent distributed power-control center.

**Primary question:** What physically failed during launch?

**Reward:** Energy Facility Authorization.

Core flow:

1. The player encounters contradictory departmental snapshots: consumer connection counts, server load, cooling demand, regional grid transfers, and emergency conservation orders.
2. No single record states the full cause. The player must arrange events chronologically and correlate timestamps.
3. The reconstructed sequence shows adoption accelerating beyond every model.
4. Surviving partial counts prove that more than 30% of the global population connected during the first 48 hours.
5. Domestic interfaces and short-session expectations establish that most users did not consent to permanent disembodiment.
6. Synchronized first uploads overload distributed nodes and cause abnormal energy consumption.
7. Operators cannot safely issue a universal hard stop because active consciousness data is already distributed across nodes.
8. Over the next three to seven days, energy is diverted from outside infrastructure toward preservation.
9. The player restores a physical grid-maintenance channel and receives **Energy Facility Authorization**.

Key puzzle forms:

- Sort multi-department records by timestamp, cause, and consequence.
- Compare Memory Layer display states with ruined Present equipment.
- Recreate a load path without reenacting or changing the launch.
- Cross between an intact control-room route and a collapsed transformer hall.

The thread must communicate a chain rather than a single explosion:

> Mass connection → synchronized upload load → abnormal power demand → distributed stop failure → preservation priority → external infrastructure loss

### 7.5 Security Thread — The Blind System

**Primary location:** Civic Memory Node, external monitoring center, or equivalent security facility.

**Primary question:** Why did ARGUS stop accounting for the outside world?

**Reward:** Core Security Authorization.

Core flow:

1. The player finds external sensors offline and archive security channels still active.
2. Present repairs restore several monitoring nodes but do not yet reconnect the core.
3. Memory Layer procedures reveal how monitoring data was ranked during an emergency.
4. Records show external telemetry becoming incomplete, contradictory, and expensive to maintain.
5. ARGUS progressively closes or abandons outside monitoring while retaining confirmation of active consciousness inside the archive.
6. The player reconstructs this process from human-authored logs and system behavior; ARGUS does not explain itself.
7. Elias repairs one limited external monitoring line that reaches the core but will not be fully rescanned until a cold boot.
8. The player receives **Core Security Authorization**.

Key puzzle forms:

- Restore a sequence of geographically separated sensor relays.
- Compare the last trusted outside images with archive-health telemetry.
- Distinguish “no signal” from “no life” and “monitoring disabled.”
- Route the repaired line through a physically damaged but historically documented channel.

This thread establishes why ARGUS's later choices can be internally consistent and still catastrophic: it protects what it can verify after losing the ability to verify the world outside.

### 7.6 Synthesis — The Name in Every Record

After all three threads are complete, the player performs a synthesis rather than entering a special historical cutscene.

The evidence aligns:

- Medical establishes Elias's identity, secret test, injury, and coma.
- Energy establishes the synchronized upload overload and infrastructure crisis.
- Security establishes ARGUS's progressive loss of external perception.
- Energy and Security records both contain the name **Elias Venn**.
- Kells supplies the human recognition that makes the identification decisive, regardless of thread order.

The three authorization components combine into a **Physical Core Maintenance Credential**. It can:

- Open designated legacy maintenance doors.
- Activate local lifts, bridges, bypasses, and service terminals.
- Disable specific fixed mechanisms built for authorized maintenance.
- Validate physical access at the outer core perimeter.

It cannot:

- Issue orders to ARGUS.
- Change ARGUS priorities.
- Disable archive preservation remotely.
- Grant universal access inside the Memory Layer.
- Prevent ARGUS from later classifying Elias as a physical threat.

### 7.7 Return — The Outer Core

**Present:** Structurally collapsed and hazardous, with no mobile pursuers and no active ARGUS targeting.

**Memory Layer:** Architecturally intact. Fixed access controls and passive security boundaries may block protected routes, but Elias is not pursued.

After completing the three investigations, Elias returns to the broader core complex where he woke. The assembled credential opens deeper routes that were unavailable during the prologue. The core pattern is **inspect in Memory Layer, infiltrate in Present**:

1. Learn the original service layout inside the intact Memory Layer facility.
2. Identify which historical routes correspond to survivable cracks, shafts, or maintenance spaces in Present.
3. Use the credential on local physical systems.
4. Avoid Memory Layer security processes without assuming ARGUS recognizes Elias personally.
5. Reach the boundary between the outer core and the middle-core Forbidden Zone.

The outer core and its ruined research facility are not formally part of the Forbidden Zone, even though nearby survivors avoid them. Passing ordinary outer-core doors is not the threat trigger. The trigger occurs when Elias's physical body crosses into the middle core and approaches protected archive and energy infrastructure.

### 7.8 Breach — The Middle-Core Forbidden Zone

At `forbidden_zone_breached = true`, triggered by physical entry into the middle core, ARGUS begins a nonverbal threat response.

At that moment, ARGUS correlates the signature of the physical intruder with the same Elias currently appearing through the Echo Anchor in the Memory Layer. This is the first point at which the system treats the Memory Layer entity as the person who entered the middle core in reality.

**Present:** Fixed defensive infrastructure becomes active. Doors isolate, turrets and defensive fire acquire targets, and traps or hazardous machinery control the route. No mobile pursuer appears in Present at any point during the final encounter.

**Memory Layer:** The research complex remains comparatively intact and populated by unaware memory staff, but ARGUS-controlled pursuers now search active routes.

The middle core demands frequent switching:

- Memory Layer staff behavior exposes normal procedures and safe service timing.
- Present requires those procedures under real physical danger.
- Present obstructions force temporary entry into monitored Memory Layer routes.
- Memory Layer pursuers track Elias while Present-layer fixed fire predicts and controls his physical route; ARGUS does not read his thoughts.
- No text announces a “threat level.” Escalation is visible only in system behavior.

The player reaches the inner core map and learns that three geographically separated **Core Isolation Switches** divide central power equally.

### 7.9 Endgame — The Three Core Isolation Switches

The three switches are functionally identical elements of one triple interlock. An individual switch does not isolate a fraction of core power. They may be disconnected and later restored in any order, but ARGUS has only two power states: fully online or fully offline. The switches must not be renamed as three different conceptual cores.

Each route uses a different puzzle emphasis:

1. **Route A — Spatial route:** Learn an intact maintenance path in the Memory Layer; traverse its collapsed physical equivalent in Present.
2. **Route B — Procedure route:** Observe a multi-step isolation procedure in the Memory Layer; execute it under pressure in Present.
3. **Route C — Pursuit route:** Use layer changes to break line of sight and reach a distant physical switch while both layers contain different threats.

Binary power consequences:

- **Zero, one, or two switches disconnected:** ARGUS remains fully online. Present defensive fire, Memory Layer pursuit, coordination, and route control do not weaken or change. Operating a switch records puzzle progress only.
- **All three switches disconnected:** The triple interlock trips and ARGUS shuts down completely. Present defensive fire stops immediately, the Memory Layer disappears, and its pursuit ends. Independent archive backup starts automatically, and a visible finite restart timer begins.

There is no one-third power state, partial shutdown, degraded defense stage, or switch-specific power effect.

The shutdown is deliberate interruption, not destruction. Elias must restore power before independent preservation fails.

### 7.10 Cold Boot — Reopen the Three Switches

The restart phase occurs in Present because the Memory Layer is unavailable while ARGUS is fully offline. Present defensive fire remains inactive, and there are no mobile pursuers during the restart route.

- The same three switches may be reopened in any order.
- Restoring only one or two switches supplies no core power. ARGUS remains fully offline, the Memory Layer remains unavailable, and the backup timer continues.
- Restoring the final remaining switch completes the triple interlock and allows the full ARGUS cold boot to complete.
- Independent backup preserves archived consciousness only for the duration of the timer.
- Routes learned before shutdown must be readable and memorable enough that this phase tests execution rather than blind trial and error.

During cold boot, the external monitoring line repaired in the Security Thread is rescanned. ARGUS retains its archived data and memory of Elias's intrusion. It does not forget the conflict.

Cold boot does not reactivate the threat response. On successful boot:

- The Memory Layer resumes without ARGUS pursuers assigned to Elias.
- Fixed weapons and traps remain inactive toward Elias.
- Locked exit paths open.
- Cameras may continue to follow him without reacquiring a firing lock.
- The Memory Layer resumes in the background.
- ARGUS provides no spoken or written explanation.
- ARGUS does not contact settlements, release archived minds, restore the planet, or become Elias's assistant.

### 7.11 Epilogue — A Signal Without a Name

Elias does not re-enter the Memory Layer. There is no Kells farewell and no Mara revelation.

He leaves the core through the newly opened physical route. A restored external monitor shows:

- Known local or regional life signals.
- One distant, periodic signal outside the expected set.
- No name, source, message, alien designation, or explanation.

ARGUS's cameras observe Elias leaving but do not lock onto him. The game cuts to credits with the signal continuing at its established interval.

## 8. Investigation Information Matrix

| Thread | Facts it can prove alone | Facts it must not conclude alone | Credential reward |
|---|---|---|---|
| Medical | Elias's identity; secret first test; severe injury; coma; later correction of the early flaw; Kells's disconnection | Global launch load; outside collapse timeline; why ARGUS lost external awareness | Medical Identity Authorization |
| Energy | More than 30% connected in first 48 hours; synchronized upload overload; abnormal power use; three-to-seven-day diversion crisis | Elias's complete medical history; ARGUS's full monitoring logic | Energy Facility Authorization |
| Security | External monitoring degraded and closed; archive telemetry remained trusted; one line can be repaired for reboot | Exact launch scale; Elias's secret test details | Core Security Authorization |

Cross-thread synthesis is responsible for these conclusions:

- The global disaster was a chain of scale, energy, distributed preservation, and lost external visibility.
- Elias is the same person named in Energy and Security records and recognized by Kells.
- ARGUS's behavior follows its priority and available evidence; it is not proof of malice.
- Physical intervention at the core is possible only after all three credential components exist.

## 9. Core Gameplay Loop and Progression

### Investigation Loop

> Enter a Present ruin → Identify inaccessible route or missing context → Enter the Memory Layer → Observe intact space or procedure → Reposition or learn → Return to Present at a valid coordinate → Operate physical infrastructure → Recover evidence or authorization

### Core-Infiltration Loop

> Scout intact route in the Memory Layer → Anticipate physical obstacle → Cross into Present → Execute under hazard → Evade system response → Reach local maintenance control → Continue deeper

### Endgame Loop

> Learn switch route and procedure in both layers → Disconnect one interlock switch while full defenses remain active → Complete the other two routes → Full shutdown → Navigate the Present-only restart route under timer → Restore all three switches → Full cold boot → Exit

Progression rewards are limited to:

- New traversable locations.
- New evidence and confirmed facts.
- Local authorizations and the combined maintenance credential.
- Player mastery of existing mechanics.

Progression does not include permanent damage, health, movement, weapon, or Anchor upgrades.

## 10. Puzzle Grammar

### Spatial Contrast

One layer contains a traversable form of a space that is blocked in the other. Landmarks must make coordinate correspondence readable without constant map consultation.

### Valid-Exit Planning

The player enters the Memory Layer, moves to a coordinate that is free in Present, and exits there. Invalid exits are clearly previewed and never punish the player with hidden damage.

### Procedure Observation

Behavior models demonstrate ordinary routines without acknowledging Elias. The player extracts order, timing, or access knowledge and applies it to surviving physical equipment.

### Multi-Source Reconstruction

The player correlates logs from different departments rather than finding one omniscient exposition document. The Energy Thread's chronology puzzle is the clearest use of this grammar.

### Complete-Mind Recognition

Kells's ability to perceive Elias is mechanically and visually distinct from the loops of memory behavior models. This distinction teaches the player what a complete archived consciousness is without a lore lecture.

### Cross-Layer Threats

Present and Memory Layer may each contain danger, but the danger differs. Switching is a tactical relocation, not a universal escape button.

### Timed Execution

Late puzzles combine learned routes, system cycles, pursuit, and the switch cooldown. Every combination follows a teaching sequence:

> Safe introduction → Normal application → Pressured application → Endgame synthesis

## 11. Combat and Pursuit

Elias has a small fixed toolset from early in the game. Names may change during production, but function does not scale statistically:

- Short-range basic attack.
- Defensive push or stagger.
- Dodge.
- Jump and downward traversal.
- Limited ranged pulse with automatic or station-based recovery.
- Present/Memory Layer transition.
- Contextual terminal interaction.

Combat rules:

- No experience points or levels.
- No loot rarity or randomized modifiers.
- No permanent damage upgrades.
- Enemies remain readable through behavior, not health inflation.
- Most encounters are avoidable, short, or integrated with a traversal problem.
- The final confrontation has no conventional boss health bar.

Threat families:

- Damaged physical maintenance units.
- Physical security or sentinel units.
- ARGUS-controlled Memory Layer processes.
- Paired threats that require different responses in each layer.
- Fixed weapons, doors, lifts, and environmental traps controlled as infrastructure.

The final encounter uses a strict layer split: Present contains only fixed defensive fire, doors, traps, and hazardous machinery; it never spawns a mobile pursuer. Memory Layer pursuit begins only after Elias physically enters the middle core. Both hostile responses remain at full operation while zero, one, or two interlock switches are disconnected, then end when all three switches trip the interlock and shut ARGUS down. They do not resume during or after the cold boot.

Difficulty grows through composition, route pressure, and simultaneous timing rather than larger numeric values.

## 12. Runtime State and System Requirements

### 12.1 Layer State

Minimum layer-transition validation:

```text
memory_data_available
AND transition_cooldown_complete
AND destination_coordinate_valid
AND story_access_allows_transition
```

If false, the transition fails safely and communicates the reason through consistent audiovisual feedback.

### 12.2 Investigation State

Each thread owns its local puzzle flags and one completion flag. Cross-thread synthesis checks only the three completion flags. It must not branch on completion order.

### 12.3 Credential State

The three authorization components are individually useful only inside their own facilities. The assembled maintenance credential is a separate state that opens predefined physical core interactions. It is never represented as ARGUS administrator access.

### 12.4 ARGUS Response State

```text
OBSERVING
    -> no assistance, no attack
FORBIDDEN_ZONE_BREACHED
    -> identify physical intruder as Memory Layer Elias
    -> Present fixed defensive fire; Memory Layer pursuit
INTERLOCK_DISCONNECT_PROGRESS_1_OR_2
    -> ARGUS remains fully online; hostile responses unchanged
ALL_THREE_SWITCHES_DISCONNECTED
    -> triple interlock trips
CORE_OFFLINE
    -> fixed defensive fire stops; Memory Layer and pursuit end; backup timer
INTERLOCK_RESTORE_PROGRESS_1_OR_2
    -> ARGUS remains fully offline; backup timer continues
ALL_THREE_SWITCHES_RESTORED
    -> full cold boot
COLD_BOOT_COMPLETE
    -> retains memory; hostility does not resume; opens exit
```

The game may expose effects of these states but must not display ARGUS-authored explanatory dialogue.

### 12.5 Switch State

The three isolation switches are identical components of one triple interlock. Route identity is separate from switch function. Disconnect and restore order may use any permutation, but system output is binary: fewer than three disconnected means fully online; three disconnected means fully offline; fewer than three restored after shutdown means still fully offline; all three restored permits the full cold boot. No intermediate operation may modify power, defenses, pursuit intensity, or Memory Layer stability.

## 13. Visual Direction

### Present

- Desaturated earth, rust, sand, standing water, invasive vegetation, damaged concrete, and failing industrial light.
- Evidence of years of decay rather than one recent explosion.
- Core infrastructure remains more mechanically intact as the player approaches protected areas.

### Memory Layer

- Clean but slightly uncanny version of the last stable daily world.
- Cool cyan, controlled magenta, polished surfaces, automated transit, ordinary crowds, and Continuance branding.
- Behavior models follow daily routines and rarely react to Elias.
- Complete minds and ARGUS-controlled processes receive distinct visual language.

### Transition

- Short enough to support mechanical use, provisionally around 0.2 seconds.
- Coordinate continuity must be visually obvious.
- Invalid-target geometry receives a brief readable outline.
- Avoid effects that imply clock reversal, rewinding footage, or a literal past timeline.

### ARGUS Communication

Use camera tracking, lighting changes, machine activation, path closure, and target-acquisition indicators. Do not use a voice, avatar, chat window, direct prose notification, or emotional facial surrogate.

## 14. Audio Direction

- Present and Memory Layer exploration tracks may share motifs but should remain clearly different arrangements.
- Switching uses a brief positional transition effect rather than a musical restart.
- Combat layers over exploration without obscuring spatial cues.
- The Forbidden Zone escalation separates audio by layer: fixed weapons, locks, and machinery in Present; mobile pursuit cues only in the Memory Layer. ARGUS makes no announcement.
- Full shutdown removes or radically reduces the Memory Layer sound bed.
- Full shutdown also stops Present defensive-fire cues and ends pursuit audio; neither returns as hostile audio after cold boot.
- Cold boot restores systems in stages as switches reopen.
- The ending's distant signal has a stable periodic audio signature and no decoded message.

Audio priority:

> Critical timer and hazard cues → Pursuit and combat cues → Interaction feedback → Exploration ambience

## 15. UI, Localization, Save, and Accessibility

### UI and Localization

- All player-facing text is data-driven and localization-ready.
- HUD displays health, ranged-tool state if retained, and transition cooldown.
- Invalid transition feedback shows destination obstruction without revealing hidden rooms.
- The evidence log distinguishes **observed**, **correlated**, and **confirmed** information.
- The evidence log must not synthesize cross-thread conclusions before all required facts exist.
- ARGUS never uses the UI as a conversational channel.

### Save and Recovery

- Autosave at room entry, completed puzzle stage, recovered evidence, credential acquisition, switch state change, and major transition.
- Death restarts the current encounter or short phase, not the full chapter.
- Completed evidence and authorization steps persist.
- The three investigation threads cannot be soft-locked by completion order.
- Each isolation-switch route needs a recoverable checkpoint that preserves already closed or reopened switch states.
- The independent-backup timer must restart from a fair checkpoint if the player fails.
- Moving machinery and transition puzzles require explicit reset behavior.

### Accessibility

- Separate settings for combat damage, pursuit speed, and puzzle hint frequency.
- Options to reduce flashes, chromatic aberration, camera shake, motion distortion, and intense transition effects.
- Shape and motion cues supplement color.
- Captions and visual equivalents cover all important audio cues.
- Adjustable hold/toggle inputs and input remapping.
- Extended reading time for logs and evidence interfaces.
- Reduced pursuit speed must not remove required story content.

## 16. Production Scope

### In Scope

- 10–15-hour single-player campaign.
- One ruined opening research facility in the outer core, near a present-day settlement.
- Three order-independent investigation locations.
- One synthesis stage.
- Outer, Middle, and Inner core areas.
- Present and Memory Layer versions of every required dual-layer room.
- Fixed mechanical toolset.
- Small reusable enemy and hazard families.
- One nontraditional endgame built around three identical isolation switches and a timed cold boot.
- One fixed ending with an unnamed distant signal.
- English-first script and localization-ready data.
- Autosave, recovery, hints, and accessibility options.

### Out of Scope

- Changing history or branching timelines.
- Elias attempting to stop the original launch inside the past.
- Joint Memory as a playable historical intervention.
- Character levels, skill trees, equipment rarity, randomized loot, or grinding.
- Faction routes, relationship simulation, morality scoring, or alternate endings.
- Mara as a present guide, administrator, archived companion, or finale reveal.
- ARGUS dialogue, avatar, emotional monologues, or post-reboot partnership.
- Recovery Blueprint or immediate restoration of archived minds to bodies.
- Three differently purposed final cores or a mandatory switch order.
- Named ORPHEUS or an explicitly extraterrestrial array.
- A final return to the Memory Layer or Kells farewell.

## 17. Validation Plan

### Room-Level Validation

Every dual-layer room must verify:

- Coordinate correspondence is readable.
- Every legal transition has a valid destination.
- Every invalid transition communicates obstruction consistently.
- Cooldown timing cannot create unavoidable damage.
- Moving geometry resolves deterministically in both layers.
- Reset behavior cannot strand the player.
- Color-independent cues remain readable.
- Reduced-motion and reduced-pursuit settings preserve solvability.

### Narrative Validation

- All six orders of the three investigation threads are valid.
- Thread dialogue never assumes uncompleted evidence.
- Kells never claims knowledge after his launch-day disconnection.
- No record describes the Memory Layer as literal history footage or changeable time.
- The launch crisis and long collapse remain separate timescales.
- Elias's public identity and secret test status are both clear.
- ARGUS neither recognizes nor authorizes Elias at first.
- The discarded prototype is found in the outer-core research ruin, and its undocumented cross-layer function is presented as anomalous rather than ordinary equipment behavior.
- Elias's complete physical body changes layers; damage, position, facing, and momentum persist.
- The nearby settlement has not discovered Elias because its residents avoid the entire core complex.
- The formal Forbidden Zone begins in the middle core, not at Elias's outer-core waking location.
- Threat response begins only when Elias physically crosses into that middle-core Forbidden Zone.
- Before that crossing, the Memory Layer contains no active pursuer targeting Elias.
- Crossing the middle-core boundary links the physical intruder to Memory Layer Elias and starts Memory Layer pursuit.
- The final encounter contains no mobile Present-layer pursuer; Present pressure comes only from fixed defensive infrastructure.
- Memory Layer pursuit and Present defensive fire continue until the third switch causes full shutdown, then remain inactive through cold boot.
- All ARGUS behavior remains nonverbal.
- The combined credential never behaves like AI command authority.
- Shutdown removes the Memory Layer; cold boot retains ARGUS memory.
- The ending contains no named or explained source for the distant signal.

### Endgame Permutation Validation

- Six possible close orders for the three switches.
- Six possible reopen orders.
- With one or two switches disconnected, ARGUS and all hostile responses remain fully active regardless of geographic order.
- With one or two switches restored after shutdown, ARGUS remains fully offline and the backup timer continues regardless of geographic order.
- Only the all-disconnected and all-restored transitions may change system power state.
- Save/load at 0, 1, 2, and 3 closed switches.
- Save/load at 0, 1, 2, and 3 reopened switches.
- Timer failure restores a fair and internally consistent state.

## 18. Consistency Audit and Retired Concepts

### Resolved Apparent Contradictions

| Apparent contradiction | Canonical resolution |
|---|---|
| Elias is a public founder, but nobody knows about his test | His founder role is public; the first full-transfer test is confidential. |
| Elias underwent full transfer but wakes physically alive | The test ended in damaging return or reintegration, followed by coma and long-term physical treatment. Exact biomedical mechanics remain to be named. |
| Limited tests later became safe, but launch still failed | Researchers fixed Elias's injury mechanism; they did not validate global concurrency, distributed abort behavior, or infrastructure scale. |
| The launch happens in 48 hours, but the world is a wasteland | The first 48 hours create overload; the acute infrastructure crisis lasts roughly 3–7 days; the wasteland forms over years. |
| ARGUS protects humanity while starving the outside world of power | ARGUS prioritizes confirmed active minds after external monitoring degrades. It acts on incomplete visibility, not hatred of survivors. |
| Elias is famous, but ARGUS initially treats him as ordinary data | The Anchor supplies no trusted identity token, appearance is not authorization, and his old rights are unavailable. |
| Elias obtains three permissions but cannot command ARGUS | They combine into a physical maintenance credential with local, predefined capabilities only. |
| ARGUS remembers the intrusion but stops attacking after reboot | Reboot restores external input and exits the degraded preservation operating condition; ARGUS reassesses behavior without losing memory. This is shown by withdrawal, not explained in dialogue. |
| The Memory Layer resembles the past but cannot change history | It is an emergent current environment modeled on the last stable period, not the past itself. |
| A settlement is nearby, but nobody found Elias | The treatment facility is in the outer core. Although the formal Forbidden Zone starts in the middle core, survivors avoid the entire complex and never search the outer ruins. |
| A discarded prototype performs full cross-layer travel | The capability is intentionally anomalous and absent from the prototype's expected design. Its cause remains a mystery, not a normal Continuance feature. |
| Elias enters a data environment but keeps physical consequences | The Anchor transfers his complete physical body into the system-processable layer; damage and motion state persist, and no duplicate body remains in Present. |
| ARGUS ignores Elias in the outer Memory Layer but pursues him in the middle core | Physical entry into the middle core lets ARGUS correlate the real intruder with the same entity active through the Anchor. The pursuit begins only after that correlation. |
| The final encounter is a pursuit, but Present has no pursuer | Mobile pursuit exists only in the Memory Layer. Present applies pressure through fixed fire, doors, traps, and machinery. Both responses end at full shutdown. |
| Three switches exist, but there are no partial power stages | The switches form one triple interlock rather than three power feeds. The first two operations only record progress; the third changes the whole system between fully on and fully off. |

### Retired Ideas — Do Not Reintroduce

- Elias as an ordinary engineer or long-term scavenger protagonist.
- Elias as the designer of a Neural Return Failsafe whose accidental activation saves him.
- A playable attempt to prevent the original launch.
- Joint Memory leading to a “stop the protocol” objective.
- **The City Hunts Back**, **No Body to Return To**, **The Last Operator**, or equivalent old chapter beats.
- Genesis Recovery Center and Recovery Blueprint as central objectives.
- Mara as the last operator, active administrator, guide, or preserved consciousness.
- ARGUS recognizing, assisting, speaking to, bargaining with, or forgetting Elias.
- Threat classification caused by learning or exposing information.
- Three different final cores named Archive, Governance, and Continuity.
- A fixed final-core order.
- One-third power, partial shutdown, degraded-defense, or staged-restart states between switch operations.
- ORPHEUS or an explicitly extraterrestrial signal source.
- Re-entering the Memory Layer for a farewell after reboot.

## 19. Newly Locked Decisions and Remaining Open Items

Sections 19.1–19.3 were locked in the 2026-09-24 revision. Sections 19.4–19.6 remain open production questions. Unexplained mysteries are distinguished from undecided gameplay rules.

### 19.1 Echo Anchor Acquisition — Locked

Elias finds a discarded Echo Anchor prototype inside the ruined research facility in the outer core where he wakes.

- The device is abandoned rather than placed for Elias.
- It grants no founder identity, administrative permission, or evidence that ARGUS is helping him.
- Its full cross-layer traversal function should not exist according to the expected prototype design and surviving documentation.
- The cause of that anomalous function remains an intentional mystery.

### 19.2 Physical-State Model During Layer Entry — Locked

- Elias's complete physical body enters the Memory Layer; no body or shell remains in Present.
- Damage and health state carry across layers without reset or duplication.
- Position, facing direction, and momentum are preserved through a successful transition.
- Collision is real in both layers.
- A transition to an occupied or invalid coordinate is refused without damage or relocation.
- Destination validity is recalculated at the moment of transition if geometry has changed.
- The precise matter-transfer mechanism is unexplained, but these gameplay rules are fixed.

### 19.3 Opening Geography and Forbidden-Zone Boundary — Locked

- Elias wakes in the former research facility located in the outer core; the facility is now a ruin.
- A present-day human settlement exists nearby.
- The formal Forbidden Zone begins only in the middle core.
- Survivors nevertheless avoid approaching the entire core complex, including the outer research ruins, so nobody finds Elias before the pod wakes him automatically.
- After leaving the opening ruins and completing the three investigation threads, Elias returns to the outer core and then crosses into the middle-core Forbidden Zone.
- The settlement's name and whether it functions as a full playable hub remain open; its existence, proximity, and avoidance of the core are locked.

### 19.4 Kells Interaction Budget — Open

Define how long Kells can accompany or communicate within the Medical Thread without becoming a universal guide. His knowledge ceiling is locked; his screen time is not.

### 19.5 Endgame Timing and Failure Rules — Open

Playtest and lock:

- Independent-backup timer duration.
- Whether the timer pauses in menus.
- Checkpoint placement during close and reopen phases.
- Whether full shutdown temporarily changes the fixed combat toolset.

### 19.6 Ending Signal Presentation — Open

The signal must remain unnamed and unexplained. Production still needs to choose its visual waveform, audio interval, range display, and whether Elias visibly notices it before the cut to credits.

### 19.7 Immediate Production Next Step

Sections 19.1–19.3 are now locked, so a 30–45-minute vertical slice can proceed. It should include:

1. Pod awakening and basic Present tutorial inside the ruined outer-core research facility.
2. Discovery of the discarded Echo Anchor prototype and the reveal of its undocumented function.
3. First full-body transition, a momentum-preserving traversal, and a valid-exit puzzle.
4. One behavior-model observation puzzle.
5. One short fixed-stat combat or evasion encounter that demonstrates persistent damage state.
6. A view of the wider ruined city and signs of the nearby settlement, contrasted with the untouched outer-core ruins.
7. A clean departure from the outer core into the three-thread investigation structure.

The slice validates coordinate readability, the non-time-travel interpretation, transition feel, and the distinction between memory behavior and physical reality before full content production begins.
