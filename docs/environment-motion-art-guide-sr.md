# Podešavanje environment animacija

U Godot FileSystem panelu izabrati **`assets/environment/motion-settings.tres`**, zatim menjati parametre u Inspector-u i sačuvati resurs. Pokrenuti preview `tests/environment_motion_live.tscn` ili igru za pregled. Preview scene ne učitavaju igrački profil i ne čuvaju igrački napredak. Podešavanja su zajednička, pa nije potrebno menjati svaku gradsku scenu. Za pouzdan pregled sačuvanih promena ponovo pokrenuti preview.

## Osnovne kontrole

| Inspector grupa / polje | Šta menja |
|---|---|
| Switches / `enabled` | Uključuje ovaj novi animation pass. Raniji osnovni water renderer ostaje deo pozadine. |
| `region_enabled` | Posebno uključivanje: croatia, bosnia, montenegro, macedonia, serbia. |
| `water_enabled`, `smoke_enabled`, `fire_enabled`, `embers_enabled` | Posebni prekidači sistema. |
| Water / `water_intensity` | Vidljivost novih sitnih površinskih tragova. Početno 0,55. |
| `water_speed` | Brzina lokalnog kretanja površine. Ne menja pomeranje mape ili gameplay. |
| `surface_marks` | Broj kandidata za vodene tragove po tile-u; maksimalno 32. Početno 16; deo je odbačen maskom. |
| `water_color` | Boja i alpha površinskih tragova. |
| `shore_intensity`, `wave_speed`, `foam_color` | Jačina, ritam i boja kratkih obalnih talasa. |
| Smoke / `smoke_intensity` | Ukupna providnost dima. |
| `puffs_per_source` | 1–6 mekih segmenata po izvoru; početno 4. |
| `smoke_speed`, `smoke_height`, `wind_drift` | Brzina uzdizanja, visina i bočno pomeranje. |
| `smoke_color`, `cool_smoke_color` | Običan / hladniji makedonski dim. Alpha je posebno korisna za nežne promene. |
| `source_limits` | Izvori po terrain tile-u: Hrvatska 2, Bosna 2, Podgorica 3, Makedonija 2, Srbija 4. Tvrdi maksimum je 6. |
| Fire and embers / `fire_intensity`, `fire_color` | Jačina i boja plamena / malog lokalnog odsjaja. |
| `flicker_amount`, `flicker_speed` | Jačina i brzina treperenja. |
| `embers_per_source`, `ember_color` | Sitni žar samo uz požarište, početno jedna tačka. Nema globalnog pepela preko ekrana. |
| Regional mood / `smoke_weights`, `fire_weights` | Regionalni multiplikatori: Srbija teža, Makedonija hladnija i tiša. |

Menjati jedan parametar po koraku. Početi od boje/alpha, pa tek onda povećavati broj izvora. Dim treba da ostane lokalni detalj uz zgradu; cilj nije prekrivanje centra ekrana. Za početni performance fallback smanjiti `puffs_per_source` na 2 i `source_limits`, ili isključiti smoke/embers.

## Položaji efekata

- Hrvatski i bosanski izvori: `FIRE_ANCHORS` u `croatia_environment.gd` i `bosnia_art.gd`. UV koordinate 0–1 odnose se na **shipping PNG 768×1024**, ne na visoki source PNG. Ne postavljati izvore u gornjih 128 px blend zone. Izvor pripada otvorenom oštećenom krovu, ne ulici ili vodi.
- Bezbedne vodene oblasti, zabrane preko mostova/olupina i kratki obalni segmenti: **`environment_motion_layouts.gd`**. `WATER` čuva `[Rect2 bezbedne površine, lista Rect2 zabrana, da_li_je_reka]`; `SHORE` čuva kratke `Vector4(x1,y1,x2,y2)` segmente u istom UV prostoru. Za novu obalu prvo dodati vrlo kratak segment i proveriti ceo scroll.
- Makedonija i Srbija: izvori se beleže iz `Geometry.damage()` pri keširanju stvarnih zgrada. Crtaju se u njihovom middle sloju sa istim origin/scroll/scale i mission crossfade alpha. Ako zgrada ne postoji, nema ni emitera. Makedonska rečna maska izbegava Stone Bridge; srpski tok se crta ispod kasnijih slojeva mostova i zgrada.
- Podgorica: `CITY_DAMAGE.patch()` prosleđuje postojeći lokalni izvor; helper ne izmišlja novu nezavisnu putanju požara. Postojeći `animated_effects_enabled` prekidač i dalje gasi dim/vatru/žar.

Helper `environment_motion.gd` ima funkcije `ruin`, `sources`, `surface`, `shore`, `terrain`. Nema potrebe dirati enemy, combat, spawn ili save kod radi art podešavanja. Runtime izmene `environment_motion.gd::settings` važe samo za tekući proces; trajne izmene čuvati u `.tres` resursu.
