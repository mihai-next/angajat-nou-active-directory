<#
  Plecarea unui angajat - dezactiveaza contul si ii ia accesul, fara sa stearga nimic
  Autor: Laposi Mihai Emil (realizat cu ajutorul Claude Code)

  Test (nu schimba nimic):   .\Plecare.ps1 -Cont maria.stan -Test
  Pe bune:                   .\Plecare.ps1 -Cont maria.stan
#>
param(
    [Parameter(Mandatory)][string]$Cont,
    [switch]$Test
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$jurnal  = Join-Path $PSScriptRoot 'Angajare.log'
$dosar   = "C:\Dosare\$Cont"
$domeniu = Get-ADDomain

function Write-Jurnal($text) {
    Write-Host $text
    if (-not $Test) { Add-Content $jurnal "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $text" }
}

$om = Get-ADUser -Filter "SamAccountName -eq '$Cont'"
if (-not $om) { Write-Host "Nu exista contul $Cont" -ForegroundColor Red; return }

# Toate grupurile, in afara de cel de baza (Domain Users)
$grupuri = @(Get-ADPrincipalGroupMembership $om | Where-Object { $_.Name -ne 'Domain Users' })
$lista   = ($grupuri.Name -join ', ')

if ($Test) {
    Write-Jurnal "TEST    as dezactiva $Cont"
    Write-Jurnal "TEST    l-as scoate din: $lista"
    Write-Jurnal "TEST    l-as muta in departamentul Plecati si i-as lua accesul la $dosar"
    return
}

# 1. Contul nu mai poate fi folosit
Disable-ADAccount -Identity $om
Write-Jurnal "OPRIT   $Cont"

# 2. Scos din grupuri (raman notate in jurnal, ca sa se poata reface)
foreach ($g in $grupuri) {
    Remove-ADGroupMember -Identity $g -Members $om -Confirm:$false
    Write-Jurnal "SCOS    $Cont din $($g.Name)"
}

# 3. Dosarul ramane, dar doar administratorii mai intra
if (Test-Path $dosar) {
    icacls $dosar /remove "$($domeniu.NetBIOSName)\$Cont" | Out-Null
    Write-Jurnal "DOSAR   pastrat $dosar, fara acces pentru $Cont"
}

# 4. Mutat in departamentul Plecati, cu data
$ou = Get-ADOrganizationalUnit -Filter "Name -eq 'Plecati'" -SearchBase $domeniu.DistinguishedName -SearchScope OneLevel
if (-not $ou) { $ou = New-ADOrganizationalUnit -Name 'Plecati' -Path $domeniu.DistinguishedName -PassThru }
Set-ADUser -Identity $om -Description "Plecat la $(Get-Date -Format 'yyyy-MM-dd'), a fost in: $lista"
Move-ADObject -Identity $om.DistinguishedName -TargetPath $ou.DistinguishedName
Write-Jurnal "MUTAT   $Cont in Plecati"
