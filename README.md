# Embrace: verberg Office Online-opties

Een kleine extensie voor Microsoft Edge die in het intranet van Gemeente Gooise Meren (Embrace, `intra.gooisemeren.nl`) de menuopties **Open met Word Online**, **Open met Excel Online** en **Open met PowerPoint Online** verbergt. De opties voor de desktop-apps (**Open met Word**, **Open met Excel**, **Open met PowerPoint**) blijven gewoon staan.

![Icoon](extensie/icons/icon128.png)

## Wat doet de extensie?

- Verbergt de Online-opties overal waar die tekst als menu-item of knop verschijnt: in het menu bij **Openen**, in het **...**-menu bij een bestand en in het zijpaneel.
- Werkt ook voor menu's die pas verschijnen als je erop klikt.
- Werkt alleen op `https://intra.gooisemeren.nl`. Op andere sites doet de extensie niets.
- Verstuurt geen gegevens en vraagt geen extra rechten.

## Installeren

**Voor de hele organisatie** installeert ICT de extensie via Intune. Zie [UITROL.md](UITROL.md). Edge haalt de extensie en latere updates dan zelf op van GitHub Pages.

**Om zelf te testen** kun je de extensie los laden:

1. Download deze repository (groene knop **Code** → **Download ZIP**) en pak hem uit.
2. Open Edge en ga naar `edge://extensions`.
3. Zet links onderin **Ontwikkelaarsmodus** aan.
4. Klik op **Uitgepakt laden** en kies de map `extensie` (de map waarin `manifest.json` staat).
5. Ververs het intranet (F5).

Haal deze testversie weer weg zodra de versie via Intune binnen is, anders draait de extensie twee keer.

## Controleren

1. Open een groep in het intranet en ga naar **Documenten**.
2. Klik bij een Word-, Excel- of PowerPoint-bestand op **Openen** of op **...**.
3. Je ziet alleen nog de optie voor de desktop-app, bijvoorbeeld **Open met Word**.

## Aanpassen

Wil je een van de Online-opties toch weer tonen? Open `extensie/content.js` en haal die app uit deze regel:

```js
const APPS = ['word', 'excel', 'powerpoint'];
```

Bijvoorbeeld `const APPS = ['word'];` verbergt alleen nog Word Online. Breng daarna een nieuwe versie uit (zie hieronder).

## Een nieuwe versie uitbrengen

1. Pas de code aan in de map `extensie/`.
2. Draai in PowerShell vanuit de map van deze repository:

   ```powershell
   .\scripts\nieuwe-versie.ps1 -Versie 1.0.1
   ```

   Het script zet het nieuwe versienummer in `manifest.json`, pakt de extensie in met Edge, zet het `.crx`-bestand in `docs/` en werkt `docs/updates.xml` bij.
3. Werk `CHANGELOG.md` bij.
4. Zet de gewijzigde bestanden op GitHub. Edge controleert ongeveer elke vijf uur op updates en installeert de nieuwe versie dan vanzelf.

Voor het inpakken is de privésleutel (`.pem`) nodig. Die staat **niet** in deze repository en mag er ook nooit in komen. Zonder die sleutel kun je geen updates meer uitbrengen: Edge ziet een pakket met een andere sleutel als een andere extensie.

## Goed om te weten

- **Alleen de menuoptie verdwijnt.** Als Embrace een document bij een gewone klik op de bestandsnaam in Word Online opent, verandert de extensie dat niet.
- **Andere browsers.** De code werkt ook in Google Chrome, maar de uitrol via Intune is hier ingericht voor Edge.

## Bestanden

| Bestand | Doel |
|---|---|
| `extensie/manifest.json` | Beschrijving van de extensie voor Edge, met de update-URL |
| `extensie/content.js` | Het script dat de menuopties verbergt |
| `extensie/icons/` | Iconen voor de extensielijst |
| `docs/updates.xml` | Vertelt Edge welke versie de nieuwste is en waar die staat |
| `docs/*.crx` | De ingepakte, ondertekende extensie |
| `scripts/nieuwe-versie.ps1` | Pakt een nieuwe versie in en werkt `updates.xml` bij |
| `UITROL.md` | Instructies voor ICT (Intune) |
| `CHANGELOG.md` | Overzicht van wijzigingen |
