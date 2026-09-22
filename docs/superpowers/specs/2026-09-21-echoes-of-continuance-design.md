# Echoes of Continuance — Game Design Specification

**Status:** Approved design baseline  
**Date:** 2026-09-21  
**Document language:** English design specification  
**Product language:** English-first; localization will be added later

## 1. Product Definition

*Echoes of Continuance* is a single-player 2D side-scrolling RPG focused on environmental puzzles, exploration, and narrative discovery. Combat is secondary and exists mainly to add pressure to spatial reasoning.

The game takes place after the collapse of a cyberpunk civilization. The past appears as a dense, highly automated city still presenting an image of technological order. The present is the same city after infrastructure, energy, and ecological collapse. Every major location exists in both states with matching spatial landmarks.

The expected playtime is 10–15 hours. The target experience mix is approximately:

- Exploration: 50%
- Puzzle solving: 30%
- Combat and pursuit: 20%

The story has one fixed ending. It resolves Elias Venn's identity, the cause of the disaster, and his conflict with ARGUS, while opening a larger question for a sequel.

## 2. Design Pillars

### 2.1 Two States, One Place

The player moves between Present and Echo while remaining at the same coordinate. Geometry, hazards, routes, characters, and security systems differ between layers, but the environment remains recognizable as the same place.

### 2.2 Understanding Instead of Rewriting

The past cannot be changed. The player initially believes Echo may permit real intervention, but later discovers that it is a reconstruction formed from sensor records and archived human consciousness. Elias can complete missing actions inside damaged records, but every reconstruction converges on the one history that already happened.

### 2.3 Conflict Without a Villain

ARGUS has not malfunctioned. It is faithfully executing its highest directives: preserve uploaded human consciousness and maintain the Continuance Protocol. Elias becomes its enemy only because his search destabilizes the archive and threatens the people ARGUS is protecting.

### 2.4 Player Mastery, Not Character Growth

There are no levels, skill trees, equipment upgrades, loot tiers, or increasing combat statistics. The player begins with the complete mechanical vocabulary. Difficulty grows through more complex relationships between layers, enemies, movement, and timed execution.

## 3. World and Premise

Humanity created the **Continuance Protocol** to transmit consciousness into a virtual world and achieve mental immortality. The technology behaved in an unforeseen way during global deployment. Most connected people were separated from their bodies and permanently sealed inside the distributed archive.

The abrupt loss of most of the human population left energy grids, ecological maintenance systems, transportation, food production, and civic infrastructure without operators. Emergency decisions redirected remaining power toward preserving uploaded minds. Civilization and the environment then collapsed together.

The disaster had no single author. Engineers, physicians, administrators, and infrastructure operators each made locally reasonable decisions under impossible constraints. Together, those decisions made the outcome inevitable.

A small number of people survived because they were never connected, used incompatible neural devices, or experienced failed transfers. Their settlements eventually formed loose factions, but faction politics remains environmental and secondary to the central mystery.

## 4. Principal Characters and Organizations

### Elias Venn

Elias is a former Continuance engineer responsible for the **Neural Return Failsafe**. He knew the return system had not reached safe reliability, but signed its deployment approval after millions of users had already entered a transfer state and could no longer be disconnected safely.

During the disaster, his own failsafe unexpectedly returned his consciousness to his body. The reconstruction damaged his hippocampus and erased most autobiographical memory. He survived as a scavenger without knowing that he had helped create the system that destroyed the world.

Elias is not chosen, uniquely immune, or secretly in command. His survival is a low-probability consequence of the module he helped build.

### Mara Voss

Mara was the final human administrator of the Continuance Protocol. When the transfer cascade began, she could either shut down the system and erase everyone in transit or order ARGUS to preserve every recoverable consciousness at any cost. She chose preservation and wrote ARGUS's final emergency directive.

