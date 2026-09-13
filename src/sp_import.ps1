# Naimportuje runs/build/import_data.json do listu na SharePointu.
# Idempotentni: polozka, jejiz Title uz v listu je, se preskoci.
param(
  [string]$SiteUrl = "https://ppf637.sharepoint.com/sites/procesnimapa",
  [string]$Data    = "runs/build/import_data.json",
  # Vyprazdni listy pred importem. Nutne, kdyz se zmenily hodnoty u polozek,
  # ktere uz v listu jsou - bezny beh je podle Title jen preskoci.
  [switch]$Clear
)

$ErrorActionPreference = "Stop"
if ($PSVersionTable.PSVersion.Major -lt 7) { throw "Vyzaduje PowerShell 7." }
Import-Module PnP.PowerShell

$secrets = "C:\Users\User\.m365\PPF637"
Connect-PnPOnline -Url $SiteUrl `
  -ClientId "86107f34-c138-47c5-8a76-e0ac9a71d422" `
  -Tenant "PPF637.onmicrosoft.com" `
  -CertificatePath (Join-Path $secrets "ClaudeCode-Deploy.pfx")

$tabulky = Get-Content $Data -Raw -Encoding UTF8 | ConvertFrom-Json

function Find-List($name) {
  Get-PnPList | Where-Object { $_.RootFolder.ServerRelativeUrl.Split('/')[-1] -eq $name } | Select-Object -First 1
}

$chyby = @()

foreach ($tab in $tabulky) {
  $list = Find-List $tab.list
  if (-not $list) { $chyby += "list $($tab.list) neexistuje"; continue }

  if ($Clear) {
    $stare = Get-PnPListItem -List $list.Id -PageSize 2000
    if ($stare.Count -gt 0) {
      $db = New-PnPBatch
      $stare | ForEach-Object { Remove-PnPListItem -List $list.Id -Identity $_.Id -Batch $db }
      Invoke-PnPBatch -Batch $db
      Write-Host ("{0,-22} smazano {1,4}" -f $tab.list, $stare.Count) -ForegroundColor Yellow
    }
  }

  $uz = @{}
  Get-PnPListItem -List $list.Id -PageSize 2000 -Fields "Title" | ForEach-Object {
    if ($_["Title"]) { $uz[$_["Title"]] = $true }
  }

  $novych = 0; $preskoceno = 0
  $batch = New-PnPBatch

  foreach ($radek in $tab.rows) {
    $values = @{}
    foreach ($p in $radek.PSObject.Properties) {
      if ($null -ne $p.Value -and $p.Value -ne "") { $values[$p.Name] = $p.Value }
    }

    if ($uz.ContainsKey($values["Title"])) { $preskoceno++; continue }

    Add-PnPListItem -List $list.Id -Values $values -Batch $batch | Out-Null
    $novych++
  }

  if ($novych -gt 0) {
    try { Invoke-PnPBatch -Batch $batch -Details }
    catch { $chyby += "$($tab.list): $($_.Exception.Message)" }
  }

  Write-Host ("{0,-22} novych {1,4}, preskoceno {2,4}" -f $tab.list, $novych, $preskoceno) -ForegroundColor Green
}

Write-Host ""
if ($chyby) {
  Write-Host "=== CHYBY ===" -ForegroundColor Red
  $chyby | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
}

Write-Host "=== STAV LISTU ===" -ForegroundColor Cyan
Get-PnPList | Where-Object { -not $_.Hidden -and $_.BaseTemplate -eq 100 } |
  Select-Object Title, ItemCount | Format-Table -AutoSize | Out-String
