# Zalozi SharePoint web pro procesni mapu v tenantu PPF637. Idempotentni.
param(
  [string]$SiteUrl = "https://ppf637.sharepoint.com/sites/procesnimapa",
  [string]$Title   = "Procesni mapa MPSV",
  [string]$Owner   = "LubosFelcman@PPF637.onmicrosoft.com"
)

$ErrorActionPreference = "Stop"
if ($PSVersionTable.PSVersion.Major -lt 7) { throw "Vyzaduje PowerShell 7." }
Import-Module PnP.PowerShell

$secrets = "C:\Users\User\.m365\PPF637"
Connect-PnPOnline -Url "https://ppf637-admin.sharepoint.com" `
  -ClientId "86107f34-c138-47c5-8a76-e0ac9a71d422" `
  -Tenant "PPF637.onmicrosoft.com" `
  -CertificatePath (Join-Path $secrets "ClaudeCode-Deploy.pfx")

$existing = Get-PnPTenantSite -Identity $SiteUrl -ErrorAction SilentlyContinue
if ($existing) {
  Write-Host "Web uz existuje: $SiteUrl" -ForegroundColor Yellow
} else {
  Write-Host "Zakladam web $SiteUrl ..." -ForegroundColor Cyan
  New-PnPSite -Type CommunicationSite -Url $SiteUrl -Title $Title -Owner $Owner -Lcid 1029 -Wait | Out-Null
  Write-Host "Web zalozen." -ForegroundColor Green
}

Connect-PnPOnline -Url $SiteUrl `
  -ClientId "86107f34-c138-47c5-8a76-e0ac9a71d422" `
  -Tenant "PPF637.onmicrosoft.com" `
  -CertificatePath (Join-Path $secrets "ClaudeCode-Deploy.pfx")
$w = Get-PnPWeb
Write-Host "OK: $($w.Title) - $($w.Url)"
