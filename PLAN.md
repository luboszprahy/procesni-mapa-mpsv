# PLAN — Procesní mapa MPSV

Verze: 1.0 (19.08.2026) | Navazuje na `PRD.md` | Stav postupu drží `STATUS.md`

## Fáze

| # | Fáze | Stav |
|---|---|---|
| F0 | Normalizace podkladů + prototyp mapy | **hotovo** |
| F1 | SharePoint rejstřík — schéma, provisioning, import dat | **hotovo** |
| F2 | Canvas app pro pořizování aktivit | **hotovo** (1.0.0.23 ověřeno v provozu 21.08.) |
| F3 | Publikační flow: data → HTML mapa v Site Assets | **hotovo** (ověřeno v provozu 21.08.) |
| F4 | Přenos na tenant MPSV | **blokováno** — bez přístupu k tenantu MPSV (21.08.) |
| F6 | Připomínky z provozu: mapa, drobnosti v appce, dashboard, zadávací obrazovky, úklid číselníků, sjednocení editace | A–G **hotovo** (1.0.0.37, čeká na import) |
| F5 | Generování textu organizačního řádu | fáze 2 (po 06/2028) |

Brány s `/audit` (agent `powerplatform-auditor`): před importem do DEV (konec F1),
před transportem na MPSV (konec F3), před předáním (konec F4).

---

## Hotové fáze (plné znění v `PLAN-archiv.md`)

- F0 — Normalizace a prototyp (HOTOVO)
- F1 — SharePoint rejstřík
- F2 — Canvas app pro pořizování
- F3 — Publikační flow (mapa se zapečenými daty)
- F6 — Připomínky z provozu (zadáno 21.08.2026)
- F6/E — Zařazení v detailu, dialog mazání, úklid osiřelých položek
- F6/F — Sjednocení editace a úklid přímo z přehledu
- F6/G — Akce nad HTML mapou na přehledu, rolovací nabídky
- F7 — Připomínky po vyzkoušení 1.0.0.50 (zadáno 24.08.2026)
- F8 — Kratší notifikace a přenositelnost přes env proměnné (zadáno 28.08.2026)
- F9 — Přenositelnost mezi tenanty bez ručních kroků (zadáno 30.08.2026)
- F10 — Životní cyklus kódu: přesun jako zánik + vznik (zadáno 30.08.2026)
- F11 — Záloha a hromadný import (zadáno 30.08.2026)
- F12 — sjednocená nabídka Data a vydání šablony (zadáno 01.09.2026)
- F13 — Číselníky v šabloně, sirotčí aktivity, čas u záloh (zadáno 02.09.2026)
- F14 — Zápis krátkého názvu přes REST, konec dvoubalíkového režimu (zadáno 05.09.2026)
- F15 — Skutečný číselník útvarů z MPSV listu (zadáno 06.09.2026)
- F16 — Více vlastníků na agendě, procesu a dílčím procesu (zadáno 06.09.2026)
- F17 — Sjednocení pruhu voleb na úvodní obrazovce (zadáno 06.09.2026)
- F18 — generovaná nasazovací sada pro PPF (`deploy/ppf/`) — HOTOVO 07.09.2026
- F19 — úklid `deploy/`: jen hotové sady — HOTOVO 07.09.2026
- F20 — druhé zobrazení mapy: rozkladový diagram — HOTOVO 07.09.2026
- F21 — úklid mapy a sjednocení barev (zadáno 07.09.2026) — HOTOVO
- F22 — vodorovná varianta rozkladu (zadáno 07.09.2026) — HOTOVO

Odkazy z návodů a kódu na „krok 9b/10", F6/D a F11/4 míří do archivu.

## F4 — Přenos na tenant MPSV

### 12. Provisioning + import reálných dat

Stejné skripty jako F1, jiný web, data z `runs/normalize/` (ne anonymizovaná).

**Pořadí kroků (adresa webu je v balíku na 20 místech, nález B-01):**

