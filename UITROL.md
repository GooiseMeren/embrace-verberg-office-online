# Uitrol via Intune (voor ICT)

De extensie wordt niet via de Edge Add-ons store verspreid, maar staat zelf gehost op GitHub Pages. Edge installeert hem via een beleid en haalt updates daarna automatisch op.

## Gegevens

| Onderdeel | Waarde |
|---|---|
| Extensie-ID | `eophoomipfjkgihjooiigjhkacdnblnd` |
| Update-URL | `https://gooisemeren.github.io/embrace-verberg-office-online/updates.xml` |
| Waarde voor het beleid | `eophoomipfjkgihjooiigjhkacdnblnd;https://gooisemeren.github.io/embrace-verberg-office-online/updates.xml` |

## Beleid instellen in Intune

1. Ga in het Intune-beheercentrum naar **Apparaten → Configuratie → Maken → Nieuw beleid**.
2. Kies **Windows 10 en hoger** en als profieltype **Instellingencatalogus**.
3. Zoek bij **Instellingen toevoegen** op `Control which extensions are installed silently` (categorie **Microsoft Edge → Extensions**). De beleidsnaam is `ExtensionInstallForcelist`.
4. Zet de instelling aan en voeg deze regel toe:

   ```
   eophoomipfjkgihjooiigjhkacdnblnd;https://gooisemeren.github.io/embrace-verberg-office-online/updates.xml
   ```

5. Wijs het beleid eerst toe aan een pilotgroep. Werkt het goed, wijs het dan toe aan alle medewerkers.

Zonder Intune kan hetzelfde via een groepsbeleid: **Computerconfiguratie → Beheersjablonen → Microsoft Edge → Extensies → Bepalen welke extensies op de achtergrond worden geïnstalleerd**.

## Voorwaarden

- **Beheerde apparaten.** Edge installeert een extensie van buiten de store alleen via beleid op apparaten die in Intune of het domein zijn opgenomen.
- **Netwerk.** Edge moet `https://gooisemeren.github.io` kunnen bereiken. Controleer dat de proxy of firewall dit niet blokkeert.
- **Geblokkeerde extensies.** Een extensie op de forcelist wordt ook geïnstalleerd als andere extensies via `ExtensionInstallBlocklist` geblokkeerd zijn.

## Controleren op een pilot-pc

1. Open `edge://policy` en klik op **Beleid opnieuw laden**. `ExtensionInstallForcelist` moet daar met de regel hierboven staan.
2. Open `edge://extensions`. De extensie **Embrace: verberg Office Online-opties** staat in de lijst met de melding dat je organisatie hem heeft geïnstalleerd. Gebruikers kunnen hem niet uitzetten of verwijderen.
3. Open in het intranet een documentmap en klik bij een bestand op **Openen**: de Online-opties ontbreken.

Komt de extensie niet binnen, kijk dan in `edge://policy` of het beleid fouten toont, en open de update-URL in de browser. Die moet een kort XML-bestand tonen.

## Updates en verwijderen

- **Updates** gaan automatisch. Edge controleert ongeveer elke vijf uur of er in `updates.xml` een nieuwere versie staat.
- **Verwijderen** gaat door de regel uit het beleid te halen. Edge verwijdert de extensie dan bij de volgende beleidsverversing.

## Beveiliging in het kort

- De extensie draait alleen op `https://intra.gooisemeren.nl/*` en vraagt geen andere rechten.
- Hij doet geen netwerkverzoeken en slaat niets op. Hij verbergt alleen menu-items in de pagina.
- De broncode staat openbaar in deze repository (`extensie/content.js`, ongeveer 100 regels).
- Het pakket is ondertekend met een privésleutel die buiten de repository wordt bewaard. Alleen wie die sleutel heeft, kan een update uitbrengen die Edge accepteert.
