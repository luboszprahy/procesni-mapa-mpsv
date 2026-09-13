# Zalozi listy a knihovny podle src/schema.json. Idempotentni - lze pustit opakovane.
#
# Listy se identifikuji podle URL (/Lists/<name>), ne podle titulku: titulek se
# meni na zobrazovany nazev s diakritikou, URL uz zustava. Hledani podle titulku
# by pri opakovanem behu zalozilo duplikat.
param(
  [string]$SiteUrl = "https://ppf637.sharepoint.com/sites/procesnimapa",
  [string]$Schema  = "src/schema.json"
)

$ErrorActionPreference = "Stop"
if ($PSVersionTable.PSVersion.Major -lt 7) { throw "Vyzaduje PowerShell 7." }
Import-Module PnP.PowerShell

$secrets = "C:\Users\User\.m365\PPF637"
Connect-PnPOnline -Url $SiteUrl `
  -ClientId "86107f34-c138-47c5-8a76-e0ac9a71d422" `
  -Tenant "PPF637.onmicrosoft.com" `
  -CertificatePath (Join-Path $secrets "ClaudeCode-Deploy.pfx")

$s = Get-Content $Schema -Raw -Encoding UTF8 | ConvertFrom-Json

function Find-List($name) {
  Get-PnPList | Where-Object { $_.RootFolder.ServerRelativeUrl.Split('/')[-1] -eq $name } | Select-Object -First 1
}

function Ensure-List($name, $template) {
  $l = Find-List $name
  if ($l) { Write-Host "  $name uz existuje" -ForegroundColor DarkGray; return $l }

  New-PnPList -Title $name -Template $template -OnQuickLaunch | Out-Null

  for ($i = 0; $i -lt 20; $i++) {
    $l = Find-List $name
    if ($l) { break }
    Start-Sleep -Seconds 2
  }
  if (-not $l) { throw "List $name se nezpristupnil do 40 s." }

  Write-Host "  $name zalozen" -ForegroundColor Green
  return $l
}

foreach ($def in $s.lists) {
  Write-Host "LIST $($def.name)" -ForegroundColor Cyan
  $list = Ensure-List $def.name "GenericList"
  $id   = $list.Id

  foreach ($col in $def.columns) {
    $display = if ($col.display) { $col.display } else { $col.name }

    if ($col.name -eq "Title") {
      $v = @{ Title = $display }
      if ($col.indexed) { $v["Indexed"] = $true }
      Set-PnPField -List $id -Identity "Title" -Values $v | Out-Null
      Write-Host "    Title -> '$display'" -ForegroundColor DarkGray
      continue
    }

    if (Get-PnPField -List $id -Identity $col.name -ErrorAction SilentlyContinue) {
      Write-Host "    $($col.name) uz existuje" -ForegroundColor DarkGray
      continue
    }

    # zaklada se pod nazvem bez diakritiky, aby takovy byl i internal name
    if ($col.type -eq "Choice") {
      Add-PnPField -List $id -DisplayName $col.name -InternalName $col.name `
        -Type Choice -Choices $col.choices -AddToDefaultView | Out-Null
    } else {
      Add-PnPField -List $id -DisplayName $col.name -InternalName $col.name `
        -Type $col.type -AddToDefaultView | Out-Null
    }

    $v = @{ Title = $display }
    if ($col.required) { $v["Required"]  = $true }
    if ($col.maxlen -and $col.type -eq "Text") { $v["MaxLength"] = [int]$col.maxlen }
    if ($col.indexed)  { $v["Indexed"]   = $true }
    Set-PnPField -List $id -Identity $col.name -Values $v | Out-Null

    Write-Host "    $($col.name) ($($col.type)) -> '$display'" -ForegroundColor Green
  }

  # titulek listu az nakonec - od ted uz Find-List hleda podle URL
  if ($def.display -and $def.display -ne $def.name) {
    Set-PnPList -Identity $id -Title $def.display | Out-Null
    Write-Host "    [list] -> '$($def.display)'" -ForegroundColor DarkGray
  }
}

foreach ($lib in $s.libraries) {
  Write-Host "KNIHOVNA $($lib.name)" -ForegroundColor Cyan
  $l = Ensure-List $lib.name "DocumentLibrary"
  if ($lib.display -and $lib.display -ne $lib.name) {
    Set-PnPList -Identity $l.Id -Title $lib.display | Out-Null
  }
}

Write-Host ""
Write-Host "=== HOTOVO ===" -ForegroundColor Green
Get-PnPList | Where-Object { -not $_.Hidden } |
  Select-Object Title, @{n='Url';e={$_.RootFolder.ServerRelativeUrl.Split('/')[-1]}}, ItemCount |
  Format-Table -AutoSize | Out-String
