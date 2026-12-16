# North Macedonia campaign implementation

The subsequent [four-city polish report](NORTH_MACEDONIA_POLISH.md) documents the completed landmark scenery, twenty stage variations, cached original enemy/boss art, three Guardian attack phases, full-health weapon tests and current performance. The former missing-HQ dependency is resolved by [Velebit Resistance Base](VELEBIT_HQ.md).

## Current playable content and access

Levels **52–71** are defined. Ohrid, Bitola and Prilep each occupy the next chosen five-level block (52–56, 57–61, 62–66); Skopje is locked until those three are liberated and always occupies 67–71. `nm_route` is separate from the ten existing Croatia/Bosnia city IDs. Save validation rejects duplicate cities, early Skopje, mismatched block numbers, inconsistent story unlocks and levels above 71.

The initial expansion audit found no coded Final Trial. The subsequent [combat update](COMBAT_CHARGE.md) now adds the requested twenty-regular-enemy first-unlock trial after the existing 600-active-second survival. Completed legacy saves keep their permanent unlock and skip the trial. The retry Shop and replay option remain. On its completion screen, **N** continues to a six-second ship departure/return presentation and then the requested six-line HQ conversation. Existing Enter replay remains available. The dialogue unlocks both experimental primary weapons only after the Captain's final line; no extra white orbs are awarded. Continue resumes an unfinished HQ line or the completed map checkpoint without replaying the whole debriefing.

**Official HQ:** the fictional VELEBIT RESISTANCE BASE now uses the shared WGS84 reference 44.55N / 15.15E. The earlier undefined-location block is resolved without changing save identifiers. The twelve-second first flight departs this base toward the selected city, using the same projection and camera as all later city-to-city routes. The six-second post-Podgorica return now follows the reverse geographic route and blends into the fictional mountain hangar. P/Esc, combat gating and checkpoint behavior remain unchanged. All six city-order fixtures now use the production Velebit HQ instead of a substitute test origin.


## Weapons and controls

- **8 — Tesla Resonator**: moving electromagnetic rings expand from 14 to 90 px, live 1.6 seconds and hit up to six distinct targets once each. Base direct/boss damage 10, existing armor damage 1. Armored regular enemies receive at most a 25% movement slowdown for 1.2 seconds; repeated hits refresh duration without stacking strength.
- **9 — Abyssal Prism**: violet/gold straight concentrated beam; base direct/boss damage 14 and armor damage 2. The first impact produces up to two straight secondary beams with 40% original base damage and armor damage 1. A shared volley hit set prevents duplicate regular-enemy or boss damage. Secondaries cannot split again.
- **0 — previous primary**: restores the existing Single/Double/Triple/Arc/Plasma loadout, which experimental selection never overwrites. Normal weapon pickups and explicit normal weapon purchases switch the equipped primary as before.
- Both new weapons use the current ROF level and the same **5 + Extra Bullets level** capacity. Secondaries also occupy slots; if only one slot is available, only one secondary is created.
- BRIMSTONE T uses launch-time enhancement snapshots for both weapons and Prism secondaries; damage is multiplied once. Direct kills use the same bounded, nonrecursive fire-explosion pipeline. The 4/8/12-second activity, 1.75 multiplier, 75 px radius and 30% splash remain unchanged; the old cooldown is replaced by the 50-point kill-charge system described in COMBAT_CHARGE.md. Shield remains R.
- Both HQ weapons are in the debug weapon selector after their story unlock, and are **not Shop purchases**. Their unlock/selection are stored in the campaign save.
- The Level 51 retry Shop treats either experimental primary as stronger than Double Shot: it preserves the selected weapon and does not charge for an unnecessary downgrade. The one-time preparation grant remains unchanged.

## New regular enemies and bosses

The four procedural enemy silhouettes are original code art, with continuous motion and their own firing patterns. They reuse shared death/reward handling; the armored Sentinel reuses existing shell fragments, impact feedback and final burst.

| Class | Kind | HP | Score | Guaranteed Scrap | Pattern |
|---|---:|---:|---:|---:|---|
| Abyssal Ray | 6 | 14 | 220 | 14 | Winged sweep, paired divergent shots |
| Orichalc Sentinel | 7 | 32 | 420 | 28 | Heavy hexagonal body, paired parallel shots |
| Spiral Nautilus | 8 | 22 | 300 | 20 | Spiral shell, orbiting movement, shifting three-shot fan |
| Rift Serpent | 9 | 18 | 260 | 17 | Segmented sine motion, fast single shot |

