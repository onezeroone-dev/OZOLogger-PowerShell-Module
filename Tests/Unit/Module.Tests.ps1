BeforeAll {
    # Load the module under test and read the manifest
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOLoggerUnderTest.ps1")
    # Fail closed: every call to New-WinEvent in this file reaches a mock, never the real event log
    Mock -ModuleName OZOLogger New-WinEvent { }
    $script:Manifest = Import-PowerShellDataFile -LiteralPath $OZOTestPsd1Path
    $script:RepoRoot = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..")).ProviderPath
    $script:ChangelogPath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\CHANGELOG.md")).ProviderPath
    # Get the OZOLogger class from an instance, because the type isn't visible outside the module by name
    $script:LoggerType = (New-OZOLogger).GetType()
}

Describe "Module files" {
    It "parses the .psm1 without errors" {
        $Tokens = $null
        $ParseErrors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($OZOTestPsm1Path, [ref]$Tokens, [ref]$ParseErrors)
        $ParseErrors | Should -BeNullOrEmpty
    }
    It "has a manifest that Test-ModuleManifest accepts" {
        { Test-ModuleManifest -Path $OZOTestPsd1Path -ErrorAction Stop } | Should -Not -Throw
    }
    It "keeps the .psd1 encoded as UTF-8 with a byte order mark (D4)" {
        $Bytes = [System.IO.File]::ReadAllBytes($OZOTestPsd1Path)
        $Bytes[0] | Should -Be 0xEF
        $Bytes[1] | Should -Be 0xBB
        $Bytes[2] | Should -Be 0xBF
        @($Bytes | Where-Object { $_ -eq 0 }).Count | Should -Be 0
    }
    It "keeps the .psd1 and .psm1 content ASCII after any byte order mark" {
        ForEach ($Path in @($OZOTestPsd1Path, $OZOTestPsm1Path)) {
            $Bytes = [System.IO.File]::ReadAllBytes($Path)
            $Start = 0
            If ($Bytes.Count -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) { $Start = 3 }
            @($Bytes[$Start..($Bytes.Count - 1)] | Where-Object { $_ -gt 127 }).Count | Should -Be 0 -Because $Path
        }
    }
    It "has no trailing whitespace in the .psm1" {
        @(Get-Content -LiteralPath $OZOTestPsm1Path | Where-Object { $_ -match '[ \t]+$' }).Count | Should -Be 0
    }
    It "sets strict mode in the .psm1" {
        (Get-Content -LiteralPath $OZOTestPsm1Path -Raw) | Should -Match '(?m)^Set-StrictMode -Version Latest\r?$'
    }
    It "carries the GPL-3.0-only notice and SPDX identifier at the top of the .psm1" {
        $Head = @(Get-Content -LiteralPath $OZOTestPsm1Path -TotalCount 6)
        $Head[0] | Should -Match '^# Copyright \(C\) 2024-\d{4} Andy Lievertz$'
        ($Head -join "`n") | Should -Match 'version 3 only \(GPL-3\.0-only\)'
        ($Head -join "`n") | Should -Match 'sections 15 and 16'
        $Head[4] | Should -BeExactly '# https://www.gnu.org/licenses/gpl-3.0.html'
        $Head[5] | Should -BeExactly '# SPDX-License-Identifier: GPL-3.0-only'
    }
    It "ships the unmodified GPL version 3 text as <_>" -ForEach @("LICENSE", "OZOLogger\LICENSE") {
        # SHA-256 of https://www.gnu.org/licenses/gpl-3.0.txt, which has LF line endings; Git checks LICENSE out with CRLF
        $Text = [System.IO.File]::ReadAllText((Join-Path -Path $script:RepoRoot -ChildPath $_)) -replace "`r`n", "`n"
        $Sha256 = [System.Security.Cryptography.SHA256]::Create()
        Try {
            $Hash = [System.BitConverter]::ToString($Sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Text))) -replace "-", ""
        } Finally {
            $Sha256.Dispose()
        }
        $Hash | Should -Be "3972DC9744F6499F0F9B2DBF76696F2AE7AD8AF9B23DDE66D6AF86C9DFB36986"
    }
    It "ships a copy of the repository LICENSE in the module folder" {
        $ModuleLicense = Join-Path -Path (Split-Path -Path $OZOTestPsd1Path -Parent) -ChildPath "LICENSE"
        $RootLicense = Join-Path -Path $PSScriptRoot -ChildPath "..\..\LICENSE"
        Test-Path -LiteralPath $ModuleLicense -PathType Leaf | Should -BeTrue
        (Get-FileHash -LiteralPath $ModuleLicense).Hash | Should -Be (Get-FileHash -LiteralPath $RootLicense).Hash
    }
    It "loads the repository copy, not an installed one" {
        (Get-Module -Name OZOLogger).Path | Should -Be $OZOTestPsm1Path
    }
}

