# Filmski uvod — Adriatic Uprising

Implementiran je zaseban Godot prikaz `cinematic_intro.tscn`. New Game prvo prikazuje film, zatim poziva postojeći `start_new_campaign()` i otvara postojeću mapu kampanje sa Velebit HQ. Postojeća potvrda zamene kampanje ostaje ispred filma. Continue zaobilazi film. Replay Intro se vraća u meni bez resetovanja ili upisivanja kampanje.

## Osam scena i trajanje

| Scena | Početak | Trajanje | Sadržaj |
|---|---:|---:|---|
| 01-before | 00:00 | 12 s | Miran jadranski gradić, porodice i ribari |
| 02-beneath | 00:12 | 14 s | Nestali brodovi, podvodna silueta i drevne građevine |
| 03-invasion | 00:26 | 14 s | Morska invazija, evakuacija i požari |
| 04-fall | 00:40 | 12 s | Okupirani svet i gašenje komunikacija |
| 05-united | 00:52 | 16 s | Pet nacija, srpski kapetan i zajednički plan |
| 06-base | 01:08 | 18 s | Velebit brodogradilište i konstrukcija broda |
| 07-hope | 01:26 | 17 s | Ukrcavanje višenacionalne posade i aktivacija motora |
| 08-launch | 01:43 | 17 s | Otvaranje vrata, lansiranje, naslov i slogan |

Osnovna vremenska linija traje 120 sekundi, uz završni fade od 0,85 s. Datumi scena prilagođeni su pauzama celog zadatog engleskog teksta. PNG ilustracije su originalno generisane ugrađenim image_gen alatom; nisu screenshotovi gameplay-a. Tačni promptovi i poreklo svakog fajla nalaze se u `assets/cinematic_intro/provenance.json`. Scene 6–8 koriste odobreni srebrno-crveni brod kao referencu. Gameplay sprite nije zamenjen.

## Zamena ilustracija i režija

Ilustracije su u `assets/cinematic_intro/art/`, od `01-before.png` do `08-launch.png`. Preporučen odnos je 16:9, najmanje 1664×941. Zamenite PNG ili promenite polje `art` u `assets/cinematic_intro/timeline.en.json`, pa dozvolite Godotu da ga importuje. Na portretnom ekranu slika ostaje u filmskom kadru sa crnim trakama, bez odsecanja posade i važnih detalja.

Svaka scena u JSON-u ima `duration`, `pan`, `effect`, opcione `lights` i `crew_stations`, kao i nezavisne putanje `music`, `ambience` i naratorske klipove u `cues`. `pan` koristi normalizovane koordinate. Svetla imaju `at` (normalizovane koordinate), `radius` (udeo širine), RGB `color`, `alpha` i `mode`: `steady`, `fire`, `weld` ili `engine`. Parametri svetala prate kameru. Pokretna hangarska vrata koriste odvojene segmente postojeće ilustracije. Atmosferski prednji sloj se pomera nezavisno od kamere; ovo je ilustrirana 2.5D prezentacija, ne potpuno animirani film.

Otvorite `assets/cinematic_intro/presentation.tres` u Inspectoru. Tu su crossfade i izlazni fade, intenzitet zumiranja kamere, animacija i čestica, color grade, vinjeta, veličina titla i audio nivoi/ducking. To su isključivo parametri filma. Gameplay kod se ne uređuje za art pass.

## Naracija i titlovi

**Finalni snimak kapetana još nije isporučen.** Nije bio dostupan odgovarajući licencirani TTS. Nije kupljen servis niti iskorišćen neproveren sistemski glas. Film funkcioniše sa kompletnim sinhronizovanim engleskim titlovima, originalnom muzikom i ambijentom.

Tekst i uputstva za glumca su u `assets/cinematic_intro/audio/narration/README.md`. Potrebni su klipovi `n01.wav`–`n23.wav` u istom direktorijumu: originalni muški glas, 45–60 godina, dubok i smiren, blago hrapav, prirodan engleski sa suptilnim srpskim akcentom. Bez imitacije prepoznatljivog glumca. Preporuka za isporuku je čist mono PCM WAV 44,1/48 kHz, 16-bit, bez muzike i duge početne tišine.

Za svaki titl `id` ostaje stabilan za lokalizaciju; `at` i `end` su sekunde unutar scene. Kada postoji snimak, sistem koristi njegovu stvarnu dužinu, pomera sledeće klipove ako je potrebno i produžava kraj scene, tako da se rečenica ne prekida promenom kadra. Fallback koristi zadate `at`/`end` vrednosti. Finalni glas i njegove prirodne pauze treba preslušati i doraditi pre objavljivanja. Ako scene postanu duže od postojećih muzičkih stemova, zamenite ili produžite i stemove.

Titlovi se prikazuju u najviše dva reda, sa prilagođenom veličinom fonta, tamnom podlogom i fade-om. Skip indikator ima zasebnu donju levu zonu. Za budući jezik napravite novu `timeline.<locale>.json` i promenite `timeline_path` u presentation resursu. Export filter već uključuje te vremenske linije. `narration.en.srt` je dodatni izvozni materijal; runtime koristi JSON.

Posle izmene teksta ili osnovnog vremena pokrenite:

```powershell
node tools/export_intro_script.js
```

