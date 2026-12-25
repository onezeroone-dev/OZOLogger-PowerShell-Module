BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOLoggerUnderTest.ps1")
    # Fail closed: every call to New-WinEvent in this file reaches a mock, never the real event log
    Mock -ModuleName OZOLogger New-WinEvent { }
    # The "One Zero One" provider is installed unless a test says otherwise
    Mock -ModuleName OZOLogger Get-WinEvent { [PSCustomObject]@{ Name = "One Zero One" } }
}

Describe "OZOLogger class" {
    BeforeAll {
        # Treat the session as user-interactive unless a test says otherwise
        Mock -ModuleName OZOLogger Test-OZOLoggerUserInteractive { $true }
    }
    BeforeEach {
        # Start each test as if the module had just been imported, so the provider check runs again
        Clear-OZOTestProviderCache
        # Create a fresh logger for each test
        $script:Logger = New-OZOLogger
    }

    Describe "Write: event IDs and payload" {
        It "writes level '<Level>' as event <ExpectedId> on the One Zero One provider" -ForEach @(
            @{ Level = "Success"; ExpectedId = 1000 }
            @{ Level = "Information"; ExpectedId = 1000 }
            @{ Level = "Warning"; ExpectedId = 1001 }
            @{ Level = "Error"; ExpectedId = 1002 }
            @{ Level = "WARNING"; ExpectedId = 1001 }
            @{ Level = "error"; ExpectedId = 1002 }
            @{ Level = "Verbose"; ExpectedId = 1000 }
            @{ Level = ""; ExpectedId = 1000 }
        ) {
            $script:Logger.SetConsoleOutput("off")
            $Text = $OZOTestMarker + " level " + $Level
            $script:Logger.Write($Text, $Level)
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter {
                $ProviderName -eq "One Zero One" -and $Id -eq $ExpectedId
            }
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter {
                @($Payload).Count -eq 2 -and $Payload[0] -eq "OZOLogger.Class.Tests.ps1:" -and $Payload[1] -eq $Text
            }
        }
        It "treats a null level as Information" {
            $script:Logger.SetConsoleOutput("off")
            $script:Logger.Write($OZOTestMarker + " null level", $null)
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Id -eq 1000 }
        }
        It "writes an empty message for '<Description>' without throwing (M17)" -ForEach @(
            @{ Description = "an empty string"; Message = "" }
            @{ Description = "null"; Message = $null }
        ) {
            $script:Logger.SetConsoleOutput("off")
            { $script:Logger.Write($Message, "Information") } | Should -Not -Throw
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "One Zero One" -and $Payload[1] -ceq "" }
            @($script:Logger.Events).Count | Should -Be 1
            $script:Logger.Events[0].Message | Should -BeExactly ""
        }
        It "writes nothing to the pipeline" {
            $script:Logger.SetConsoleOutput("off")
            $Output = $script:Logger.Write($OZOTestMarker + " pipeline", "Information")
            $Output | Should -BeNullOrEmpty
        }
    }

    Describe "Write: fallback to the PowerShell provider" {
        BeforeEach {
            # The One Zero One provider fails, as it does when the provider isn't installed
            Mock -ModuleName OZOLogger New-WinEvent { throw [System.ArgumentException]::new("The provider is not registered.") } -ParameterFilter { $ProviderName -eq "One Zero One" }
            $script:Logger.SetConsoleOutput("off")
        }
        It "writes event 4100 on Microsoft-Windows-PowerShell with the source, exactly 'Script output.' and the message (C5)" {
            $Text = $OZOTestMarker + " fallback"
            $script:Logger.Write($Text, "Warning")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter {
                $ProviderName -eq "Microsoft-Windows-PowerShell" -and $Id -eq 4100 -and @($Payload).Count -eq 3 -and $Payload[0] -eq "OZOLogger.Class.Tests.ps1:" -and $Payload[1] -ceq "Script output." -and $Payload[2] -eq $Text
            }
        }
        It "uses event 4100 whatever the level" {
            $script:Logger.Write($OZOTestMarker + " fallback error", "Error")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "Microsoft-Windows-PowerShell" -and $Id -eq 4100 }
        }
        It "still records the event in Events" {
            $script:Logger.Write($OZOTestMarker + " fallback events", "Warning")
            @($script:Logger.Events).Count | Should -Be 1
        }
        It "reports the provider failure once in the verbose stream, and nothing else (M16)" {
            $SavedPreference = $global:VerbosePreference
            Try {
                $global:VerbosePreference = "Continue"
                $Output = & { $script:Logger.Write($OZOTestMarker + " provider fails", "Information") } *>&1
            } Finally {
                $global:VerbosePreference = $SavedPreference
            }
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "^OZOLogger could not write to the One Zero One provider" }).Count | Should -Be 1
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "^OZOLogger could not write to the event log" }).Count | Should -Be 0
            @($Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] }).Count | Should -Be 0
        }
    }

    Describe "Write: both providers fail (F3)" {
        BeforeEach {
            # Both providers fail, as the real New-WinEvent does with a terminating ArgumentException
            Mock -ModuleName OZOLogger New-WinEvent { throw [System.ArgumentException]::new("Simulated New-WinEvent failure.") }
        }
        It "doesn't throw" {
            $script:Logger.SetConsoleOutput("off")
            { $script:Logger.Write($OZOTestMarker + " both fail", "Information") } | Should -Not -Throw
        }
        It "tries both providers" {
            $script:Logger.SetConsoleOutput("off")
            $script:Logger.Write($OZOTestMarker + " both tried", "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "One Zero One" }
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "Microsoft-Windows-PowerShell" }
        }
        It "records the event in Events" {
            $script:Logger.SetConsoleOutput("off")
            $script:Logger.Write($OZOTestMarker + " both fail events", "Information")
            @($script:Logger.Events).Count | Should -Be 1
        }
        It "still writes the console output" {
            $Text = $OZOTestMarker + " both fail console"
            $Output = & { $script:Logger.Write($Text, "Warning") } 3>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }).Count | Should -Be 1
        }
        It "reports the failure in the verbose stream only" {
            $script:Logger.SetConsoleOutput("off")
            $SavedPreference = $global:VerbosePreference
            Try {
                $global:VerbosePreference = "Continue"
                $Output = & { $script:Logger.Write($OZOTestMarker + " both fail verbose", "Information") } *>&1
            } Finally {
                $global:VerbosePreference = $SavedPreference
            }
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "^OZOLogger could not write to the event log: Simulated New-WinEvent failure" }).Count | Should -Be 1
            @($Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] }).Count | Should -Be 0
        }
    }

    Describe "Write: provider check, install hint and message size (C5)" {
        BeforeEach {
            $script:Logger.SetConsoleOutput("off")
        }
        It "checks for the provider once per import, not on every write" {
            $script:Logger.Write($OZOTestMarker + " check one", "Information")
            $script:Logger.Write($OZOTestMarker + " check two", "Warning")
            $Other = New-OZOLogger
            $Other.SetConsoleOutput("off")
            $Other.Write($OZOTestMarker + " check three", "Error")
            Should -Invoke Get-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ListProvider -contains "One Zero One" }
        }
        It "writes straight to 4100, without trying the provider, when the provider is missing" {
            Mock -ModuleName OZOLogger Get-WinEvent { }
            $Text = $OZOTestMarker + " missing provider"
            $script:Logger.Write($Text, "Warning")
            $script:Logger.Write($Text, "Error")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 0 -Exactly -ParameterFilter { $ProviderName -eq "One Zero One" }
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 2 -Exactly -ParameterFilter {
                $ProviderName -eq "Microsoft-Windows-PowerShell" -and $Id -eq 4100 -and @($Payload).Count -eq 3 -and $Payload[1] -ceq "Script output." -and $Payload[2] -eq $Text
            }
        }
        It "treats the provider as missing when Get-WinEvent itself fails" {
            Mock -ModuleName OZOLogger Get-WinEvent { throw [System.InvalidOperationException]::new("Simulated Get-WinEvent failure.") }
            { $script:Logger.Write($OZOTestMarker + " get-winevent fails", "Information") } | Should -Not -Throw
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $ProviderName -eq "Microsoft-Windows-PowerShell" }
        }
        It "gives the install hint once per import, in the verbose stream only, when the provider is missing" {
            Mock -ModuleName OZOLogger Get-WinEvent { }
            $SavedPreference = $global:VerbosePreference
            Try {
                $global:VerbosePreference = "Continue"
                $Output = & {
                    $script:Logger.Write($OZOTestMarker + " hint one", "Information")
                    $script:Logger.Write($OZOTestMarker + " hint two", "Warning")
                } *>&1
            } Finally {
                $global:VerbosePreference = $SavedPreference
            }
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "Please install the .One Zero One." }).Count | Should -Be 1
            @($Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] }).Count | Should -Be 0
        }
        It "gives no install hint when the provider is installed" {
            $SavedPreference = $global:VerbosePreference
            Try {
                $global:VerbosePreference = "Continue"
                $Output = & { $script:Logger.Write($OZOTestMarker + " no hint", "Information") } *>&1
            } Finally {
                $global:VerbosePreference = $SavedPreference
            }
            @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] -and $_.Message -match "Please install" }).Count | Should -Be 0
        }
        It "truncates a message over 30,000 characters to 30,000 ending in ' [truncated]', on the provider path" {
            $Text = $OZOTestMarker + ("x" * 40000)
            $script:Logger.Write($Text, "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter {
                $ProviderName -eq "One Zero One" -and $Payload[1].Length -eq 30000 -and $Payload[1].EndsWith(" [truncated]") -and $Payload[1].StartsWith($OZOTestMarker + "xxx")
            }
        }
        It "truncates a message over 30,000 characters on the 4100 path" {
            Mock -ModuleName OZOLogger Get-WinEvent { }
            $script:Logger.Write($OZOTestMarker + ("y" * 40000), "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter {
                $ProviderName -eq "Microsoft-Windows-PowerShell" -and $Payload[2].Length -eq 30000 -and $Payload[2].EndsWith(" [truncated]")
            }
        }
        It "doesn't split a surrogate pair at the cut: an emoji starting at index 29,987 is dropped whole, leaving 29,999 characters (I1)" {
            # U+1F600 (an emoji) is a surrogate pair, the UTF-16 code units 0xD83D 0xDE00; build it at run time so this file stays ASCII
            $Emoji = [Char]::ConvertFromUtf32(0x1F600)
            $Head = $OZOTestMarker + ("x" * (29987 - $OZOTestMarker.Length))
            $Text = $Head + $Emoji + ("x" * (40000 - $Head.Length - $Emoji.Length))
            $Expected = $Head + " [truncated]"
            $script:Logger.Write($Text, "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter {
                $Payload[1] -ceq $Expected -and $Payload[1].Length -eq 29999 -and -not [Char]::IsSurrogate($Payload[1], 29986)
            }
        }
        It "keeps a whole surrogate pair that ends exactly at the cut (I1)" {
            $Emoji = [Char]::ConvertFromUtf32(0x1F600)
            $Head = $OZOTestMarker + ("x" * (29986 - $OZOTestMarker.Length)) + $Emoji
            $Text = $Head + ("x" * (40000 - $Head.Length))
            $Expected = $Head + " [truncated]"
            $script:Logger.Write($Text, "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[1] -ceq $Expected -and $Payload[1].Length -eq 30000 }
        }
        It "truncates a message without surrogates at exactly 29,988 characters plus ' [truncated]', as before (I1 boundary)" {
            $Head = $OZOTestMarker + ("a" * (29987 - $OZOTestMarker.Length)) + "b"
            $Text = $Head + ("c" * (40000 - $Head.Length))
            $Expected = $Head + " [truncated]"
            $script:Logger.Write($Text, "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[1] -ceq $Expected -and $Payload[1].Length -eq 30000 }
        }
        It "truncates a message of exactly 30,001 characters to its first 29,988 characters plus ' [truncated]'" {
            $Text = $OZOTestMarker + ("w" * (30001 - $OZOTestMarker.Length))
            $Expected = $Text.Substring(0, 29988) + " [truncated]"
            $script:Logger.Write($Text, "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[1] -ceq $Expected -and $Payload[1].Length -eq 30000 }
        }
        It "leaves a message of exactly 30,000 characters unchanged" {
            $Text = $OZOTestMarker + ("z" * (30000 - $OZOTestMarker.Length))
            $script:Logger.Write($Text, "Information")
            Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[1] -ceq $Text }
        }
        It "keeps the full message in Events" {
            $Text = $OZOTestMarker + ("x" * 40000)
            $script:Logger.Write($Text, "Information")
            $script:Logger.Events[0].Message | Should -BeExactly $Text
        }
    }

    Describe "Write: Events list" {
        BeforeEach {
            $script:Logger.SetConsoleOutput("off")
        }
        It "starts empty" {
            @($script:Logger.Events).Count | Should -Be 0
        }
        It "appends one entry with Level and Message for each call, in order" {
            $script:Logger.Write($OZOTestMarker + " one", "Warning")
            $script:Logger.Write($OZOTestMarker + " two", "Error")
            @($script:Logger.Events).Count | Should -Be 2
            $script:Logger.Events[0].Level | Should -Be "Warning"
            $script:Logger.Events[0].Message | Should -Be ($OZOTestMarker + " one")
            $script:Logger.Events[1].Level | Should -Be "Error"
        }
        It "records level '<Level>' as '<Expected>'" -ForEach @(
            @{ Level = "SUCCESS"; Expected = "Success" }
            @{ Level = "information"; Expected = "Information" }
            @{ Level = "WARNING"; Expected = "Warning" }
            @{ Level = "error"; Expected = "Error" }
            @{ Level = "Verbose"; Expected = "Information" }
            @{ Level = ""; Expected = "Information" }
        ) {
            $script:Logger.Write($OZOTestMarker + " normalised", $Level)
            $script:Logger.Events[0].Level | Should -BeExactly $Expected
        }
        It "gives each logger its own list" {
            $Other = New-OZOLogger
            $script:Logger.Write($OZOTestMarker + " own list", "Information")
            @($Other.Events).Count | Should -Be 0
        }
    }

    Describe "Write: console output" {
        It "writes nothing to any stream when console output is off, at level <_>" -ForEach @("Success", "Information", "Warning", "Error") {
            $script:Logger.SetConsoleOutput("off")
            $Level = $_
            $Output = & { $script:Logger.Write($OZOTestMarker + " quiet", $Level) } *>&1
            $Output | Should -BeNullOrEmpty
        }
        It "writes nothing to any stream when the session isn't interactive, at level <_>" -ForEach @("Success", "Information", "Warning", "Error") {
            Mock -ModuleName OZOLogger Test-OZOLoggerUserInteractive { $false }
            $Level = $_
            $Output = & { $script:Logger.Write($OZOTestMarker + " service", $Level) } *>&1
            $Output | Should -BeNullOrEmpty
            @($script:Logger.Events).Count | Should -Be 1
        }
        It "writes Information to the information stream" {
            $Text = $OZOTestMarker + " host"
            $Output = & { $script:Logger.Write($Text, "Information") } 6>&1
            ($Output | Out-String) | Should -Match ([Regex]::Escape($Text))
        }
        It "writes Success to the information stream in green" {
            $Text = $OZOTestMarker + " success"
            $Output = @(& { $script:Logger.Write($Text, "Success") } 6>&1)
            ($Output | Out-String) | Should -Match ([Regex]::Escape($Text))
            $Output[0].MessageData.ForegroundColor | Should -Be ([ConsoleColor]::Green)
        }
        It "writes Warning to the warning stream" {
            $Text = $OZOTestMarker + " warning"
            $Output = & { $script:Logger.Write($Text, "Warning") } 3>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }).Count | Should -Be 1
            $Output.Message | Should -Be $Text
        }
        It "writes Error to the error stream, without throwing" {
            $Text = $OZOTestMarker + " error"
            $Output = & { $script:Logger.Write($Text, "Error") } 2>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }).Count | Should -Be 1
            ($Output | Out-String) | Should -Match ([Regex]::Escape($Text))
        }
        It "ignores a local ErrorActionPreference of Stop on Error (characterisation; the class method doesn't see the caller's scope)" {
            $Output = & { $ErrorActionPreference = "Stop"; $script:Logger.Write($OZOTestMarker + " local stop", "Error") } 2>&1
            @($Output | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }).Count | Should -Be 1
        }
        It "throws on Error when the global ErrorActionPreference is Stop (characterisation)" {
            $SavedPreference = $global:ErrorActionPreference
            Try {
                $global:ErrorActionPreference = "Stop"
                { $script:Logger.Write($OZOTestMarker + " stop", "Error") } | Should -Throw
            } Finally {
                $global:ErrorActionPreference = $SavedPreference
            }
        }
        It "records the event in Events even when the console error stops the caller (F4)" {
            $SavedPreference = $global:ErrorActionPreference
            Try {
                $global:ErrorActionPreference = "Stop"
                Try { $script:Logger.Write($OZOTestMarker + " stop events", "Error") } Catch { $null = $_ }
            } Finally {
                $global:ErrorActionPreference = $SavedPreference
            }
            @($script:Logger.Events).Count | Should -Be 1
        }
    }

    Describe "SetConsoleOutput" {
        It "sets writeOutput to <Expected> for '<Setting>'" -ForEach @(
            @{ Setting = "off"; Expected = $false }
            @{ Setting = "OFF"; Expected = $false }
            @{ Setting = "on"; Expected = $true }
            @{ Setting = "On"; Expected = $true }
            @{ Setting = "banana"; Expected = $true }
            @{ Setting = ""; Expected = $true }
        ) {
            $script:Logger.writeOutput = (-not $Expected)
            $script:Logger.SetConsoleOutput($Setting)
            $script:Logger.writeOutput | Should -Be $Expected
        }
        It "defaults writeOutput to true" {
            $script:Logger.writeOutput | Should -BeTrue
        }
    }
}

Describe "Test-OZOLoggerUserInteractive" {
    It "returns [Environment]::UserInteractive as a Boolean" {
        $Result = & (Get-Module -Name OZOLogger) { Test-OZOLoggerUserInteractive }
        $Result | Should -BeOfType [Boolean]
        $Result | Should -Be ([Environment]::UserInteractive)
    }
}
