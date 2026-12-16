# Bosnia artwork provenance and build recipe

Created for Adriatic Uprising on 2026-12-12 with the built-in OpenAI image generation tool, followed by project-authored deterministic Godot asset compilation. No downloaded photographs, third-party sprite packs, copyrighted game/film references, logos or fonts were supplied. These are newly generated original project assets, not copied depictions from another game. This records provenance; it is not a guarantee of exclusive copyright in AI-generated output.

## Source prompts / art specification

The environment series used this common prompt, with the city-specific subject below inserted:

“Use case: stylized-concept. Asset: original painted 2D scrolling shooter environment terrain tile, top-down orthographic with shallow 2.5D building extrusion, NOT a horizon landscape. Portrait 1024x1536. Bosnia city [city]. [subject] Entire frame is usable map terrain seen from directly overhead. Vertically tileable composition: top and bottom edges same river/street/bank layout, structures stop at least 50px from top/bottom edges. Consistent semi-realistic hand-painted game texture, detailed masonry, exposed building interiors, rough plaster, broken tiles, small wreckage, ash. Light upper-left. Restrained steel blue, soot gray, muted limestone ochre and earth palettes. Dark subdued central gameplay corridor. Background maximum brightness midtone, no bright white, no neon, no glow, no people, no vehicles active, no enemies, no UI, no words or lettering. No photographic collage, no copyrighted art. Smoke and flame omitted, added separately animated by engine. A complete original commercially distributable environment illustration.”

- Mostar: Neretva turquoise river occupies precisely central 32% width, pale limestone riverbanks on both sides, historic Ottoman stone town, original Old Bridge inspired single arch stone crossing in middle, terracotta broken roofs, bombed buildings, rubble, impact craters. Landscape dry rocky Herzegovinian slopes.
- Neum: Deep midnight blue Adriatic sea occupies central 55% width and whole vertical length, irregular pale limestone coast on far left and right, damaged seaside hotels red terracotta roofs, shattered marina piers, overturned wrecked boats by edges, Mediterranean brush and coastline.
- Banja Luka: Dark emerald Vrbas river occupies central 26% width entire vertical length, riverbanks woodland on both sides, original Kastel fortress inspired long stone ramparts, polygonal bastions and damaged battlements on left, destroyed urban streets on right, one low damaged bridge.
- Tuzla: Inland industrial Bosnian city: central dark asphalt avenue occupies 32% width entire vertical length, small saline lake at far upper left edge, damaged factories sawtooth roofs and brick chimneys on both sides, ruptured pipes, freight rails, burned warehouses, bomb craters, coal soot, salt-colored terrain. No broad central river.
- Sarajevo: Narrow dark Miljacka river occupies central 24% width whole vertical length, historic Austro-Hungarian town blocks on both sides, original Vijecnica city hall inspired ornate striped ochre neo-Moorish building and corner towers along right riverbank, distant dark wooded valley hills at extreme edges. Tram avenue alongside river. Severe burned collapsed roofs, craters, broken bridge near middle. Climactic devastation.

Roster source specification: original commercially usable 3×3 transparent sprite sheet, semi-realistic painted 2.5D top-down arcade Atlantean invaders. Top row same Lancer in three swimming poses, distinct bone mask, bronze torso, jade fins, upward-pointing gold trident on right and tapered tail. Middle row same Siren in three tail poses, threatening lavender skull, violet mantle, separate tentacles, cyan eyes and bronze pectoral plate, no halo. Bottom row same Coral Colossus with three/two/zero vertical front plates, dark ribbed chassis, cyan right-hand core, branching red coral shoulders, broad bronze shell and crustacean legs. Upper-left lighting, readable silhouettes at 50 px, generous cell padding, no text, neon, floor or shadow. The one-plate state is compiled from the supplied plate/chassis artwork; see bake script.

Boss source specification: original two-column painted 2.5D guardian/king sheet. Left: pentagonal armored marine city guardian, engraved bronze, jade flippers, pale skull, paired cyan eyes, three short crown spikes, coral pauldrons and side emitters. Right: Drowned King with same torso proportions, taller three-prong gold crown, embossed orichalcum, calcified coral shoulders, articulated dark jade body, distinct cyan eyes/core. Authored envelopes 120×140 and 120×170, no unrelated weapons or circular halo. The generated studio background was not transparent despite the request; the shipping cutout uses the explicit authored polygon matte in the bake script. An attempted background-removal generation was rejected and is not shipped.

## Files and regeneration

`*-source.png` are the high-resolution source illustrations. `tools/bake_bosnia_assets.gd` compiles them into five 768×1024 periodic terrain textures, a 512×384 enemy atlas and a 1024×512 boss atlas. PNG siblings are review copies; `.res` files are shipping preloaded Texture2D resources with mipmaps. Runtime performs no image decoding, resizing, alpha extraction or texture generation.

Compiler also supplies pixel-scale lighting, neutral ink separation, alpha cleanup, four armor states, a plate-fragment swatch and an overlap blend at environment tile boundaries. All original source files remain in this project for future manual paint work.

Run from project root with the installed Godot 4.7.2 console executable:

`Godot --headless --path . --script tools/bake_bosnia_assets.gd`

Source-file load warnings in this offline tool do not describe the shipping path: `bosnia_art.gd` explicitly preloads all seven `.res` textures for export dependency discovery.