Regular missions have two waves of 12/14/16/18/20 units according to the mission within its city. Fifth missions of the first three cities retain the existing wave → pre-boss Shop → telegraph → boss → reward collection convention. Level 71 is a standalone Guardian fight with the existing pre-boss preparation convention. At most 24 hostile projectiles are admitted, without deleting visible projectiles.

| City | Boss | Initial HP | Assignment |
|---|---|---:|---|
| Ohrid | The Bronze Warden | 1100 | Fifth mission of Ohrid's chosen block |
| Bitola | The Spiral Oracle | 1200 | Fifth mission of Bitola's chosen block |
| Prilep | The Rift Devourer | 1250 | Fifth mission of Prilep's chosen block |
| Skopje | The Orichalc Sovereign | 2300 | Level 71 |

Bosses have their own warning/salvo patterns and use existing HP/shield bars, destruction, score and Scrap reward conventions. No new white or life-orb story rewards are invented. Death/Continue retries the current chosen Macedonian level with three starting lives and the normal life-loss penalties; it never erases completed regions or returns to Croatia. The Level 51 one-time retry grant remains exclusive to Level 51.

## Geography and attribution

The existing north-up equidistant cylindrical projection with standard parallel **44°N** is unchanged. Original cities and their projected coordinates are unchanged. All new markers, country meshes, route endpoints, ship positions and trails use `campaign_geography.gd.project()` followed by a shared camera transform. This is a regional arcade map, not a street/survey map; EQC has its documented latitude-dependent distance distortion.

| City | Latitude N | Longitude E |
|---|---:|---:|
| Ohrid | 41.1170 | 20.8018 |
| Bitola | 41.0323 | 21.3355 |
| Prilep | 41.3456 | 21.5537 |
| Skopje | 41.9965 | 21.4314 |

These requested rounded WGS84 city centres were checked against the primary [GeoNames populated-place list](https://www.geonames.org/advanced-search.html?country=MK&featureClass=P&q=&startRow=0) and [capital record/list](https://www.geonames.org/advanced-search.html?country=MK). GeoNames data are CC BY 4.0; attribution and previous regional sources remain in [CAMPAIGN_GEOGRAPHY.md](CAMPAIGN_GEOGRAPHY.md).

The old map clipping box stopped at 21.2°E / 41.2°N and could not contain the full new country. `macedonia_map_data.gd` adds coverage from the same **Natural Earth v5.1.1 admin-0** source within 12.6–24.5°E, 39.5–47.2°N. It does not replace or deform the old campaign artwork/data. Natural Earth geographic data are public domain: [official 1:10m cultural vectors](https://www.naturalearthdata.com/downloads/10m-cultural-vectors2/). No copyrighted map artwork is copied. The original GeoJSON SHA-256 is embedded in the generated file header.

Rebuild with `python -B tools/prepare_macedonia_geography.py build/geography-qa/countries.geojson`, using the same verified source described in the existing geography document. The tool is offline and does not touch saves or project settings.

## Validation and limits

`tests/macedonia_test.gd` tests the exact HQ sequence, one-time rewards, geography/boundaries, three first destinations with a clearly labelled test source, all six city orders and all 120 level transitions, boss-by-city assignment, corruption rejection, save/load/death/retry, weapon slots, Tesla repeat-hit prevention, Prism split/dedup and BRIMSTONE synergy. It uses isolated profiles under `build/` and never writes developer saves or scores.

Automated progression defeats waves through shared damage handling and tests boss deaths with real projectiles after reducing test boss HP. It is not a claim that a human has played and balanced every full-health mission. The first HQ routes are now tested from the official Velebit reference; see VELEBIT_HQ.md for current results. Detailed MCP screenshots, performance measurements and remaining QA limits are recorded in `build/north-macedonia-qa/RESULTS.md`.

The earlier [North Macedonia QA map](north-macedonia-qa.png) records the pre-HQ-definition state. The current [Velebit HQ QA map](velebit-hq-map.png) shows the official fictional base at its geographic reference.