1. provisioning listů na webu MPSV (`setup_sharepoint.js`),
2. import solution do prostředí MPSV a **zapnutí všech čtyř flow**,
3. appku ve Studiu **přepojit na web MPSV** a zaregistrovat `ExportFlow`
   jako datový zdroj (`FlowNameId` přiděluje až cílové prostředí),
4. mikro-změna → Save → Publish → **export solution**,
5. lokálně znovu spustit `build_mapa_flow.py`, `build_export_flow.py`
   a `add_mapa_schedule.py` — adresu i GUIDy listů si vezmou z připojení appky,
5b. **`AktualizaceKratkehoNazvu` se tímhle nespraví** a je to jediné flow,
   které chce ruční zásah (nález B-01, kolo 4):
   - `src/build_flow.py` má na řádku 20 konstantu `LIST_AKTIVITY` — GUID listu
     Aktivity. **Přepsat na GUID téhož listu na MPSV** (vypíše ho
     `setup_sharepoint.js` nebo `export_sp_schema.js`). Runtime výraz tam
     nejde: flow se naimportuje, ale nepůjde zapnout (pravidlo `PatchItem`).
   - Trigger flow je nad listem Aktivity, takže se **nedá přepojit úpravou
     definice** — v Power Automate designeru nad webem MPSV se založí nová
     kostra (trigger „When an item is created or modified" nad listem Aktivity
     + jedna akce Compose), exportuje se a `build_flow.py` do ní dopíše zbytek.
   - Teprve pak dá `check_solution.py` zelenou; do té doby správně selže na
     tomhle flow.

6. ručně přepsat `varMapaUrl` v `src/app_src/App.pa.yaml` (jediné ručně psané
   místo — canvas app textové env proměnné číst neumí),
7. `build_app.py` + brány + import výsledku.

**verify:** počty položek = počty v `runs/normalize/*.csv`; kritérium A6 z PRD
— `check_solution.py` musí projít bez chyby (selže, když některé flow míří na
jiný web než canvas app) a jeho varování o počtu míst musí uvádět web MPSV.
**edge cases:** jiné názvy útvarů, jiná oprávnění, jiný jazyk webu.
**risk:** DLP nebo politiky MPSV můžou zakázat custom script v Site Assets →
fallback na canvas app pro zobrazení mapy (viz krok 10).

### 13. Předání — co: `deploy/navod_sprava.md`

Návod pro správce procesního rámce: jak přidat sekci, jak pořídit aktivitu,
jak spustit publikaci mapy, co dělat při chybě.

**verify:** návod projde sekční správce bez asistence — kontrolní průchod
s uživatelkou.
**risk:** nezdokumentovaný krok „po importu zapnout flow" → typický zdroj
falešného hlášení „appka nefunguje". Musí být v návodu.

### 14. Brána: `/audit` před předáním

---

## Náměty na rozšíření (neschválené, k připomenutí)

Přepracováno 25.08.2026 (původní seznam z 23.08.2026 byl psaný před exportem
a před zrušením `stav_mapovani`). **Nic z toho není zadané ani rozpracované.**
Řazeno podle toho, co projektu chybí nejvíc, ne podle náročnosti.

Východisko, ze kterého to počítám: rejstřík má **7 agend, 46 procesů, 250
dílčích procesů — a 46 aktivit**. Popsaných je 26 dílčích procesů z 251, tedy
zhruba **desetina**. Do 06/2028 se má zmapovat zbytek a z výsledku vzniknout
text organizačního řádu. Tomu má odpovídat i pořadí námětů.

---

### A. Co brzdí běžný provoz

#### R-1 · Hromadné pořízení aktivit — **podle mě jednoznačně první**

Zadavatelka pracuje s excelovými kartami (~45 aktivit na sekci) a sekcí je
sedm. Appka umí zakládat po jedné; hromadný import existuje jen jako
`deploy/mpsv/02_import_dat.js` do konzole prohlížeče — nástroj pro vývojáře,
ne pro správce rámce. Každá další karta dnes znamená 45× proklikat formulář.

