Adriatic Uprising Playtest v0.4
PRIVATE WINDOWS 64-BIT PLAYTEST - DEBUG ENABLED

INSTALL / LAUNCH
Extract the ZIP to a writable folder and launch AdriaticUprising_Playtest.exe.
Godot is not required. Game resources are embedded in the EXE.
Unsigned private debug build; do not distribute as an ordinary public release.

MAIN MENU / SAVE
NEW GAME starts Level 1 at the Croatia city map with the starting ship,
three lives and reset campaign/story flags. Confirm before replacing a save.
High Scores and settings are preserved. CONTINUE resumes a valid automatic
checkpoint, not an exact mid-combat frame. Missing/invalid saves are handled.
This version uses %APPDATA%\AdriaticUprising\Playtest-v0.4\ for campaign,
scores, video settings and controls. Editor and older playtest saves are not
imported. Existing keyboard controls may be read for migration; originals
are never replaced. Audio changes use the game's existing persistence behavior.

CONTROLS
A / D: move left/right. Space / left mouse: fire (press for each shot).
R: Shield. T: BRIMSTONE active skill once unlocked and charged.
P / Escape: pause / back. Tab: Ship Status.
Arrow keys / Enter: navigate menus, cities, briefing and shop.
M: music toggle; map/shop return to main menu where supported.
[ / ]: music volume. Comma / period: sound effects volume.
OPTIONS > KEYBOARD CONTROLS changes existing configurable bindings.

PRIVATE DEBUG TOOLS
F2: Level Select, with region/city/level for levels 1-100. Choose a mission
and launch with Enter or its UI button. Flexible city order and normal waves,
shops, bosses and automatic campaign transitions remain active.
F4: Weapon Select during gameplay. Up/Down and Enter select:
Single Shot, Double Shot, Triple Shot, Arc Lightning, Plasma Cannon,
Tesla Resonator, Abyssal Prism. Existing upgrades/firing/death rules apply.
O: toggle God Mode. G: one screen wipe per press while God Mode is active.
The cyan/white wave travels upward and preserves kill/reward callbacks.
F3: FPS diagnostics. F6/F7/F8: existing BRIMSTONE charge debug shortcuts.
Debug gameplay uses an in-memory sandbox and does not save campaign progress
or High Scores. Return through the debug UI to restore the campaign.
Mandatory cinematics and timed survival/finale sequences cannot be skipped.

VIDEO
Starts in a comfortable resizable window with the Windows title bar.
Drag borders to resize, drag title bar to move, maximize/restore normally.
OPTIONS: choose Windowed, Borderless Fullscreen or Fullscreen, then APPLY.
Alt+Enter toggles preferred fullscreen mode. Video geometry/mode persists.
The portrait game view keeps its aspect ratio, with bars when needed.

CONTENT
Croatia 1-25; Bosnia and Herzegovina 26-50; Montenegro / Operation BRIMSTONE
51; North Macedonia 52-71; Serbia 72-99; final encounter 100.
Level 100 includes timed siege, Leviathan, orb delivery, final sacrifice
and epilogue. It is implemented, not merely a level-select placeholder.
All currently referenced procedural artwork, atlases, story, shops, waves,
Serbian roster and boss systems are included from the local working tree.

KNOWN LIMITATIONS
Focused automated tests and exported Windows smoke checks are documented
in the accompanying build diagnostics (outside the player ZIP).
No claim that all 100 levels were manually played end-to-end.
Debug menus are restricted during mandatory story/travel sequences.
The final encounter retains its mandatory 600s siege and 300s head phase.
This build retains existing gameplay balance and procedural audio behavior.
Some older editor regression suites still fail with current campaign/intro
rules. The isolated save, F2 and Serbia fixtures were updated for those rules
and passed. Two older Arc Lightning / BRIMSTONE trial assertions remain
unresolved; this edge case has not been certified as fully regression-free.
The epilogue wording is marked as a creator-approval draft in the source.
Native window operations were tested programmatically in an exported QA EXE
using the same game code; manual dragging/focus testing was limited.
Report level/city, steps, expected/actual result and any debug tools used.
