<#
  Angajat nou in 1 minut - creeaza conturile in Active Directory dintr-un fisier CSV
  Autor: Laposi Mihai Emil (realizat cu ajutorul Claude Code)

  Test (nu schimba nimic):   .\Angajare.ps1 -Test
  Pe bune:                   .\Angajare.ps1
#>
param([switch]$Test)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$folder  = $PSScriptRoot
$csv     = Join-Path $folder 'angajati.csv'
$jurnal  = Join-Path $folder 'Angajare.log'
$dosare  = 'C:\Dosare'
$domeniu = Get-ADDomain

# La prima rulare facem un exemplu de lista
if (-not (Test-Path $csv)) {
    @(
        'Prenume;Nume;Departament;Grup'
        'Ion;Marin;Contabilitate;Contabilitate_Facturi'
        'Maria;Stan;Vanzari;Vanzari_Echipa'
        'Andrei;Lupu;IT;IT_Echipa'
    ) | Set-Content $csv -Encoding UTF8
    Write-Host "Am creat lista de exemplu: $csv" -ForegroundColor Yellow
}

function Write-Jurnal($text) {
    Write-Host $text
    if (-not $Test) { Add-Content $jurnal "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $text" }
}

# Scoate diacriticele si spatiile: "Stefan Ionut" -> "stefanionut"
function Get-NumeSimplu($text) {
    $desfacut = $text.Normalize([Text.NormalizationForm]::FormD)
    ($desfacut -replace '\p{Mn}', '' -replace '[^a-zA-Z0-9]', '').ToLower()
}

# Parola temporara: 12 caractere, cu litere mari, mici, cifre si semne
function New-Parola {
    $seturi = 'ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnpqrstuvwxyz', '23456789', '!@#$%*?'
    $litere = foreach ($s in $seturi) { 1..3 | ForEach-Object { $s[(Get-Random -Maximum $s.Length)] } }
    -join ($litere | Get-Random -Count $litere.Count)
}

$raport = @()
foreach ($om in Import-Csv $csv -Delimiter ';') {
    $cont = "$(Get-NumeSimplu $om.Prenume).$(Get-NumeSimplu $om.Nume)"
    if ($cont.Length -gt 20) { $cont = $cont.Substring(0, 20) }

    if (Get-ADUser -Filter "SamAccountName -eq '$cont'") {
        Write-Jurnal "SARIT   $cont exista deja"
        continue
    }
    if ($Test) {
        Write-Jurnal "TEST    as crea $cont in $($om.Departament), grup $($om.Grup), dosar $dosare\$cont"
        continue
    }

    try {
        # 1. Departamentul (OU)
        $ou = Get-ADOrganizationalUnit -Filter "Name -eq '$($om.Departament)'" -SearchBase $domeniu.DistinguishedName -SearchScope OneLevel
        if (-not $ou) {
            $ou = New-ADOrganizationalUnit -Name $om.Departament -Path $domeniu.DistinguishedName -PassThru
            Write-Jurnal "OU      creat $($om.Departament)"
        }

        # 2. Grupul
        if (-not (Get-ADGroup -Filter "Name -eq '$($om.Grup)'")) {
            New-ADGroup -Name $om.Grup -GroupScope Global -Path $ou.DistinguishedName
            Write-Jurnal "GRUP    creat $($om.Grup)"
        }

        # 3. Contul, cu parola temporara schimbata obligatoriu la prima logare
        $parola = New-Parola
        New-ADUser -Name "$($om.Prenume) $($om.Nume)" -GivenName $om.Prenume -Surname $om.Nume `
            -SamAccountName $cont -UserPrincipalName "$cont@$($domeniu.DNSRoot)" -Path $ou.DistinguishedName `
            -Department $om.Departament -AccountPassword (ConvertTo-SecureString $parola -AsPlainText -Force) `
            -ChangePasswordAtLogon $true -Enabled $true
        Add-ADGroupMember -Identity $om.Grup -Members $cont

        # 4. Dosarul personal: doar omul, administratorii si sistemul
        $dosar = Join-Path $dosare $cont
        New-Item -ItemType Directory -Force -Path $dosar | Out-Null
        icacls $dosar /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' "$($domeniu.NetBIOSName)\${cont}:(OI)(CI)M" | Out-Null

        Write-Jurnal "CREAT   $cont ($($om.Departament), $($om.Grup))"
        $raport += [PSCustomObject]@{ Cont = $cont; Departament = $om.Departament; 'Parola temporara' = $parola }
    }
    catch {
        Write-Jurnal "EROARE  $cont : $($_.Exception.Message)"
    }
}

if ($raport) {
    Write-Host "`nParolele apar doar acum, nu se salveaza in jurnal:" -ForegroundColor Yellow
    $raport | Format-Table -AutoSize
}