## Muzika i zvuk

Šesnaest stereo WAV fajlova čine osam muzičkih i osam ambijentalnih stemova. Originalno su sintetisani lokalno, bez tuđih snimaka i semplova. Uvod koristi klavirski motiv, tople gudačke slojeve, valove, sintetisane galebove i udaljena zvona; zatim dolaze niski tonovi, alarmi, eksplozije, mašine, zavarivanje i motori. Završnica prelazi ka odlučnijem, svetlijem motivu.

Ovo je originalna sintetisana partitura i sound design, sa ograničenjima u realizmu orkestra i foley-a. Za studijski final zamenite WAV fajlove ili putanje u vremenskoj liniji. Reprodukcija poštuje postojeće Music/SFX nivoe i Music On/Off, nezavisno crossfade-uje scene i utišava pozadinu kada govori narator. Naracija prati SFX nivo. Nulta jačina utišava odgovarajuće kanale.

Reprodukcija se potpuno zaustavlja posle fade-a pri preskakanju ili završetku. Nema preostalih audio playera ni čestica u kampanji. Proceduralni audio se pravi samo offline:

```powershell
node tools/bake_cinematic_audio.js
```

## Preskakanje

`HOLD F TO SKIP` stalno stoji dole levo, sa trakom napretka. F mora neprekidno da se drži dve sekunde. Puštanje resetuje traku; jedan pritisak ne preskače. Meni prati već držan F, koji mora prvo da se pusti. Držanje može da pređe preko crossfade-a. Escape ne preskače film. Alt+Enter ostaje dostupan za fullscreen. Posle izlaza F se troši do puštanja, a završni signal može samo jednom da inicijalizuje kampanju.

## Fajlovi i validacija

Novi runtime fajlovi: `cinematic_intro.gd`, `.tscn`, `cinematic_intro_settings.gd`, presentation resurs, vremenska linija i svi mediji u `assets/cinematic_intro/`. Novi pomoćni alati: `tools/bake_cinematic_audio.js`, `tools/export_intro_script.js`, `tools/cinematic_intro_sheet.gd`. QA: `tests/cinematic_intro_suite.gd`, `tests/cinematic_intro_capture.gd`, `tests/cinematic_intro_visual.tscn`.

`main.gd` je izmenjen za pokretanje/povratak, meni i izolaciju inputa, crtanja i update-a tokom filma. `export_presets.cfg` uključuje samo novi JSON filter za pakovanje vremenske linije. U `player_ship_art.gd` dodat je eksplicitno tipizovan pristup postojećim pozicijama posade, da Godot editor ne prijavljuje pogrešno zaključivanje tipa; vrednosti i vizuelni rezultat su isti.

Screenshotovi svih osam scena, otvaranja vrata, naslova, pet rasporeda ekrana, novog menija i ulaza u kampanju nalaze se u `build/cinematic-intro-qa/`. `storyboard.png` prikazuje svih osam originalnih ilustracija. `results.json` čuva broj provera i GPU merenja; `realtime-results.json` potvrđuje potpuno odgledan film u stvarnom vremenu; logovi parsera, MCP-a i oružja su u istom direktorijumu. QA koristi zasebne profile unutar build direktorijuma i ne dodiruje stvarne save fajlove.

Testirane su sve scene, skip u svakoj, kratki pritisak, puštanje pre praga, prethodno držan F, držanje preko prelaza, normalan završetak, Replay, Continue, potvrda New Game-a, jedan reset, audio cleanup i mute/ducking. Provereni su prozorski i fullscreen režim i rasporedi 640×480, 720×960, 960×1280, 1280×720 i 1920×1080. Opcioni VO playback test koristi jasno označen sintetički QA signal, ne lažnu naraciju.

Završni samostalni prolaz: **560 provera, 0 neuspeha**. MCP prolaz pre dodavanja četiri dodatna screenshot-a: **556 provera, 0 neuspeha**; implementacija filma je ista. Ceo film je dodatno reprodukovan u stvarnom vremenu: 120 s narativnog sata, 120,67 s merenog vremena sa završnim fade-om; svi audio kanali zaustavljeni. Postojeći test oružja: **816 provera, 0 neuspeha**. Na stvarnoj GTX 1050 Ti kratki uzorci prikaza scena iznosili su približno 14,35–15,16 ms po kadru; to nije dugotrajan stres-benchmark. Nema novih parser/runtime grešaka. Editor import log sadrži ograničenje okruženja za zapis globalnih editor podešavanja i čitanje sertifikata; to ne sprečava import, parser niti runtime/MCP proveru. Postojeća upozorenja drugih skripti nisu menjana.

Hash poređenje potvrdilo je nepromenjene stvarne `campaign_save.cfg`, `controls.cfg`, `highscores.cfg` i `video_settings.cfg`, kao i isti sadržaj Git stash liste. Poređenje sa kopijom `main.gd` sa početka zadatka nalazi se u `function-parity.json`, tako da se ove izmene mogu razlikovati od ranijih lokalnih izmena.

Nema promene kampanjskih dijaloga, borbi, oružja, brodskih mehanika, progresije ili kraja igre. `project.godot` je sačuvan. Git stashevi se ne menjaju. Nisu rađeni commit, push, pull ni reset.
