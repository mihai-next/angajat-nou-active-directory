# Angajat nou în 1 minut

Două scripturi PowerShell pentru conturile dintr-un domeniu Active Directory.

| Script | Ce face |
|---|---|
| `Angajare.ps1` | Citește lista `angajati.csv` și creează departamentul (OU), grupul, contul cu parolă temporară și dosarul personal |
| `Plecare.ps1` | Dezactivează contul, îl scoate din grupuri, ia accesul la dosar și îl mută în `Plecati`. Nu șterge nimic |

## Cum se rulează

Pe un controller de domeniu, în PowerShell ca administrator. Întâi modul de test, care nu schimbă nimic:

```powershell
.\Angajare.ps1 -Test
.\Angajare.ps1
.\Plecare.ps1 -Cont maria.stan -Test
.\Plecare.ps1 -Cont maria.stan
```

Dacă `angajati.csv` lipsește, `Angajare.ps1` creează o listă de exemplu.

## Cum am lucrat

Am scris scripturile cu ajutorul AI (Claude Code). Le-am rulat eu pe serverul meu de laborator (Windows Server 2022, domeniu de test), întâi în mod de test, apoi pe bune, și am verificat rezultatul în Active Directory. Numele din exemple sunt inventate.

**Laposi Mihai-Emil** · [mihaitech.ro](https://mihaitech.ro/conturi-active-directory-powershell.html)