**Nově je to levnější, než bylo.** Export do Excelu už umí vyrobit tabulku
v přesném tvaru rejstříku, takže se nabízí **obousměrná cesta**: exportovat
prázdnou nebo rozpracovanou větev → vyplnit v Excelu, na který jsou útvary
zvyklé → nahrát zpět do knihovny → flow založí a aktualizuje.

Klíčové je, aby import **nebyl slepý zápis**: nejdřív náhled „co vznikne /
co se změní / co je duplicita" a teprve po potvrzení zápis. Kódy přiděluje
týž mechanismus jako appka.

**Odhad:** flow nad knihovnou + obrazovka náhledu v appce. Největší riziko je
parsování Excelu ve flow — konektor umí jen tabulky (`Get tables`), takže
šablona musí být formátovaná jako tabulka, ne volná mřížka.

#### R-2 · Pohled „kdo má co dodělat"

Přehled ukazuje součty, ne rozpad podle sekcí a vlastníků. Přitom poměr
zmapovanosti je hlavní metrika projektu a řízení potřebuje odpověď na „který
odbor má kolik dílčích procesů bez jediné aktivity".

Data na to jsou — `colStrom` už nese `aktC`/`aktS` na každé úrovni. Chybí
jen obrazovka: tabulka útvar × (dílčích procesů / z toho popsaných / aktivit
/ z toho schválených) s prokliky do stromu a exportem přes hotové flow.

---

### B. Co projekt dluží svému zadání

#### R-3 · Generování textu organizačního řádu — **nově laciné, dřív drahé**

`PRD.md` to má jako **FR-4, fáze 2, po 06/2028**. Ten odhad platil, dokud
nebylo z čeho dokument skládat. Dnes existuje `ExportFlow`, které z plochého
seznamu řádků staví `.doc` — a pole `text_pro_or` je v listu Aktivity od
začátku. Chybí tedy jen **třetí volba v nabídce Export**: místo tabulky
vysázet text v členění podle vykonávajícího útvaru, ve tvaru vzoru
`VZOR_OŘ - nově sekce 3`.

**Proč to navrhuji předsunout:** je to jediný výstup, kvůli kterému celý
projekt vznikl. Až bude vidět, jak vygenerovaný text vypadá vedle vzoru,
ukáže se, jestli je pole `text_pro_or` vyplňované užitečně — a to je lepší
zjistit u 46 aktivit než u 2 000.

**Riziko:** vzor OŘ má vlastní číslování a formulace („útvar zajišťuje…“),
které se z holého `text_pro_or` nemusí složit. Než se to postaví, patří se
projít vzor a doplnit do PRD, co přesně se generuje a co zůstává ruční.

#### R-4 · Schvalování s rolemi a notifikací

Stav „schváleno" dnes přepne kdokoli s přístupem. Metodika má role (vlastník
procesu, sekční správce, správce rámce), ale bez oprávnění a notifikace je
schválení čestné prohlášení. U evidence, ze které se stane vnitřní předpis,
to dřív nebo později někdo napadne.

Postavitelné bez Dataverse: skupiny SharePointu na role, `stav` přepínatelný
jen členem odpovídající skupiny (kontrola v appce + oprávnění na listu),
notifikace flow do Teams nebo mailem. Vzor na notifikace je ověřený.

#### R-5 · Snímek rejstříku k datu

Až se z rejstříku stane podklad předpisu, bude potřeba odpovědět „jak to
vypadalo, když se to schvalovalo". SharePoint verzuje jednotlivé položky, ale
ne rejstřík jako celek a přes appku se k tomu nikdo nedostane.

Levná varianta: publikační flow už umí vyrobit HTML mapu — ať vedle
`procesni_mapa.html` ukládá i datovanou kopii a v Site Assets vznikne řada
snímků. Dražší varianta: list `Snimky` s odkazem, datem a poznámkou, co se
tehdy schvalovalo.

---

### C. Provozní jistoty

#### R-6 · Datum poslední publikace mapy