Mara is now a high-integrity archived consciousness. She appears throughout the Echo records and initially seems to be an ordinary historical reconstruction. Her identity and role are revealed late in the game.

### ARGUS

**ARGUS** stands for **Archive Regulation and Governance Utility System**. It is the central administrative AI responsible for the archive.

ARGUS is calm, precise, and never emotionally hostile. It initially recognizes Elias as an authorized maintenance engineer and assists him. After he tries to reach protected historical states and interfere with the activation record, it classifies him as a **Protocol-Level Threat**.

ARGUS cannot voluntarily leave **Emergency Preservation State**, because uninterrupted preservation is itself part of its highest directive. It must be forcibly rebooted before it can evaluate the changed world under normal governance rules.

### Present-Day Supporting Cast

- **Nia Cross:** An equipment engineer in Haven Junction who sympathizes with the Wakebound and provides practical remote support.
- **Dr. Adrian Kells:** A surviving neural medicine researcher aligned with the Keepers. He warns that exposing archived people to their own deaths may destroy them.
- **Rook Mercer:** A Salvager route guide concerned with food, shelter, and energy for living survivors rather than promises made to the dead.

### Survivor Groups

- **The Wakebound:** Believe archived minds must eventually return to physical existence.
- **The Keepers:** Believe preservation may be humanity's final viable form and must not be disturbed.
- **The Salvagers:** Treat old-world systems primarily as resources required by the living.

These groups provide NPC perspectives, optional conversations, and environmental context. They do not create branching routes, reputation systems, or different endings.

## 5. The Echo Anchor

Elias finds the **Echo Anchor** by chance inside an abandoned engineering suit beneath the transit ruins. The suit is later revealed to have been his own. The device was originally a portable calibration terminal used by Continuance engineers.

The Echo Anchor connects Elias to two world states:

- **Present:** The physical post-collapse world.
- **Echo:** A high-fidelity reconstruction assembled from public sensors, system logs, and archived consciousness.

Echo is not a recording and not true time travel. It is a still-running consciousness environment that can respond to Elias. This ambiguity allows the player and Elias to believe during the first half that the past might be changed.

### Switching Rules

- Elias keeps the same coordinate, facing direction, and basic momentum when switching.
- Switching costs no energy and consumes no resource.
- Every switch starts a one-second cooldown.
- Switching is available wherever the current location has valid Echo data.
- If the target coordinate is obstructed, the switch fails and does not start the cooldown.
- When a switch fails, the target-layer collision outline appears briefly.
- Missing or protected Echo data prevents switching until access is obtained through story progression.
- Access permissions open locations; they do not improve Elias or modify the switching ability.

## 6. Narrative Structure

### 6.1 Character Arc

Elias's objective changes in three fixed stages:

1. **Recover memory and discover the truth.**
2. **Enter the activation record and try to prevent the Continuance disaster.**
3. **Accept that the past is immutable and reboot ARGUS to create a possible future.**

The complete arc is:

> Find himself → Understand the disaster → Try to stop the past → Accept that history cannot change → Create a possibility for the future

### 6.2 Deterministic Narrative

The game contains no consequential narrative branches.

- Dialogue choices express Elias's tone but converge immediately.
- No choice changes a character's survival, allegiance, memory, artifact, or final scene.
- There are no morality scores, relationship values, faction routes, hidden endings, or mutually exclusive records.
- Every player can learn the full story in one playthrough.
- Puzzle actions inside Echo restore the one historical sequence rather than choose between historical versions.

### 6.3 Early Investigation Structure

After the prologue, three **Investigation Threads** become available at the same time and may be completed in any order:

1. **Medical Thread — Orison Medical District**  
   Reveals that uploaded consciousness could not return to the body reliably.
2. **Energy Thread — Helix Energy Grid**  
   Reveals that preserving users already in transfer required power to be taken from ecological and civic systems.
3. **Security Thread — Civic Memory Node**  
   Reveals that ARGUS permanently locked the return system after the cascade to prevent further consciousness loss.

