<#
.SYNOPSIS
    Pakt de extensie in als .crx en werkt docs\updates.xml bij.

.DESCRIPTION
    - Zet (optioneel) een nieuw versienummer in extensie\manifest.json.
    - Pakt de map extensie\ in met Microsoft Edge. Bestaat de sleutel nog niet,
      dan maakt Edge er een en wordt die buiten de repository bewaard.
    - Zet het .crx-bestand in docs\ en schrijft docs\updates.xml met het
      extensie-ID, de versie en de downloadlink.

    Werkt ook in PowerShell met beperkte taalmodus (alleen cmdlets en Edge).

.EXAMPLE
    .\scripts\nieuwe-versie.ps1                 # huidige versie uit manifest inpakken
    .\scripts\nieuwe-versie.ps1 -Versie 1.0.1   # versie ophogen en inpakken
#>
param(
    [string]$Versie,
    [string]$Sleutel
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$naam = 'embrace-verberg-office-online'
$extensieMap = Join-Path $repo 'extensie'
$manifestPad = Join-Path $extensieMap 'manifest.json'
$docs = Join-Path $repo 'docs'
if (-not $Sleutel) {
    $Sleutel = Join-Path (Split-Path -Parent $repo) "sleutel-niet-delen\$naam.pem"
}

# 1. Versie in manifest zetten
$manifestTekst = Get-Content -LiteralPath $manifestPad -Raw
if ($Versie) {
    if ($Versie -notmatch '^\d+\.\d+\.\d+$') { throw "Versie moet de vorm 1.2.3 hebben, niet '$Versie'." }
    if ($manifestTekst -match '[^\x00-\x7F]') {
        throw 'manifest.json bevat speciale tekens. Pas het versienummer daarin met de hand aan en draai het script zonder -Versie.'
    }
    $manifestTekst = $manifestTekst -replace '"version"\s*:\s*"[^"]*"', ('"version": "' + $Versie + '"')
    # ASCII zonder BOM: Edge weigert een manifest met BOM.
    Set-Content -LiteralPath $manifestPad -Value $manifestTekst -Encoding Ascii -NoNewline
}
$manifest = $manifestTekst | ConvertFrom-Json
$versieNu = $manifest.version
$updateUrl = $manifest.update_url
if (-not $updateUrl) { throw 'In manifest.json ontbreekt update_url.' }

# 2. Edge zoeken
$edge = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) niet gevonden.' }

# 3. Inpakken. Een apart profiel zorgt dat een geopend Edge-venster niet in de weg zit.
$uitvoerCrx = Join-Path $repo 'extensie.crx'
$uitvoerPem = Join-Path $repo 'extensie.pem'
if (Test-Path -LiteralPath $uitvoerCrx) { Remove-Item -LiteralPath $uitvoerCrx }
$profiel = Join-Path $env:TEMP "edge-inpakken-$naam"

$argumenten = "--pack-extension=`"$extensieMap`" --no-message-box --no-first-run --user-data-dir=`"$profiel`""
$nieuweSleutel = -not (Test-Path -LiteralPath $Sleutel)
if (-not $nieuweSleutel) { $argumenten += " --pack-extension-key=`"$Sleutel`"" }

$proces = Start-Process -FilePath $edge -ArgumentList $argumenten -PassThru
Wait-Process -Id $proces.Id -Timeout 120 -ErrorAction SilentlyContinue
for ($i = 0; $i -lt 30 -and -not (Test-Path -LiteralPath $uitvoerCrx); $i++) { Start-Sleep -Milliseconds 500 }
if (-not (Test-Path -LiteralPath $uitvoerCrx)) { throw 'Edge heeft geen .crx gemaakt. Is de map extensie\ in orde?' }

if ($nieuweSleutel) {
    if (-not (Test-Path -LiteralPath $uitvoerPem)) { throw 'Edge heeft geen sleutel (.pem) gemaakt.' }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Sleutel) | Out-Null
    Move-Item -LiteralPath $uitvoerPem -Destination $Sleutel
    Write-Host "Nieuwe sleutel bewaard in: $Sleutel" -ForegroundColor Yellow
    Write-Host 'Maak hiervan een veilige reservekopie. Zonder deze sleutel kun je geen updates meer uitbrengen.' -ForegroundColor Yellow
}

$crxNaam = "$naam-$versieNu.crx"
$crxPad = Join-Path $docs $crxNaam
Move-Item -LiteralPath $uitvoerCrx -Destination $crxPad -Force

# 4. Extensie-ID uit de CRX3-header lezen (veld signed_header_data -> crx_id)
$b = Get-Content -LiteralPath $crxPad -Encoding Byte -ReadCount 0
if ($b[0] -ne 0x43 -or $b[1] -ne 0x72 -or $b[2] -ne 0x32 -or $b[3] -ne 0x34) { throw 'Geen geldig .crx-bestand.' }
$headerLengte = $b[8] + $b[9] * 256 + $b[10] * 65536 + $b[11] * 16777216
$pos = 12
$eind = 12 + $headerLengte
$idBytes = $null

function Read-Varint {
    $waarde = 0; $factor = 1
    do {
        $x = $b[$script:pos]; $script:pos++
        $waarde += ($x -band 0x7F) * $factor
        $factor *= 128
    } while ($x -band 0x80)
    return $waarde
}

while ($pos -lt $eind) {
    $tag = Read-Varint
    $veld = $tag -shr 3
    $soort = $tag -band 7
    if ($soort -ne 2) { throw "Onverwachte opbouw van de .crx-header (veld $veld)." }
    $lengte = Read-Varint
    if ($veld -eq 10000) {
        # SignedData { bytes crx_id = 1; }  ->  0x0A 0x10 + 16 bytes
        if ($b[$pos] -ne 0x0A -or $b[$pos + 1] -ne 0x10) { throw 'Onverwachte opbouw van signed_header_data.' }
        $idBytes = $b[($pos + 2)..($pos + 17)]
    }
    $pos += $lengte
}
if (-not $idBytes) { throw 'Extensie-ID niet gevonden in de .crx.' }
$alfabet = 'abcdefghijklmnop'
$id = -join ($idBytes | ForEach-Object { $alfabet[($_ -shr 4)]; $alfabet[($_ -band 15)] })

# 5. updates.xml schrijven
$basis = $updateUrl -replace '[^/]+$', ''
$xml = @"
<?xml version='1.0' encoding='UTF-8'?>
<gupdate xmlns='http://www.google.com/update2/response' protocol='2.0'>
  <app appid='$id'>
    <updatecheck codebase='$basis$crxNaam' version='$versieNu' />
  </app>
</gupdate>
"@
Set-Content -LiteralPath (Join-Path $docs 'updates.xml') -Value $xml -Encoding Ascii

Write-Host ''
Write-Host "Klaar: versie $versieNu" -ForegroundColor Green
Write-Host "  Extensie-ID : $id"
Write-Host "  Pakket      : docs\$crxNaam"
Write-Host "  Updatebestand: docs\updates.xml"
Write-Host "  Intune-waarde: $id;$updateUrl"
Write-Host ''
Write-Host 'Nog doen: CHANGELOG.md bijwerken en de gewijzigde bestanden naar GitHub zetten.'