„Obnovit HTML" řekne „spuštěno" a tím to končí — uživatel neví, jestli flow
doběhlo ani k jakému okamžiku jsou data v mapě. Flow by mělo zapsat datum do
listu `Nastaveni` (PRD s ním počítá) a přehled ho ukázat vedle tlačítka.

#### R-7 · Kdo a kdy záznam změnil

SharePoint drží `Modified` a `Editor`, appka je nezobrazuje. Dva řádky
v detailu aktivity; u podkladu pro organizační řád je dohledatelnost na místě.

#### R-8 · Oprávnění po sekcích

Dnes je v rejstříku jedna sekce a všichni na ni vidí stejně. Jakmile přibudou
další, sekční správce nemá důvod editovat cizí sekci. Řešitelné oprávněními
na úrovni položek nebo filtrem + skupinami; stojí za rozhodnutí **dřív**, než
se naimportuje druhá sekce, protože zpětně se to dělá hůř.

---

### D. Drobnosti

- **Jedinečnost kódu** drží jen optimistický zámek v appce; „Enforce unique
  values" na `Title` by z tiché duplicity udělalo hlášku (viz A-01 v `AUDIT.md`).
- **Rozvržení je pevné** na 1366×768; na menším monitoru Power Apps appku
  zdrobní, ale nepřeskládá.
- **Aktivita zařazená do víc dílčích procesů** se v mapě objeví vícekrát
  a mapa nenaznačí, že jde o tutéž činnost.
- **Osiřelé vazby** v tabulce `Vazba aktivita–dílčí proces` nemají vlastní
  filtr, protože vazební tabulka nemá obrazovku.
- **Exporty se hromadí** v Site Assets — každý běh je nový soubor s razítkem.
  Úklidové flow po N dnech je pár akcí.
- **Pozice posuvníku stromu** se při návratu z detailu neobnoví (rozbalené
  větve ano). Power Apps scroll galerie z `pa.yaml` neovlivníš.

---

### Co bych dělal v jakém pořadí

1. **R-1** — bez něj se rejstřík nenaplní a všechno ostatní pracuje s deseti
   procenty dat.
2. **R-3 jako pilot na sekci 3** — ukáže, jestli se sbírají správné údaje,
   dokud je levné to změnit.
3. **R-2** — jakmile začne dat přibývat, bude potřeba je řídit.
4. **R-8** — rozhodnout před druhou sekcí, ne po ní.

Zbytek podle toho, co se v provozu ozve. **K1** (předpočítané počty, viz níže)
se stane povinným kolem 1 500 aktivit — to je zhruba tehdy, až bude R-1
v provozu a rejstřík poroste.

---

## Připravený plán: rejstřík nad 2 000 aktivitami

Sepsáno 23.08.2026, **odloženo rozhodnutím zadavatele** — při 47 aktivitách
není co řešit. Tenhle plán tu leží hotový, aby se k němu dalo sáhnout bez
dalšího přemýšlení, až přijde čas.

### Kdy to vytáhnout

Spouštěč je **zhruba 1 500 aktivit**. Tou dobou je pořád rezerva a je čas
pracovat v klidu. Dobrý průběžný ukazatel: 250 dílčích procesů × průměrně
8 aktivit = 2 000, takže hranice přijde zhruba při zmapování poloviny
rejstříku.

### Proč zvednutí limitu nestačí

`DefaultConnectedDataSourceMaxGetRowsCount` je dnes 2 000 a **to je strop,
který Power Apps nedovolí překročit**. Řešení tedy není mít víc dat v paměti,
ale nepotřebovat je tam.

Rozhoduje delegace: `Filter(Aktivity, sekce = "3")` SharePoint vyřídí sám
a galerie si výsledek dotahuje po stránkách bez omezení. Cokoli, čemu
konektor nerozumí (`Search` uvnitř textu, `CountRows`, choice přes `.Value`,
`LookUp` do kolekce v podmínce), se počítá až v appce nad prvním oknem dat.

### K1. Předpočítané počty na dílčím procesu

**co:** `src/schema.json`, `src/make_setup.py`, `src/app_src/*`