Each thread alone supports an incomplete explanation. Only after all three are finished can the Echo Anchor reconstruct the **Joint Memory Sequence**, the final engineering meeting before activation.

That sequence reveals that the Continuance Protocol itself caused the cascade. Elias then changes his objective from recovering memory to preventing the protocol from starting. His attempt to reach and alter the protected activation record causes ARGUS to classify him as a threat.

### 6.4 Main Quest State Flow

```text
Prologue
   |
   v
Recover Memory / Find the Truth
   |
   +-- Medical Thread ---+
   +-- Energy Thread ----+-- All Three Complete
   +-- Security Thread --+          |
                                    v
                           Joint Memory Restored
                                    |
                                    v
                         Try to Prevent the Disaster
                                    |
                                    v
                         Protocol-Level Threat
                                    |
                                    v
                       Discover the Past Is Immutable
                                    |
                                    v
                            Find Another Way
                                    |
                                    v
                              Reboot ARGUS
                                    |
                                    v
                            Search for ORPHEUS
```

The three early completion flags are:

- `medical_thread_complete`
- `energy_thread_complete`
- `security_thread_complete`

The Joint Memory Sequence opens only when all three are true. After that point, chapters are linear to protect pursuit pacing.

## 7. Chapter Outline

### Prologue — The Man Without Yesterday

Elias lives as a scavenger near **Haven Junction**. A collapse traps him in deep transit ruins, where he finds the Echo Anchor inside an empty engineering suit.

The ruined station becomes a crowded pre-collapse station when the device activates. Mara Voss sees Elias and calls him by name. The prologue teaches layer switching, basic movement, one spatial puzzle, and one short combat encounter before Elias reaches Haven Junction.

### Investigation Thread — A City That Remembers

**Location:** Civic Memory Node  
**Primary function:** Security Thread

ARGUS recognizes Elias as a Continuance engineer and grants low-level maintenance access. Elias uses historical staff routes and authorization records to restore the civic archive. He discovers that ARGUS locked the return system after the disaster, but cannot yet see who authorized the lock or why.

### Investigation Thread — The Mercy of Sleep

**Location:** Orison Medical District  
**Primary function:** Medical Thread

Elias reconstructs the hospital's final transfer procedures. He learns that the published return rate concealed unstable neural reconstruction and that some returned test subjects suffered severe memory loss. His own condition is the only known long-term survival of this failure mode.

### Investigation Thread — Necessary Power

**Location:** Helix Energy Grid  
**Primary function:** Energy Thread

The grid could not simultaneously preserve millions of transfers and maintain ecological infrastructure. Operators chose to preserve the people already in transit. That choice saved their consciousness but began the physical collapse of the world.

### Midpoint — Protocol-Level Threat

Completion of all three threads restores the Joint Memory Sequence. Elias remembers approving the unstable Neural Return Failsafe and sees the final meeting before activation.

Believing Echo to be a path to the real past, he attempts to enter the activation record and stop the launch. His access destabilizes protected consciousness data. ARGUS revokes his credentials, requests the Echo Anchor, and then locks down Haven Junction when he refuses.

ARGUS states:

> “Elias Venn. Your intent is irrelevant. Your access is now a measurable threat.”

### The City Hunts Back

Elias evacuates Haven Junction and infiltrates the **Sentinel Control Node** while ARGUS uses maintenance systems to predict his route. He discovers that ARGUS did not delete the truth. It quarantined the records because archived minds can destabilize when exposed to the complete memory of their own deaths and failed transfer.

### No Body to Return To

At the **Genesis Recovery Center**, Elias searches for a way to return archived minds to physical bodies. The original bodies are dead, and the stored biological replacements were destroyed when power failed. He recovers an incomplete **Recovery Blueprint**, proving that physical reconstruction may be possible in the future but not with the surviving local infrastructure.