Describe "Module manifest" {
    It "uses OZOLogger.psm1 as the root module" {
        $script:Manifest.RootModule | Should -Be "OZOLogger.psm1"
    }
    It "still supports Windows PowerShell 5.1" {
        $script:Manifest.PowerShellVersion | Should -Be "5.1"
    }
    It "declares both Windows PowerShell (Desktop) and PowerShell 7 (Core)" {
        $script:Manifest.CompatiblePSEditions | Should -Contain "Desktop"
        $script:Manifest.CompatiblePSEditions | Should -Contain "Core"
    }
    It "tags the module as Windows-only" {
        $script:Manifest.PrivateData.PSData.Tags | Should -Contain "Windows"
    }
    It "states the copyright holder and GPL-3.0-only" {
        $script:Manifest.Copyright | Should -Match '^Copyright \(C\) 2024-\d{4} Andy Lievertz\. Licensed under the GNU General Public License, version 3 only \(GPL-3\.0-only\)\.$'
        $script:Manifest.PrivateData.PSData.LicenseUri | Should -BeExactly 'https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/blob/main/LICENSE'
    }
    It "has an explicit FunctionsToExport list with no wildcards" {
        @($script:Manifest.FunctionsToExport).Count | Should -BeGreaterThan 0
        $script:Manifest.FunctionsToExport | Should -Not -Contain "*"
    }
    It "never uses version 1.1.1, which the GitHub release of that name shipped without (D2)" {
        $script:Manifest.ModuleVersion | Should -Not -Be "1.1.1"
    }
    It "has the same version as the newest CHANGELOG entry (F5)" {
        $Versions = @(Get-Content -LiteralPath $script:ChangelogPath | Where-Object { $_ -match '^\|[^|]+\|(\d+\.\d+\.\d+)\|' } | ForEach-Object { [Version]$Matches[1] })
        $Versions.Count | Should -BeGreaterThan 0
        [Version]$script:Manifest.ModuleVersion | Should -Be ($Versions | Sort-Object -Descending | Select-Object -First 1)
    }
}

Describe "Licence in the documentation" {
    It "states the GPL-3.0-only licence, with a link to it, in the README" {
        $Readme = Get-Content -LiteralPath (Join-Path -Path $script:RepoRoot -ChildPath "README.md") -Raw
        $Readme | Should -Match 'version 3 only \(GPL-3\.0-only\)\]\(LICENSE\)'
        $Readme | Should -Match 'sections 15 and 16'
    }
    It "says in the README that 1.2.2 is the first release under version 3, and that earlier ones keep version 2" {
        $Readme = Get-Content -LiteralPath (Join-Path -Path $script:RepoRoot -ChildPath "README.md") -Raw
        $Readme | Should -Match 'Version 1\.2\.2 is the first release under version 3; versions 1\.2\.1 and earlier were released under version 2 of the licence'
    }
    It "records the licence change in the CHANGELOG entry for 1.2.2" {
        $Row = @(Get-Content -LiteralPath $script:ChangelogPath | Where-Object { $_ -match '^\|[^|]+\|1\.2\.2\|' })
        $Row.Count | Should -Be 1
        $Row[0] | Should -Match 'version 3 only \(GPL-3\.0-only\)'
        $Row[0] | Should -Match '1\.2\.1 and earlier remain GPL-2\.0-only'
    }
    It "no longer names GPL-2.0-only as the licence in any shipped file" {
        # Every file a release carries, except both LICENSE copies (checked by hash above) and the CHANGELOG (its rows are history)
        $Files = @(Get-ChildItem -LiteralPath $script:RepoRoot -File | Where-Object { $_.Extension -in @(".md", ".ps1", ".psd1") -and $_.Name -ne "CHANGELOG.md" })
        $Files += @(Get-ChildItem -LiteralPath (Join-Path -Path $script:RepoRoot -ChildPath "OZOLogger") -File | Where-Object { $_.Name -ne "LICENSE" })
        $Files += @(Get-ChildItem -LiteralPath (Join-Path -Path $script:RepoRoot -ChildPath "Documentation") -File -Recurse)
        # Guard against a search that found nothing to read
        $Files.Count | Should -BeGreaterThan 8
        ForEach ($File in $Files) {
            $Text = Get-Content -LiteralPath $File.FullName -Raw
            $Text | Should -Not -Match 'GPL-2|version 2 only|old-licenses|sections 11 and 12' -Because $File.FullName
        }
    }
}