Strom na přehledu ve skutečnosti aktivity nepotřebuje — potřebuje jejich
**počty**. Dílčí proces dostane sloupce `pocet_aktivit` a `pocet_schvalenych`
(Number; `make_setup.py` dnes typ Number neumí, musí se doplnit). Strom se pak
postaví ze 7 + 46 + 250 = 303 řádků, což se do limitu vejde s velkou rezervou
i při plném rejstříku.

Počty udržuje **appka inkrementálně** při každém svém zápisu (+1 / −1 při
založení, smazání, změně stavu a přesunu aktivity) — to je delegovatelné
a bez limitu. Pro nápravu po ruční editaci v SharePointu tlačítko
**„Přepočítat počty"** pro správce.

**verify:** založit aktivitu → číslo u dílčího procesu vzroste bez znovunačtení;
smazat → klesne; přesunout jinam → klesne u starého, vzroste u nového.
**edge cases:** selhání zápisu uprostřed (počet zůstane vedle — proto tlačítko
přepočtu); souběžný zápis dvou uživatelů.
**risk:** inkrementální údržba je na víc místech a každé opomenutí se projeví
tiše. Kontrola: brána, která ověří, že každý `Patch`/`Remove` nad `Aktivity`
sahá i na počty.

### K2. Aktivity ve stromu až po rozbalení

**co:** `src/app_src/scr_Dashboard.pa.yaml`

Řádky aktivit se do `colStrom` doplní až při rozbalení konkrétního dílčího
procesu — delegovaným `Filter(Aktivity, dilci_proces_kod = …)`, tedy vždy
úplně, bez ohledu na velikost rejstříku.

Tlačítko **„+ aktivity"** (rozbalit vše) je jediné místo, kde se limit udrží:
načte, co se vejde, a popisek to musí říct. Hromadné rozbalení 250 dílčích
procesů je stejně nepřehledné, takže to není velká ztráta.

**verify:** rozbalit dílčí proces s 20 aktivitami → všech 20; sbalit a rozbalit
znovu → nenačítá se dvakrát.
**risk:** filtr stavu a chip osiřelých dnes pracují nad `colStrom` jako celkem
— po změně musí počítat z předpočítaných čísel, ne z řádků.

### K3. Seznam aktivit zpátky na delegovaný dotaz

**co:** `src/app_src/scr_Ciselnik.pa.yaml`

Filtry sekce, útvar a stav jsou rovnosti a SharePoint je deleguje, pokud jsou
sloupce indexované. **Háček:** `stav` je Choice a choice se nedeleguje — musel
by přibýt pomocný textový sloupec, nebo se stav filtroval až nad výsledkem.

Hledání uvnitř textu delegovat nejde nikdy. Buď pomocný indexovaný sloupec
`nazev_norm` (bez diakritiky, malá písmena) a `StartsWith`, nebo fulltext
odkázat na publikovanou HTML mapu, která má data v prohlížeči a hledá bez
omezení.

### K4. Osiřelé aktivity příznakem

Podmínka `IsBlank(LookUp(colDilci, …))` se nedeleguje nikdy. Aktivita dostane
příznak `osirely`, který nastaví flow při změně číselníku nebo jednou denně —
může to být totéž flow, které publikuje mapu.

### Co se do plánu nevešlo a proč

- **Dataverse** by problém vyřešil elegantně (deleguje i `Contains`), ale
  `PRD.md` ho vylučuje kvůli licencím. Zůstává jako záložní cesta; datový
  model je na něj převeditelný bez ztráty, jak zadání vyžaduje.
- **Stránkované načítání do kolekce** je v Power Fx bez `Skip()` křehký trik.
- **List per sekce** by rozbil vazby a kódy.

---

## F5 — Generování textu OŘ (fáze 2)

Ze schválených aktivit (`stav = schváleno`) sestavit text organizačního řádu
v členění podle vykonávajících útvarů, ve tvaru vzoru
`input/VZOR_OŘ - nově sekce 3_17.7.2026.docx`.

