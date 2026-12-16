# Adriatic Uprising — art direction QA, 12.12.2026.

Urađen je vizuelni pass hrvatskog morskog rostera i kontrasta pet hrvatskih okruženja. Polazno radno stablo već je sadržalo brojne izmene; ovaj izveštaj navodi samo intervencije ovog passa.

## Art odluke

- Scena: providni slate sloj (22%) preko završene hrvatske pozadine, uključujući dekoracije i ruševine, pre HUD-a, igrača, neprijatelja, projektila i pickupova. Smanjuje osvetljenost i zasićenost obale i vode, uz očuvanje postojeće teksture, arhitekture i animacije. Nije globalni filter: Bosna, Makedonija, Srbija i Podgorica ne dobijaju ovaj sloj.
- Meduze: biserno-plava/lavanda kupola umesto teal tela koje se stapalo sa vodom; gušća translucencija, svetlije unutrašnje forme, čitljiviji pipci. Uski svetli rub i dva vrlo slaba spoljašnja ruba daju kontrolisanu bioluminiscenciju bez bloom efekta. Donji nabor kupole odvaja telo od pipaka. Postojeća silueta i animacioni parametri sačuvani.
- Rakovi: karminska crvena baza, svetlija klješta i zglobovi, topliji prelazi i široki odsjaj gornje školjke. Donji svetli rub i tamni žlebovi naglašavaju volumen. Bronza, nedostajuće ploče i postojeća signalizacija stanja oklopa ostaju različiti.
- Jegulje: svetlija maslinasta koža i svetao, prigušen žutozeleni greben. Isti oblik, oči i postojeće električno stanje. Ovo je treći osnovni hrvatski tip; nisu redizajnirani neprijatelji drugih država ni bossovi.
- Projektili/pickupovi: postojeći svetli cyan projektil, crveno-narandžasti metak sa tamnim rubom i zeleni pickup ostaju čitljivi u preview scenama. Njihove boje i kod nisu menjani. Glow meduze ostaje uz telo i nema svetlo jezgro nalik metku.

## Provera

Napravljeno je deset determinističkih PNG prikaza u `build/art-director-pass`: `before-` i `after-` za Zadar, Rijeku, Split, Osijek i Zagreb, pri 960×1280. To su kontrolisane art kontakt-scene iz stvarnih funkcija za crtanje igre, sa fiksnim pozama i pozicijama, uključujući običnog raka i dva oklopna prikaza. Nisu snimci odigranih talasa. Proverena je separacija preko vode, vegetacije, dokova i zgrada. Nova paleta bolje odvaja meduzu i raka od okruženja; igrač i prikazani projektili/pickup ostaju jasno uočljivi.

Obnovljeni su oba atlasa kroz postojeće Godot bake alate: horde 253 pločice, 2048×2048; tank 297 poza, 2048×2432; oba sa rezultatom čuvanja 0. Dimenzije tekstura i runtime atlas putanje ostaju iste.

`weapon_system_test.gd`: **816 provera, 0 neuspeha**.

`combat_charge_test.gd`: **288 provera, 9 neuspeha**. Isti test je ponovljen sa sačuvanim `main.gd` pre passa i daje istih devet FAIL poruka (checkpoint/save i trial/reward provere). Ovaj pass ih ne popravlja. Logovi: `combat.log` i `baseline-combat.log` u direktorijumu preview slika.

Poređenje sa početnim snapshotom `main.gd` pokazuje samo novu funkciju za crtanje atmosferskog sloja i poziv posle crtanja hrvatske pozadine. Nisu menjani HP, damage, brzine, hitboxovi, AI, fire rate, talasi, progression, save/load, dropovi, debug sistemi niti kontrole.

## Performanse i granice provere

Godot 4.7.2, Compatibility/OpenGL, GTX 1050 Ti. Isti art harness je profilisan pre/posle, odvojeno, sa deset zagrevajućih i 60 merenih frejmova po gradu, uz ponovno crtanje svakog frejma. Medijana je oko **16,66 ms pre i posle** (60 Hz). Detalji su u `profile-before.log` i `profile-after.log`. To potvrđuje očuvanu kadencu ovih preview scena; nije benchmark gustog gameplay-a niti dokaz maksimalnog FPS-a jer je merenje ograničeno osvežavanjem.

Nema novih shader-a, svetala, bloom/postprocess prolaza, čestica ili čvorova po neprijatelju. Atmosfera dodaje jedan pravougaonik po hrvatskoj sceni. Dodatni rubovi su u keširanoj geometriji/pečenim atlasima. Kompresovani atlasi ukupno rastu približno 19 KB; njihov format i dimenzije ostaju isti. Tokom rendera nije bilo GDScript grešaka; Godot prijavljuje upozorenje pristupa sistemskom certificate store-u i u baseline i u novom prikazu.

## Fajlovi ovog passa

- `main.gd` — isključivo hrvatski sloj atmosfere.
- `croatia_marine_art.gd` — materijali, shading, rubovi i detalji morskih neprijatelja.
- `horde_enemy_atlas.res`, `regular_tank_atlas.res` — ponovo pečeni vizuelni resursi.
- `tools/art_director_capture.gd` — ponovljivi preview/profiling alat; ne pokreće kampanju niti čuva checkpoint.
- `docs/art-director-visual-polish-qa-sr.md` — ovaj izveštaj.

Preview slike, logovi, početni snapshotovi i izolovani baseline QA skriptovi nalaze se u `build/art-director-pass`. Bake alati dodatno osvežavaju PNG atlas preview-e u `build/marine-art-bake`.

Nije pravljen commit niti push.
