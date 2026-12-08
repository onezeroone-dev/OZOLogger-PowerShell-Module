BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOLoggerUnderTest.ps1")
    # Fail closed: every call to New-WinEvent in this file reaches a mock, never the real event log
    Mock -ModuleName OZOLogger New-WinEvent { }
    # The "One Zero One" provider is installed unless a test says otherwise
    Mock -ModuleName OZOLogger Get-WinEvent { [PSCustomObject]@{ Name = "One Zero One" } }
    # Treat the session as user-interactive unless a test says otherwise
    Mock -ModuleName OZOLogger Test-OZOLoggerUserInteractive { $true }
}

Describe "Write-OZOProvider" {
    BeforeEach {
        # Start each test as if the module had just been imported, so the provider check runs again
        Clear-OZOTestProviderCache
    }
    Describe "Events" {
        It "writes level '<Level>' as event <ExpectedId> on the One Zero One provider" -ForEach @(
            @{ Level = "Success"; ExpectedId = 1000 }
            @{ Level = "Information"; ExpectedId = 1000 }
            @{ Level = "Warning"; ExpectedId = 1001 }
            @{ Level = "Error"; ExpectedId = 1002 }
            @{ Level = "Nonsense"; ExpectedId = 1000 }
            @{ Level = ""; ExpectedId = 1000 }
        ) {
            $Text = $OZOTestMarker + " level " + $Level
            Write-OZOProvider -Message $Text -Level $Level
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "One Zero One" -and $Id -eq $ExpectedId -and $Payload[1] -eq $Text }
        }
        It "defaults to Information" {
            Write-OZOProvider -Message ($OZOTestMarker + " default level")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Id -eq 1000 }
        }
        It "falls back to event 4100 on Microsoft-Windows-PowerShell when the One Zero One provider fails" {
            Mock -ModuleName OZOLogger New-WinEvent { throw [System.ArgumentException]::new("The provider is not registered.") } -ParameterFilter { $ProviderName -eq "One Zero One" }
            $Text = $OZOTestMarker + " fallback"
            Write-OZOProvider -Message $Text -Level "Warning"
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "Microsoft-Windows-PowerShell" -and $Id -eq 4100 -and @($Payload).Count -eq 3 -and $Payload[1] -ceq "Script output." -and $Payload[2] -eq $Text }
        }
        It "writes straight to 4100 with 'Script output.' when the provider is missing (C5)" {
            Mock -ModuleName OZOLogger Get-WinEvent { }
            $Text = $OZOTestMarker + " missing provider"
            Write-OZOProvider -Message $Text -Level "Error"
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 0 -Exactly -ParameterFilter { $ProviderName -eq "One Zero One" }
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "Microsoft-Windows-PowerShell" -and $Id -eq 4100 -and $Payload[1] -ceq "Script output." -and $Payload[2] -eq $Text }
        }
        It "gives the install hint once in the verbose stream with -Verbose when the provider is missing (C5)" {
            Mock -ModuleName OZOLogger Get-WinEvent { }
            $Output = & {
                Write-OZOProvider -Message ($OZOTestMarker + " hint one") -Verbose
                Write-OZOProvider -Message ($OZOTestMarker + " hint two") -Verbose
            } 4>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "Please install the .One Zero One." }).Count | Should -Be 1
        }
        It "gives no output at all without -Verbose when the provider is missing (C5)" {
            Mock -ModuleName OZOLogger Get-WinEvent { }
            $Output = Write-OZOProvider -Message ($OZOTestMarker + " silent hint") *>&1
            $Output | Should -BeNullOrEmpty
        }
        It "doesn't throw, even with -ErrorAction Stop, when both providers fail (C5)" {
            Mock -ModuleName OZOLogger New-WinEvent { throw [System.ArgumentException]::new("Simulated New-WinEvent failure.") }
            { Write-OZOProvider -Message ($OZOTestMarker + " both fail") -Level "Warning" -ErrorAction Stop } | Should -Not -Throw
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 2 -Exactly
        }
        It "shows the 'could not write to the event log' message with -Verbose when both providers fail (help example 4)" {
            Mock -ModuleName OZOLogger New-WinEvent { throw [System.ArgumentException]::new("Simulated New-WinEvent failure.") }
            $Output = Write-OZOProvider -Message ($OZOTestMarker + " both fail verbose") -Verbose 4>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "^OZOLogger could not write to the event log: Simulated New-WinEvent failure" }).Count | Should -Be 1
        }
        It "truncates a message over 30,000 characters (C5)" {
            Write-OZOProvider -Message ($OZOTestMarker + ("x" * 40000))
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[1].Length -eq 30000 -and $Payload[1].EndsWith(" [truncated]") }
        }
        It "writes nothing to the pipeline" {
            $Output = Write-OZOProvider -Message ($OZOTestMarker + " pipeline") -Level "Information"
            $Output | Should -BeNullOrEmpty
        }
    }

    Describe "Source name" {
        It "names the calling script as the source (F1)" {
            $CallerPath = Join-Path -Path $TestDrive -ChildPath "OZOLoggerUnitTest-caller.ps1"
            Set-Content -LiteralPath $CallerPath -Value ('Write-OZOProvider -Message "' + $OZOTestMarker + ' from a script" -Level "Information"')
            & $CallerPath
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[0] -eq "OZOLoggerUnitTest-caller.ps1:" }
        }
        It "names the source 'Command-line input:' when called from no script file (F1)" {
            [ScriptBlock]::Create('Write-OZOProvider -Message "' + $OZOTestMarker + ' from the command line"').Invoke()
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[0] -eq "Command-line input:" }
        }
        It "names the calling test file, never the module file, when called from a test (F1)" {
            Write-OZOProvider -Message ($OZOTestMarker + " from a test")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[0] -eq "Write-OZOProvider.Tests.ps1:" }
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 0 -Exactly -ParameterFilter { $Payload[0] -eq "OZOLogger.psm1:" }
        }
    }

    Describe "Parameters" {
        It "binds the first positional argument to Message and the second to Level, as 1.1.0 on the Gallery did (F2)" {
            $Text = $OZOTestMarker + " positional"
            Write-OZOProvider $Text "Warning"
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Id -eq 1001 -and $Payload[1] -eq $Text }
        }
        It "makes Message mandatory" {
            $Attribute = (Get-Command -Name Write-OZOProvider).Parameters["Message"].Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }
            $Attribute.Mandatory | Should -BeTrue
        }
    }

    Describe "Console output" {
        It "writes nothing to any stream without -WriteToConsole, at level <_>" -ForEach @("Success", "Information", "Warning", "Error") {
            $Output = Write-OZOProvider -Message ($OZOTestMarker + " quiet") -Level $_ *>&1
            $Output | Should -BeNullOrEmpty
        }
        It "writes a warning with -WriteToConsole" {
            $Text = $OZOTestMarker + " console warning"
            $Output = Write-OZOProvider -Message $Text -Level "Warning" -WriteToConsole 3>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }).Count | Should -Be 1
        }
        It "writes Information to the information stream with -WriteToConsole" {
            $Text = $OZOTestMarker + " console information"
            $Output = Write-OZOProvider -Message $Text -Level "Information" -WriteToConsole 6>&1
            ($Output | Out-String) | Should -Match ([Regex]::Escape($Text))
        }
        It "writes nothing to the console with -WriteToConsole when the session isn't interactive" {
            Mock -ModuleName OZOLogger Test-OZOLoggerUserInteractive { $false }
            $Output = Write-OZOProvider -Message ($OZOTestMarker + " service") -Level "Error" -WriteToConsole *>&1
            $Output | Should -BeNullOrEmpty
        }
        It "honours -ErrorAction SilentlyContinue for the console error" {
            $Output = Write-OZOProvider -Message ($OZOTestMarker + " silent") -Level "Error" -WriteToConsole -ErrorAction SilentlyContinue 2>&1
            $Output | Should -BeNullOrEmpty
        }
        It "throws with -ErrorAction Stop for the console error (characterisation)" {
            { Write-OZOProvider -Message ($OZOTestMarker + " stop") -Level "Error" -WriteToConsole -ErrorAction Stop } | Should -Throw
        }
    }
}