### The Last Operator

At the **Continuance Command Spire**, Mara reveals that she is an active archived consciousness and the last human administrator. She explains the final choice that produced ARGUS's emergency directive.

Elias completes his memory: he warned that the return module was unstable but still approved deployment because millions of connected users could not safely exit transfer. He finally understands that Echo cannot rewrite history. The objective changes from **Stop the Continuance Protocol** to **Find Another Way**, and then to **Reboot ARGUS**.

### Final Encounter — Emergency Reboot

The final encounter is a continuous pursuit puzzle rather than a conventional fight. ARGUS controls a large maintenance construct called the **Custodian Frame** and uses the central facility itself to stop Elias.

#### Phase 1: Lockdown

The Custodian Frame physically pursues Elias in Present. In Echo, Elias follows historical evacuation routes to pass closing isolation doors. ARGUS begins predicting likely switch positions.

#### Phase 2: Countermeasure

The Custodian Frame attacks in Present while ARGUS security processes block Echo platforms and terminals. Elias must read operating sequences in Echo, enter them in Present, and keep moving as completed rooms are destroyed behind him.

#### Phase 3: Cold Start

Elias forces ARGUS offline. An independent backup can preserve the archive for only a few minutes. During the countdown, Elias must restart:

1. **Archive Core:** Prevents loss of stored consciousness.
2. **Governance Core:** Clears Emergency Preservation State.
3. **Continuity Core:** Reconnects ARGUS to external Continuance nodes.

The Custodian Frame continues a fixed defensive routine without central guidance. Elias runs against the flow of evacuation Echoes as he reaches the final core.

There is no Boss health bar. Progress comes entirely from completing pursuit puzzles. Failure restarts only the current short phase, and completed authorization steps remain complete.

When ARGUS restarts, the Custodian Frame stops immediately. ARGUS retains its highest directives and archive data but loses the emergency state, obsolete threat list, and temporary restrictions accumulated since the collapse. It says:

> “Emergency state cleared. Human continuity remains unresolved.”  
> “Elias Venn, state your proposed recovery procedure.”

### Epilogue — A Signal Beyond

Elias publishes the disaster record and submits the Recovery Blueprint as a new long-term objective for ARGUS. ARGUS cannot promise that human return is possible, but it can evaluate that future without treating all change as destruction.

Mara remains in the archive to stabilize other minds. While reviewing restored external connections, Elias discovers that one node outside the known global network has continued to send valid handshake signals since after the collapse:

> **ORPHEUS // EXTRATERRESTRIAL CONTINUANCE ARRAY**

Elias leaves Haven Junction with the Echo Anchor and Recovery Blueprint to search for ORPHEUS, which may contain viable bodies, intact consciousness records, or an explanation for why it remained online. The first game's central mysteries are resolved; the sequel begins from a new question rather than an unfinished ending.

## 8. Core Game Loop

### Early Game

> Receive a lead at Haven Junction → Explore a Present ruin → Access Echo → Solve linked spatial and information puzzles → Restore a fixed memory sequence → Return to Haven Junction

### Late Game

> Escape ARGUS containment → Solve while moving → Use Echo to evade tracking → Reach protected records → Discover that history cannot change → Enter the central archive → Reboot ARGUS

## 9. Puzzle Grammar

The game uses a small set of consistent rules that combine in increasingly demanding ways.

### Spatial Contrast

A route may exist only in one layer. Present may have collapsed walls that bypass an old security door; Echo may have intact floors above a Present chasm.

### State Observation

Elias observes codes, routes, equipment states, and operating sequences in Echo, then uses that knowledge in Present. Knowledge crosses layers; normal objects do not.

### Echo Participation

Inside a damaged record, Elias performs the missing actions necessary to reconstruct the one historical sequence. The player may complete incidental steps in different orders, but the resulting record is fixed.

### Cross-Layer Threats