**verify:** vygenerovaný text pro sekci 3 se porovná se vzorem — shoda struktury
a pokrytí všech aktivit.
**risk:** pole `Text pro OŘ` bude v datech dlouho prázdné; generování má smysl
až po jeho naplnění.

## F23 — kolize kódu se sirotky: volba místo odmítnutí (zadáno 08.09.2026)

Zadal uživatel po nálezu v provozu: agenda 07 byla smazaná, jejích 12 procesů
zůstalo jako sirotci a novou agendu 07 už nejde založit. Přidělovaný kód je
max+1 (= 07) a ten je blokovaný, takže **nejde založit žádná nová agenda**.
Návod přitom na ř. 214 doporučuje přesně ten postup, který appka na ř. 218
odmítá — rozpor v dokumentaci je součástí nálezu.

Tvrdé odmítnutí nahradí dialog: převzít sirotky / založit pod dalším volným
kódem / zrušit. Ochrana zůstává — nic se nepřilepí tiše.

1. [Zápis do sdíleného tlačítka] — co: nový skrytý `btn_ZapisC`
     v `scr_Ciselnik.pa.yaml`; přesunout do něj `IfError(If(varUrovenTyp …
     Patch(…)))` z `btn_ZalozitC` (ř. 1427-1527)
   verify: `check_app.py` zelený + diff — zapisovaný blok bajtově týž
   edge cases: čte `txt_NazevC` / `drp_AgendaC` / `drp_ProcesC` — musí zůstat
     na téže obrazovce
   risk: `Select()` na `Visible:=false` — vzor už běží (`btn_RozebratN`,
     `scr_Nahled.pa.yaml:264`)

2. [Rozhodovací větev] — co: `btn_ZalozitC.OnSelect` — kolize → Notify jako
     dosud; sirotci → `Set(varSirotciModalC, true)`; jinak `Select(btn_ZapisC)`
   verify: mutace „smazaná větev sirotci" shodí bránu
   edge cases: kolize i sirotci zároveň → kolize má přednost
   risk: sirotci se dál počítají nad zdrojem, ne nad kolekcí

3. [Náhradní kód] — co: `varNahradniKodC` = první kód neobsazený ANI se
     sirotky; `Sequence(99)` agenda/proces, `Sequence(999)` dílčí
   verify: test nad reálnými daty — obsazeno 00-04,06 + sirotci pod 05 a 07
     → musí vyjít `08`
   edge cases: vše obsazené → prázdno, tlačítko se schová; kandidáta mezitím
     někdo zabral → kontrola nad zdrojem těsně před zápisem
   risk: `Sequence` ve `Filter` s `As` — PA1001 se pozná až ve Studiu

4. [Modál] — co: `rec_SirotciStinC/KartaC/PruhC`, nadpis, text, galerie
     `gal_SirotciC` s výpisem, tři tlačítka; pruh `stylPozor`
   verify: `check_app.py` proti `control_templates.json`
   edge cases: 12 sirotků se nevejde → galerie roluje, text nese celkový počet
   risk: geometrie bez Studia neověřitelná — držím rozměry modálu mazání

5. [Převzít] — co: zavřít modál, `Select(btn_ZapisC)`,
     `UpdateIf(colCiselnik, rodic = varNovyKodC, { uklid: false })`
   verify: sirotci zmizí z přepínače bez znovuotevření obrazovky
   edge cases: nová agenda má dnes natvrdo `uklid: true` — s převzatými
     procesy musí být `false`
   risk: opomenutí se projeví jako „uklidil jsem a pořád tam jsou"

6. [Založit pod dalším volným] — co: ověřit nad zdrojem,
     `Set(varNovyKodC, varNahradniKodC)`, `Select(btn_ZapisC)`
   verify: popisek tlačítka nese konkrétní kód, ne obecné „jiný kód"
   edge cases: prázdný náhradní kód → `Visible: false`
   risk: uživatel čeká 07 a dostane 08 — proto to musí být vidět předem

