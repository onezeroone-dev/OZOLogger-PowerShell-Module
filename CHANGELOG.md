# OZOLogger PowerShell Module Change Log

## Upgrading from version 1.1.0 or earlier
Version 1.2.0 and later are signed with a new code-signing certificate, `CN=Lievertz Andrew Hubert` (issued by Sectigo). Version 1.1.0 and earlier were signed with `CN=Andrew Lievertz` (issued by SSL.com); that certificate expired on 2025-11-16, but its signatures stay valid through their timestamps. Because the publisher changed, `Install-Module` and `Update-Module` refuse to replace an installed version 1.1.0 or earlier: the error says the new version "is not catalog signed" and suggests `-SkipPublisherCheck`. This is PowerShellGet's guard against another publisher taking over a module, and it applies to the module's dependencies in the same way.

To upgrade, either uninstall the older versions first:

```powershell
Uninstall-Module -Name OZOLogger -AllVersions
Install-Module -Name OZOLogger
```

Or check the new version's signature first, and then install it with the publisher check skipped:

```powershell
Save-Module -Name OZOLogger -RequiredVersion 1.2.0 -Path "$env:TEMP\OZOLogger-Check"
Get-ChildItem -Path "$env:TEMP\OZOLogger-Check\OZOLogger" -Filter '*.psm1' -Recurse | Get-AuthenticodeSignature | Format-List -Property Status, SignerCertificate
Install-Module -Name OZOLogger -RequiredVersion 1.2.0 -SkipPublisherCheck
```

Skip the check only when the `Status` is `Valid` and the signer is `CN=Lievertz Andrew Hubert`.

## Versions
|Date|Version|Comment|
|----|-------|-------|
|2026-Dec-07|1.2.0|Includes the unreleased 1.1.1 changes (the _Success_ level, the `Events` list and `Write-OZOProvider -WriteToConsole`). Version 1.1.1 was skipped: its GitHub release shipped a manifest that still said 1.1.0, so it never reached the PowerShell Gallery. `Write-OZOProvider` again names the calling script as the event source, and takes `-Message` then `-Level` by position, as in 1.1.0. When the _One Zero One_ provider isn't installed, both the class and `Write-OZOProvider` write PowerShell event 4100 with _Script output._ as the User Data, as 1.1.0's `Write-OZOProvider` did; the provider is checked once per import, and the install hint is given once, in the verbose stream only. Messages over 30,000 characters are truncated in the event (the console and `Events` keep the full message). A failure to write to either event log provider no longer stops the caller (it's reported in the verbose stream). `Events` entries are added before console output, and their `Level` is normalised (_Success_, _Information_, _Warning_ or _Error_). Declared Desktop and Core editions; added strict mode and Pester tests. Clarified licence notices: GPL-2.0-only (unchanged in substance from earlier versions, which named GPL version 2), and added a copyright line and a copy of the licence in the module folder.|
|2026-Aug-16|1.1.1|Revised the OZOLogger class to incorporate a _Success_ level; and revised `Write-OZOProvider` to use `New-OZOLogger`.|
|2025-Feb-15|1.1.0|Added `Write-OZOProvider`.|
|2024-Dec-15|1.0.2|Corrected how the running script name is determined.|
|2024-Dec-13|1.0.0|Initial release.|