Describe "Public API (backwards compatibility guard)" {
    It "exports exactly New-OZOLogger and Write-OZOProvider" {
        @((Get-Module -Name OZOLogger).ExportedFunctions.Keys | Sort-Object) | Should -Be @("New-OZOLogger", "Write-OZOProvider")
        @($script:Manifest.FunctionsToExport | Sort-Object) | Should -Be @("New-OZOLogger", "Write-OZOProvider")
    }
    It "exports no cmdlets, aliases or variables beyond those" {
        @((Get-Module -Name OZOLogger).ExportedAliases.Keys).Count | Should -Be 0
        @((Get-Module -Name OZOLogger).ExportedVariables.Keys).Count | Should -Be 0
    }
    It "keeps Write-OZOProvider parameter <Name> as <Type>" -ForEach @(
        @{ Name = "Message"; Type = "System.String" }
        @{ Name = "Level"; Type = "System.String" }
        @{ Name = "WriteToConsole"; Type = "System.Management.Automation.SwitchParameter" }
    ) {
        $Parameter = (Get-Command -Name Write-OZOProvider).Parameters[$Name]
        $Parameter | Should -Not -BeNullOrEmpty
        $Parameter.ParameterType.FullName | Should -Be $Type
    }
    It "keeps Information as the default for Write-OZOProvider -Level" {
        $Ast = (Get-Command -Name Write-OZOProvider).ScriptBlock.Ast
        $LevelParameter = $Ast.Body.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq "Level" }
        $LevelParameter.DefaultValue.Value | Should -Be "Information"
    }
    It "keeps the OZOLogger class property <Name> as <Type>" -ForEach @(
        @{ Name = "writeOutput"; Type = [Boolean] }
        @{ Name = "Events"; Type = [System.Collections.Generic.List[PSCustomObject]] }
        @{ Name = "scriptName"; Type = [String] }
    ) {
        $Property = $script:LoggerType.GetProperty($Name)
        $Property | Should -Not -BeNullOrEmpty
        $Property.PropertyType | Should -Be $Type
    }
    It "keeps the OZOLogger method <Name> with <Count> string parameter(s), returning void" -ForEach @(
        @{ Name = "Write"; Count = 2 }
        @{ Name = "SetConsoleOutput"; Count = 1 }
    ) {
        $Method = $script:LoggerType.GetMethod($Name)
        $Method | Should -Not -BeNullOrEmpty
        $Method.ReturnType | Should -Be ([Void])
        @($Method.GetParameters()).Count | Should -Be $Count
        @($Method.GetParameters() | Where-Object { $_.ParameterType -ne [String] }).Count | Should -Be 0
    }
    It "keeps a one-argument constructor for the OZOLogger class" {
        @($script:LoggerType.GetConstructors() | Where-Object { @($_.GetParameters()).Count -eq 1 }).Count | Should -Be 1
    }
}