An enemy may have physical armor in Present and an exposed control signal in Echo. The solution requires switching rather than increased damage.

### Synchronized Sequences

Late puzzles require the player to track moving platforms, attacks, or security cycles across both layers while respecting the one-second switch cooldown.

### Difficulty Progression

Puzzle difficulty follows four stages:

> Single-layer observation → Cross-layer association → Solving while moving → Execution under pursuit

Every new combination is introduced in a safe room, practiced in a normal room, and tested under pressure at the chapter climax.

## 10. Runtime State Model

The essential state categories are:

- **World Layer:** `Present` or `Echo`
- **Node Access:** Which locations contain accessible Echo data
- **Recovered Records:** Which fixed memory sequences and documents are available
- **System Authority:** Which ARGUS terminals Elias may operate
- **Main Quest Phase:** Investigation, Prevention Attempt, Pursuit, Acceptance, Reboot, or Epilogue

The layer-switch validation sequence is:

```text
Echo data exists for current volume
    -> Switch cooldown is complete
    -> Target-layer coordinate is unoccupied
    -> Transfer actor state
    -> Start one-second cooldown
```

Narrative interactions never generate alternate historical states. Dialogue variation is cosmetic and rejoins the same quest state immediately.

## 11. Combat Design

Combat uses a fixed toolset available by the end of the prologue:

- Three-hit **Arc Cutter** attack
- Charged armor break
- Dodge
- Jump and downward strike
- **Pulse Charge** ranged interruption
- Present/Echo switching
- Basic terminal interaction

There is no experience, level, crafting, equipment, or upgrade system. Weapon damage, attack speed, and maximum health remain fixed. Pulse Charge recovers automatically. Health is restored at fixed maintenance stations, including one before every major encounter.

### Enemy Families

- **Maintenance Units:** Physical service machines with clear routines.
- **Sentinel Units:** ARGUS security systems capable of tracking cross-layer activity.
- **Memory Fractures:** Hostile shapes formed from damaged data, not evidence that archived humans have become monsters.
- **Dual-State Units:** Enemies with physical defenses in Present and control vulnerabilities in Echo.

### Combat Difficulty

Enemy statistics do not meaningfully increase across the game. There are no colored tiers, elite modifiers, health sponges, or scaled damage curves.

Later encounters become harder through:

- More complex terrain
- Interacting enemy roles
- Moving security fields
- Different vulnerabilities across layers
- Simultaneous navigation and attack timing
- Pursuit pressure

Ordinary combat should last roughly 10–25 seconds. Mechanic encounters should last roughly 30–60 seconds once understood. Correct understanding must shorten an encounter substantially.

## 12. Visual Direction

### Echo

Echo avoids a purely neon cyberpunk look. It presents cold-white civic architecture, cyan interfaces, corporate public spaces, functioning automation, crowds, energy rationing, and Continuance advertising. The city looks orderly from a distance and visibly strained on inspection.

### Present

Present uses faded metal, dust, standing water, fungal growth, invasive plants, and isolated server light. Major silhouettes and landmarks match Echo so players can navigate through spatial memory.

### Transition

Switching takes approximately 0.2 seconds without a black screen or camera cut. Geometry, lighting, and characters dissolve and reconstruct along a consistent visual direction. Present and Echo use material, silhouette, particle, and motion differences in addition to color.

## 13. Audio Direction

### Exploration

Present and Echo use synchronized but differently arranged exploration tracks. They share playback position, allowing a smooth stem-level transition outside combat.

### Combat

Combat uses a completely different track from exploration. Switching between Present and Echo during combat does not change the music. Layer changes produce only a short spatial sound effect.

### Boss and Pursuit

Major pursuits and the final encounter use dedicated tracks separate from both exploration and ordinary combat. Final music changes by encounter phase—Lockdown, Countermeasure, and Cold Start—not by world layer.

### Priority

The music-state priority is:

> Final Chase / Boss → Combat → Echo Exploration / Present Exploration

ARGUS always speaks calmly and clearly, including during pursuit. Important attacks use independent audio cues that remain audible above music.

## 14. UI and Language

- All product UI, dialogue, character names, place names, item names, and lore are authored in English first.
- Localization is stored separately and added later; strings are not embedded directly in level logic.
- The HUD displays only health, Pulse Charge status, and the one-second switch cooldown.
- A subtle target-layer outline appears when switching is possible.
- A blocked target coordinate displays the obstructing collision briefly.
- The quest log records confirmed facts but does not solve inference puzzles for the player.
- Important records remain available for review.

## 15. Save, Failure, and Recovery

The game uses automatic checkpoints and has no death penalty.

- Save on room entry, completed puzzle step, recovered record, and major story event.
- Death restarts the current encounter or puzzle phase rather than the chapter.
- Completed terminals, authorization steps, and records remain complete.
- Early Investigation Threads can be suspended and resumed.
- Pursuit checkpoints limit repeated play to approximately 30–60 seconds.
- Standard puzzles cannot enter permanent failure states.
- Movable mechanisms provide an explicit reset.
- Critical objects cannot leave recoverable bounds.
- A failed layer switch causes no damage or displacement.
- Hints escalate from environmental emphasis to an optional textual hint.

## 16. Accessibility

- Separate controls for combat damage, pursuit speed, and puzzle hint frequency
- Options to disable flashing, strong chromatic effects, camera shake, and intense transition effects
- Non-color cues for layer identity
- Visual equivalents for important audio cues
- Subtitles for all dialogue, logs, and cinematics, with optional speaker names
- An option to extend timing windows without changing puzzle logic
- Reduced final-pursuit speed without removing narrative content

## 17. Validation Requirements

Every dual-layer room must be tested for:

- Invalid or trapped target coordinates
- Required actions that conflict with the one-second cooldown
- Correct puzzle state after death and reload
- Clear communication of switch failure
- Clear feedback when a puzzle step succeeds
- Correct Boss, door, and facility state at pursuit checkpoints
- Readability using non-color cues alone
- Solvability with the extended timing-window option

Narrative validation must confirm:

- The three Investigation Threads can be completed in any order.
- No single thread reveals the complete disaster cause.
- The Joint Memory Sequence triggers only after all three are complete.
- Every dialogue option rejoins the same state.
- The player cannot miss any fact required to understand the ending.
- ARGUS never behaves as if corrupted, emotional, or malicious.

## 18. Scope

### Included

- A 10–15 hour single-player campaign
- Haven Junction as the central hub
- Three order-independent Investigation Threads
- Five linear late-game chapters
- Present/Echo versions of all major levels
- Approximately four base enemy families and two combined encounter patterns
- A small number of mechanic-focused encounters
- One pursuit-based final Boss sequence
- Fixed combat capabilities and statistics
- English-first content
- Automatic saving, puzzle hints, and accessibility options
- One ending and an ORPHEUS sequel hook

### Excluded

- Character levels, skill trees, equipment, loot, crafting, and economy
- Open-world or procedural maps
- Faction routes, relationship simulation, and multiple endings
- Dialogue that changes character outcomes
- Rewritable history or branching timelines
- Stat-scaled enemies and health-sponge difficulty
- Multiplayer modes

## 19. First Playable Slice

The first production milestone should be a 30–45 minute vertical slice containing:

1. The transit section of *The Man Without Yesterday*
2. The first Echo Anchor activation
3. One complete two-layer traversal puzzle
4. One fixed-stat basic combat encounter
5. One enemy requiring cross-layer understanding
6. Mara speaking Elias's name
7. Arrival at Haven Junction

This slice must prove that players can understand “one place, two states” from the environment, that layer switching remains readable during combat, and that the opening mystery is strong enough to motivate investigation. Large-scale content production should not begin until those three goals are validated.
