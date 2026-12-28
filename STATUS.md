# STATUS — Procesní mapa MPSV

Aktualizováno: **2026-09-08 12:35**. Balík **1.0.0.107** — dvě věci z provozu:
**F23** (kód jde při zakládání zvolit, osiřelé položky pod ním se dají převzít)
a **F24** (číselník útvarů: nabídka v šabloně, kontrola v importu, skutečné
útvary i v anonymní sadě). Balík 104 k tomu přidává **opravu chyby `Index`**
z provozu a **HTML mapu výchozím stavem rozbalenou až na aktivity**.

Předchozí stav: 1.0.0.101 — mapa (F20–F33), 1.0.0.100 — F15/F16/F17.

## Souběžně: nasazení přes PnP PowerShell (13.09.2026)

Vedle prohlížečové cesty (`setup_sharepoint.js` / `import_data.js`) je nově
**nasazení bez člověka u konzole** — app-only certifikátem, skripty
`src/sp_create_site.ps1`, `sp_provision.ps1`, `sp_import.ps1`,
`sp_publish_mapa.ps1`. Přístupovou vrstvu drží samostatný projekt
„agentní mód pro M365".

Ověřeno nasazením do vlastního dev tenantu **PPF637** (ne PPF DEV, ne MPSV):
web `/sites/procesnimapa`, 7 seznamů, 3 knihovny, 439 položek anonymizovaných
dat, mapa vystavená a zkontrolovaná v prohlížeči. Import je idempotentní;
přepínač `-Clear` listy před importem vyprázdní, což je potřeba, když se
změní hodnoty u položek, které už v listu jsou — běžný běh je podle `Title`
jen přeskočí. Přesně to nastalo po změně anonymizační mapy útvarů z F24.

Mapa je na webu **odkazem**, ne vloženým rámcem: SharePoint vykreslí iframe
jen z domén uvedených v Admin centru mezi zdroji vkládání, vlastní tenant
tam není a Embed web part pak zobrazí prázdnou plochu bez chyby v konzoli.

## CO JE NA TOBĚ — v tomhle pořadí

1. **Otestuj balík 1.0.0.107 na PPF DEV.** Celá sada je v **`deploy/ppf/`**,
   postup krok za krokem v `deploy/ppf/README.md` (sedm kroků).

   - **`ImportFlow` po importu ručně zapni** — import stav zapnutí nemění
     a flow se v 103 změnilo (kontrola útvarů).
   - **Krok 2 spusť znovu** (`deploy/ppf/02_import_dat.js`): číselník útvarů
     už není anonymizovaný, takže v listu `Útvary` jsou teď `O11`, `Sekce 3`
     a čísla odborů místo „Utvar 91 (odbor)". **Staré anonymní útvary
     v listu zůstanou** — skript je idempotentní podle `Title`, ale nemaže;
     smaž je ručně, jinak budou v nabídce obojí.
   - Do Site Assets nahraj `deploy/ppf/site_assets/` — je tam i nová importní
     šablona (nabídka útvarů u pěti sloupců).

   **Co zkusit u F23** (Editace → Agendy → Nová):
   - pole *Kód* je předvyplněné návrhem a jde přepsat; vedle něj svítí stav
     (volný / obsazený / N osiřelých);
   - napiš `07` → dialog vypíše 12 osiřelých procesů a nabídne
     *Převzít je pod novou agendu* / *Založit jako 08* / *Zrušit*;
   - po „převzít" musí těch 12 procesů zmizet z chipu **osiřelé** hned,
     bez zavření obrazovky.

   **Co zkusit u F24** (šablona importu):
   - sloupce *Spolupracuje*, *Vlastník agendy / procesu / dílčího procesu*
     mají rozbalovátko útvarů; víc útvarů jde napsat ručně přes „; ";
   - řádek s vymyšleným útvarem (třeba `999`) musí import **odmítnout**
     a v hlášce říct „útvar v číselníku není".

2. Ještě neodzkoušená v provozu je oprava `substring` z balíku 96 — plný přesun
   z aplikace, blok **I** testovacího scénáře. To je jediné, co u přesunu chybí.
3. Až bude přístup na MPSV: import `deploy/mpsv/` a zapnout
   `AktualizaceKratkehoNazvu` (blok **K** testovacího scénáře).

Historie a starší otevřené body: `STATUS-archiv.md` (jen při dohledávání; „Ještě otevřené z dřívějška",
„MPSV — co bude potřeba, až bude přístup", „Otevřené").
