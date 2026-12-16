# Croatian campaign environment assets

Created for Adriatic Uprising on 2026-12-13 with the built-in OpenAI image generation tool (imagegen skill), one original source illustration per city. No downloaded photographs, third-party asset packs, logos, or copyrighted game references were used. Mostar was inspected as the project art direction benchmark; its image and resources remain unchanged. These assets are intended for commercial distribution with this project.

The exact five prompts are recorded in `generation-prompts.json`. `*-source.png` are the original generated 1024x1536 illustrations. `tools/bake_croatia_assets.gd` reuses Bosnia's offline 768x1152 resize, 128px periodic overlap, 768x1024 terrain crop, matching edge scanlines, mipmap generation and compressed ImageTexture resource workflow. PNG siblings are review copies; `.res` siblings are explicitly preloaded shipping textures. Runtime performs no image generation, resizing or decoding.

Runtime `croatia_environment.gd` directly reuses `bosnia_art.gd::repeat`, including its existing cached fire/smoke renderer. City-specific UV sources are outside the overlap zone, on damaged roofs in the shipping tile. Terrain and effects share one origin, scale and wrap. All rubble, craters, boats, cranes and destruction are painted into the terrain. No legacy procedural building, destruction-patch or free-scrolling fire overlay is used.

Croatia uses the existing continuous `scenery_time` with each city's existing terrain speed. Its render period is exactly width * 1024/768, preserving uniform architecture scale and preventing old procedural clock resets from jumping the texture. The background covers the responsive playfield width, replacing the former decorative side gutters. Bosnia's assets, clocks and renderer behavior are untouched.

Regenerate offline from the project root:

`Godot --headless --path . --script tools/bake_croatia_assets.gd`

Geography: Zadar limestone old town, round church and Roman forum; Rijeka cargo quay, ruined cranes and shipwreck; Split palace-inspired Roman quarter and Riva; Osijek inland Drava, Tvrdja-inspired bastions and damaged truss bridge; Zagreb inland tram avenue, damaged Gothic cathedral and patterned church roof. They are game compositions inspired by those places rather than surveyed maps.
