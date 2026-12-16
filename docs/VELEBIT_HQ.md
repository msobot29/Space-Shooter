# VELEBIT RESISTANCE BASE — implementacija i QA

2026-11-04, Godot 4.7.2.

## Zvanična lokacija i priča

Posle prvog neprijateljskog osvajanja Hrvatske, preživeli vojnici, naučnici i civili povukli su se u Velebit i osnovali podzemni štab otpora. Zvaničan naziv je **VELEBIT RESISTANCE BASE**, region **Velebit Mountains, Lika, Croatia**, približna WGS84 referenca **44,55° N / 15,15° E**, šire područje Baških Oštarija.

Ovo je autorski određena **izmišljena baza na stvarnoj geografskoj referenci**. Nije identifikovana postojeća zgrada, pećina niti stvarni vojni objekat. Zvanični [Park prirode Velebit](https://pp-velebit.hr/en/plan-your-visit/activities/hiking-walking) potvrđuje regionalni planinski kontekst Baških Oštarija; koordinate fikcionalne baze potiču iz projektnog zadatka, ne iz tog izvora. Nema novih dijaloga ni promene postojećih replika.

## Zajednička geografija

`campaign_geography.gd` sada sadrži jedinstvenu konstantu `HQ_LON_LAT = Vector2(15.15,44.55)`, u redosledu **longitude, latitude**, uz zajednički naziv i region. `hq_position()` koristi postojeću ekvidistantnu cilindričnu projekciju sa standardnom paralelom 44° N. Rezultat pre kamere i viewport skaliranja je približno **Vector2(244.6059,447.9167)**.

Isti rezultat koriste mapa Hrvatske/Bosne, povratak iz Zagreba i Sarajeva, let ka Podgorici, povratak iz Podgorice i prvi letovi ka Ohridu, Bitoli i Prilepu. Ispravljena je postojeća putanja prvog polaska za Bosnu: nakon posete HQ-u polazi se iz baze, a ne iz prethodno oslobođenog Zagreba. Kasniji letovi unutar regije ostaju između stvarno poslednjeg oslobođenog i sledećeg izabranog grada.

Prvi makedonski polazak više nije blokiran nedefinisanim HQ-om. Sva šest redosleda gradova sada se testiraju sa produkcijskom lokacijom baze. Skoplje ostaje zaključano do oslobađanja ostala tri grada; broj nivoa, rute i identifikatori sejvova nisu promenjeni.

Zadržani su trajanje i ponašanje kamere: Montenegro i North Macedonia polasci **3+6+3 s**, običan let ka gradu **6 s**, postojeća trajanja povratka iz Hrvatske/Bosne, povratak iz Podgorice **6 s**. Taj poslednji povratak sada zaista prikazuje geografski let Podgorica → Velebit, koristeći postojeću funkciju putanje, sa prelazom na planinski hangar. Combat gating, pause i checkpoint pravila ostaju ista; survival vreme i talasi ne počinju tokom putovanja.

Stari šematski crtež/konstante ostaju samo u neaktivnim odbrambenim fallback granama. Nijedna zvanična ruta ih ne bira uz definisanu bazu. Podaci o gradovima, državnim granicama i prirodnim spomenicima nisu pomerani.

## Originalni prikazi baze

Zajednički marker prikazuje simboličan planinski greben, skriven ulaz i svetleći lokator. Marker i tekst koriste istu kameru kao ruta; kontrolisana veličina sprečava rast ikone pri zumiranju. Povratak iz Podgorice prikazuje originalne kamene slojeve, kamuflirani otvor hangara i prigušena pristupna svetla. HQ modal prikazuje nazive baze/regiona i male preseke laboratorije i komandnog centra. Duplirani natpisi otkriveni u prvoj vizuelnoj proveri su uklonjeni.

Grafika je jednostavna originalna proceduralna geometrija. Prikaz planina je ilustracija, ne digitalni model reljefa ili izgled stvarne pećine. Nema spoljne umetničke građe ili novih runtime resursa.

## Provere

- **17 postojećih Godot regresionih paketa: 18.158 provera, 0 neuspeha.** Geografski paket sada ima 522 provere, makedonski 895, Montenegro travel 63; ostali brojevi ostaju kao u prethodnom izveštaju gradova. Uključeni su svih 71 debug nivo, šest makedonskih redosleda, sejvovi, death penalties, oba eksperimentalna oružja, kill-charge BRIMSTONE, Shield, Reactive Armor i destruction regresije.
- Geografski test potvrđuje da je HQ unutar licencirane granice Hrvatske, longitude/latitude redosled, projekciju/round-trip i pravac svih 15 odredišta (10 starih gradova, Podgorica, četiri makedonska grada). Odlasci i povratci dele iste krajnje tačke i transformaciju kamere.
- Montenegro test koristi stvarne nove projektovane krajnje tačke: 901 uzorak napredovanja i 1200 uzoraka kontinuiteta za svaku od tri pozicije sletanja; prelazi faza, pause, Continue i ulazak u dijalog ostaju pokriveni.
- Makedonski test proverava prvi let ka sva tri dostupna grada, pauzu i blokiranje borbe do završenog dolaska, povratak od šest sekundi ka Velebitu, HQ dijalog i save/load. Neispravan test-provider HQ-a ostaje eksplicitno testiran kao odbrambeni slučaj.
- Python build/manifest testovi: **6 prošlo**.
- **Godot MCP:** završena izrada **36 QA snimaka** na 1280×720, 1920×1080 i 720×960, bez MCP/GDScript grešaka (`errors=[]`, `finalErrors=[]`). Prikazi pokrivaju mapu, HQ modal, povratak iz nivoa 25/50/51, tri faze puta ka Podgorici i sva tri prva makedonska odredišta. Snimci su vizuelno pregledani; nije sprovedeno novo ljudsko odigravanje svih 71 nivoa.
- CLI prijavljuje postojeću Windows poruku `Failed to read the root certificate store`, uz exit 0 i uspešne testove; završni MCP nema tu grešku. Prvobitna QA greška kopiranja read-only niza i strogo poređenje float koordinata ispravljeni su pre završne regresije.

## QA snimci

[Trajna mapa sa HQ markerom](velebit-hq-map.png) · [HQ debriefing](../build/velebit-hq-qa/hq-debriefing-720x960.png) · [Planinski hangar](../build/velebit-hq-qa/return-podgorica-5.9-720x960.png)

[HQ → Podgorica, 720p](../build/velebit-hq-qa/podgorica-6.0-1280x720.png) · [Povratak iz Bosne, 1080p](../build/velebit-hq-qa/return-level50-1920x1080.png) · [HQ → Ohrid](../build/velebit-hq-qa/depart-ohrid-720x960.png) · [HQ → Bitola](../build/velebit-hq-qa/depart-bitola-720x960.png) · [HQ → Prilep, 1080p](../build/velebit-hq-qa/depart-prilep-1920x1080.png)

Ostalih snimaka i logova ima u `build/velebit-hq-qa/`. Stari QA PNG fajlovi iz ranijih zadataka koji govore da je HQ nedefinisan ostaju istorijski artefakti, ne važeće stanje igre.

## Izmenjeni i novi fajlovi

Izmenjeni kod: `campaign_geography.gd`, `main.gd`, `macedonia_flow.gd`.

Izmenjeni testovi: `tests/campaign_geography_test.gd`, `tests/montenegro_travel_test.gd`, `tests/macedonia_test.gd`.

Dokumentacija: `README.md`, `docs/CAMPAIGN_GEOGRAPHY.md`, `docs/NORTH_MACEDONIA.md`, `docs/NORTH_MACEDONIA_POLISH.md`; novi `docs/VELEBIT_HQ.md` i `docs/velebit-hq-map.png`. Privremene vizuelne scene i logovi su pod ignorisanim `build/velebit-hq-qa/`.

## Ograničenja i zaštita

Referenca je približna i fikcionalna; karta ostaje regionalna arkadna projekcija sa ranije dokumentovanim distorzijama, a letovi su direktne stilizovane putanje, ne realne vazduhoplovne trase ili simulacija nadmorske visine. Nije dodat stvarni teren visinske karte, novo merenje FPS-a niti novi release build. Raniji blokator nedostajuće lokacije baze je uklonjen.

SHA-256 pre/posle potvrđuje neizmenjene developer campaign save, kontrole, `project.godot`, podatke geografije, BRIMSTONE i combat progression module. Postojeće lokalne izmene i oba Git stash-a su očuvani. Nema commita, pulla, reseta ni pusha.