7. [Návod] — co: `docs/navod_sprava.md` §6 ř. 214-219, odstranit rozpor
   verify: grep na obě věty, přečíst odstavec
   edge cases: propisuje se do `deploy/ppf` i `deploy/mpsv`
   risk: starý text = uživatel dál dělá to, co appka nepustí

8. [Brána] — co: kontroly v `check_app.py` — `btn_ZapisC` existuje a je volaný
     ze tří míst, `btn_ZalozitC` neobsahuje `Patch`, modál má tři tlačítka
   verify: 4 mutace (smazaný `Select`, `Patch` zpět v `btn_ZalozitC`, chybějící
     `UpdateIf uklid`, náhradní kód ignorující sirotky) — každá z jiného důvodu
   risk: zelená brána nad zeleným kódem nedokazuje nic

9. [Build 1.0.0.102] — co: `build_app.py --solution input/procesnimapa_1_0_0_94.zip
     --verze 1.0.0.102`, pak obě `make_deploy_*.py`
   verify: `check_app.py --solution` nad hotovým zipem, `check_solution.py`
   risk: reálné ověření až importem na PPF DEV

**Vědomě mimo rozsah:** algoritmus přidělování kódu zůstává max+1, takže kód
`05` je dál nedostupný. Ruční zadání kódu při zakládání je samostatné zadání.

## F24 — číselník útvarů: nabídka v šabloně, kontrola v importu (08.09.2026)

Zadal uživatel nad snímkem šablony: sloupce *Vlastník agendy / procesu /
dílčího procesu* nenabízely hodnoty z číselníku. Při rozboru vyšly najevo
další dvě věci, obě opravené v témž kroku.

1. [Nabídka útvarů] — co: `UTVAROVE` v `src/make_sablona.py` — validace
     `=Cis_Utvary` i pro `spolupracuje` a tři sloupce vlastníků
   verify: `check_sablona.py` (222 kontrol) + mutace „vypadlá nabídka
     u Spolupracuje" → brána hlásí „má 0 rozbalovátek"
   edge cases: sloupce připouštějí víc útvarů oddělených „; " → seznamová
     validace by je odmítla, takže `showErrorMessage=False`
   risk: sešit tím ztratil ochranu proti překlepu — řeší ji krok 3

2. [Skutečné útvary v anonymní sadě] — co: `anonymize.py` — mapování útvarů
     zrušeno, `utvary.csv` se opisuje 1:1; pojistka v `make_import.py`
     útvary nehlídá
   verify: `runs/anonym/utvary.csv` má `0;Ministr`, `12;O12`; PPF sada nese
     `O11`, `Sekce 3` a **žádné** „MPSV"; `check_import.js` smoke test zelený
   edge cases: `sekce` v aktivitách je holé číslo — dřív se mapovalo, teď ne
   risk: pojistka proti odeslání ostrých dat do cizího tenantu tím zeslábla
     na názvy úřadu a předpisy; napsáno u ní nahlas

3. [Kontrola útvarů v ImportFlow] — co: `Kody_utvaru` z listu `Útvary`,
     `utvary_v_ciselniku()`, rozšířené `Chybne`/`Uplne`, `Popis_utvar`
   verify: `check_import_flow.py` (261 kontrol) + mutace „vykonava se
     nekontroluje" → brána hlásí obě strany rozkladu
   edge cases: prázdný útvar je legitimní → prázdný řetězec mezi platné kódy;
     „71; 71" → vstup se dedupuje `union(x, x)`, jinak by průnik nesouhlasil;
     `spolupracuje` se **nekontroluje** — v kartách je to volný text (0 z 22
     neprázdných hodnot má tvar kódu)
   risk: výraz neřekne, KTERÝ útvar je špatně — jen řádek a že jde o útvar;
     vypsat konkrétní kód by chtělo další rozklad

4. [Balík 1.0.0.103] — co: `build_import_flow.py --solution` a pak
     `build_app.py --verze 1.0.0.103`, obě `make_deploy_*.py`
   verify: `check_solution` OK, `check_app --solution` čistý,
     `check_import_flow` 261 kontrol
   risk: ověření v provozu je až importem na PPF DEV
