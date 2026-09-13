# Nahraje HTML mapu do Site Assets a zpristupni ji z webu.
#
# Mapa se NEVKLADA pres Embed web part: SharePoint vykresli iframe jen z domen,
# ktere jsou v Admin centru v seznamu povolenych zdroju vkladani, a vlastni
# tenant tam neni. Webpart pak zobrazi prazdnou plochu bez chyby v konzoli.
# Misto toho vede na mapu odkaz z navigace a z dlazdice na strance - mapa se
# otevre na celou sirku, coz je pro 250 dilcich procesu stejne citelnejsi.
param(
  [string]$SiteUrl = "https://ppf637.sharepoint.com/sites/procesnimapa",
  [string]$Mapa    = "viz/mapa_dev_anonym.html",
  [string]$Stranka = "ProcesniMapa.aspx"
)

$ErrorActionPreference = "Stop"
if ($PSVersionTable.PSVersion.Major -lt 7) { throw "Vyzaduje PowerShell 7." }
Import-Module PnP.PowerShell

$secrets = "C:\Users\User\.m365\PPF637"
$cid     = "86107f34-c138-47c5-8a76-e0ac9a71d422"
$pfx     = Join-Path $secrets "ClaudeCode-Deploy.pfx"

Connect-PnPOnline -Url $SiteUrl -ClientId $cid `
  -Tenant "PPF637.onmicrosoft.com" -CertificatePath $pfx

$web    = Get-PnPWeb
$folder = "$($web.ServerRelativeUrl)/SiteAssets"

# SiteAssets se na novem webu zaklada az prvnim pouzitim. Dokud neexistuje,
# hlasi Add-PnPFile "Pristup byl odepren" - vypada to jako chybejici
# opravneni, ale je to chybejici knihovna.
if (-not (Get-PnPList | Where-Object { $_.RootFolder.ServerRelativeUrl -eq $folder })) {
  New-PnPList -Title "Site Assets" -Template DocumentLibrary -Url "SiteAssets" | Out-Null
  for ($i = 0; $i -lt 15; $i++) {
    if (Get-PnPList | Where-Object { $_.RootFolder.ServerRelativeUrl -eq $folder }) { break }
    Start-Sleep -Seconds 2
  }
  Write-Host "SiteAssets zalozena." -ForegroundColor Green
}

Add-PnPFile -Path $Mapa -Folder $folder | Out-Null
$mapaUrl = "https://ppf637.sharepoint.com$folder/$(Split-Path $Mapa -Leaf)"
Write-Host "Mapa nahrana: $mapaUrl" -ForegroundColor Green

# --- rozcestnik ---
$page = Get-PnPPage -Identity $Stranka -ErrorAction SilentlyContinue
if (-not $page) {
  Add-PnPPage -Name $Stranka -Title "Procesní mapa" -LayoutType Article | Out-Null
}

# prazdny Embed webpart z drivejska by na strance nechal bilou diru
Get-PnPPage -Identity $Stranka | ForEach-Object {
  $_.Controls | Where-Object { $_.Title -eq "Embed" } | ForEach-Object {
    Remove-PnPPageComponent -Page $Stranka -InstanceId $_.InstanceId -Force
    Write-Host "odstranen prazdny Embed webpart" -ForegroundColor Yellow
  }
}

Add-PnPPageTextPart -Page $Stranka -Text @"
<h2>Procesní mapa MPSV</h2>
<p>Interaktivní mapa agend, procesů, dílčích procesů a aktivit.
Otevře se v novém okně na celou šířku.</p>
<p><a href="$mapaUrl">Otevřít procesní mapu</a></p>
<p>Data jsou v seznamech tohoto webu: Agendy, Procesy, Dílčí procesy,
Aktivity, Vazba aktivita–dílčí proces, Útvary.</p>
"@ | Out-Null

Set-PnPPage -Identity $Stranka -Publish | Out-Null

# --- odkaz v navigaci ---
$nav = Get-PnPNavigationNode -Location TopNavigationBar
if (-not ($nav | Where-Object { $_.Title -eq "Mapa" })) {
  Add-PnPNavigationNode -Location TopNavigationBar -Title "Mapa" -Url $mapaUrl | Out-Null
  Write-Host "odkaz 'Mapa' pridan do navigace" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== HOTOVO ===" -ForegroundColor Green
Write-Host "Web:     $SiteUrl"
Write-Host "Mapa:    $mapaUrl"
Write-Host "Stranka: $SiteUrl/SitePages/$Stranka"
