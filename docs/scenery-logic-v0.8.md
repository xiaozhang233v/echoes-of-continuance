# Scene logic and art review: v0.8.0

This pass rebuilt interior spaces and visual logic along the existing short demo route from the confirmed story. A low-power condition wakes the protagonist from his independent treatment pod. He is still inside an abandoned research facility in the outer core. The city and settlement come into view only near the exit. Memory is a live reconstruction, not historical footage.

## Spatial sequence

Enclosed treatment room → prototype lab → internal transfer passage → research corridor → inspection shaft → hydraulic service shaft → exit observation window.

Both layers use the same rooms, alcoves, observation windows, building foundations and equipment coordinates. Differences come from materials, operating states, damage and missing parts within that shared layout. Room shells stay fixed in world space. Equipment deep inside, the distant city and foreground around the character convey different depths.

## Three rounds of inspection and revision

| Finding | Change made | Verification |
|---|---|---|
| Buildings visible from the medical room made every area look like one open-air corridor | Solid walls enclose the medical room, lab, corridor and service shaft. Only the exit has an outside observation window | In-game exterior-color probe and checks along the route in both layers |
| Dense repeating buildings left no negative space in streets or skyline | A single composition of 21 building sites leaves at least 70 px between near buildings | Site checks and paired exit screenshots |
| Buildings seemed to move on switching | Both layers share foundations, horizontal positions and footprints. Present includes intact, damaged and demolished sites | Paired coordinates and multiple viewpoints |
| The medical pod still appeared sealed after the character woke | Retracted the side cover in Present to reveal the empty treatment seat. Memory retains the intact shell | Paired opening screenshots |
| All equipment appeared to share one power supply | The independent medical backup battery remains low. The cabinet restores only downstream maintenance lighting. The prototype area stays unpowered | Both layers before and after restoring cabinet power |
| Grass grew throughout the interior with no plausible light or entry route | Removed vegetation from enclosed areas. Leaks and damp marks cluster near burst pipes, shaft bottoms and damaged areas | Opening, pump room and inspection shaft screenshots |
| The collapse pile had no source and its tip rose above actual collision | Added broken overhead beams and rebar. The tops and silhouettes of fallen wall sections stay within actual obstruction bounds | Transfer area screenshots and real-input playthrough |
| A Memory-only floor opening looked like present-day damage | Made the original inspection shaft explicit. In Present a fallen overhead inspection cover partly spans it | Paired inspection shaft screenshots |
| The Memory inspection shaft looked like standing water | Changed it into a dry, deep equipment shaft with descending structures. Only the damaged Present pit holds water | Paired inspection shaft screenshots |
| Translucent workers resembled ghosts or seemed able to stand on a hole | Placed them behind interior observation glass with work clothes, appropriately scaled equipment and loops that do not react to the player | Position checks at multiple times and corridor screenshots |
| A bright Memory bridge edge crossed a solid partition and implied a route | Memory now shows a sealed service compartment and omits the Present bridge deck | Paired service shaft screenshots and existing collision checks |
| The bridge and load-bearing pin had no legible load path | Added guide rails, diagonal bracing and fixed supports. Retained the linkage and alignment holes synchronized with physical movement | Raising, pinning and playthrough checks |
| The diverter outlets floated without visible destinations | Two narrow pipes connect to the bridge and gate mechanisms. Their lights reflect actual pressure in each route | Pressure-routing state check and gameplay image |
| Foreground stones counted as "inside a solid" floated against raised platform sidewalls | Support checks now use the top of the corresponding floor. Rubble cannot rest on a sidewall | Reproduced the failure and passed a new regression |
| Foreground posts or broken beams obscured signs | Removed duplicate signs and added foreground fading over information areas. The pressure area no longer has tall posts obscuring mechanisms | Independent review and final screenshots |
| Pickup text claimed entry into Memory before Q was pressed | Pickup now describes only an anomalous response and the controls. The player initiates the first switch | Text check and existing interaction sequence |
| ARCHIVE suggested historical footage | HUD now reads LIVE RECONSTRUCTION. Equipment uses REFERENCE STATE | Text review |
| Restoring the cabinet revealed the settlement prematurely | Removed the early reveal. Distant rooftop lights and a dusty near sill appear only at the exit window | Cabinet text and exit image |
| Distant inhabited roofs lacked support | Added a continuous supporting platform under the roofs, retaining small lights and low building volumes | Exit screenshot in Present |
| Ending investigation terms were inconsistent | Standardized on medical / energy / security | Cross-check against the main design's three investigation threads |

## Verification

- 439 logic assertions: 358 gameplay, 52 scenery, 17 layer correspondence and 12 facility logic.
- 30 real-render assertions across 15 combinations of viewpoints, layers and pressure states, checking interior occlusion and the reveal facing the exit.
- Both source and Windows export ran a real-key-input playthrough from the opening to the exit.
- Nine matched-view scene pairs, extra views after cabinet power restoration and three independent depth-check images.
- Independent read-only review. Both minor occlusion findings were fixed and rechecked.

The implemented route remains a short demo. The full prologue's tutorial sequence, additional observation puzzles and three investigation areas remain planned work and are excluded from the completed scope. Future spaces still require review under the same constraints on space, sight lines and state.
