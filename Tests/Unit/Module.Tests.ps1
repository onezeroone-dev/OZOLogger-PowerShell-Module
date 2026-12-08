BeforeAll {
    # Load the module under test and read the manifest
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOLoggerUnderTest.ps1")
    # Fail closed: every call to New-WinEvent in this file reaches a mock, never the real event log
    Mock -ModuleName OZOLogger New-WinEvent { }
    $script:Manifest = Import-PowerShellDataFile -LiteralPath $OZOTestPsd1Path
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
    It "carries the GPL-2.0-only notice and SPDX identifier at the top of the .psm1" {
        $Head = @(Get-Content -LiteralPath $OZOTestPsm1Path -TotalCount 6)
        $Head[0] | Should -Match '^# Copyright \(C\) 2024-\d{4} Andy Lievertz$'
        ($Head -join "`n") | Should -Match 'version 2 only \(GPL-2\.0-only\)'
        $Head[5] | Should -BeExactly '# SPDX-License-Identifier: GPL-2.0-only'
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
    It "states the copyright holder and GPL-2.0-only" {
        $script:Manifest.Copyright | Should -Match '^Copyright \(C\) 2024-\d{4} Andy Lievertz\.'
        $script:Manifest.Copyright | Should -Match 'GPL-2\.0-only'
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
