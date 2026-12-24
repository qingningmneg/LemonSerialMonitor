$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$modulePath = Join-Path $repoRoot 'scripts\Lemon.SetupTransactions.psm1'
Import-Module $modulePath -Force
Import-Module (Join-Path $repoRoot 'scripts\CommMonitor.InstallHelpers.psm1') -Force

# Load the cleanup functions without executing the machine-wide uninstall.
$uninstallAst = [Management.Automation.Language.Parser]::ParseFile(
    (Join-Path $repoRoot 'scripts\Uninstall-CommMonitor.ps1'),
    [ref]$null, [ref]$null)
foreach ($definition in $uninstallAst.FindAll({
            param($node)
            $node -is [Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -in @('Remove-LemonProtectedTree', 'Get-LemonUpperFiltersSnapshot')
        }, $false)) {
    . ([scriptblock]::Create($definition.Extent.Text))
}

function Assert-LemonThrowsLike {
    param(
        [Parameter(Mandatory)][scriptblock] $Action,
        [Parameter(Mandatory)][string] $MessagePattern
    )

    try {
        & $Action
    }
    catch {
        $_.Exception.Message | Should Match $MessagePattern
        return
    }
    throw 'Expected the action to throw.'
}

Describe 'Lemon checked native execution' {
    It 'escapes embedded quotes in an sc.exe binary path value for Windows PowerShell' {
        $raw = '"C:\Program Files\Lemon\service.exe" "--root=C:\Data Root"'

        ConvertTo-LemonScNativeBinaryPathArgument -Value $raw |
            Should Be '\"C:\Program Files\Lemon\service.exe\" \"--root=C:\Data Root\"'
    }

    It 'rejects line breaks in an sc.exe binary path value' {
        Assert-LemonThrowsLike -Action {
            ConvertTo-LemonScNativeBinaryPathArgument -Value "C:\service.exe`nstart= disabled"
        } -MessagePattern 'line break'
    }

    It 'accepts only declared success and reboot exit codes' {
        $completed = Invoke-LemonCheckedNativeCommand `
            -FilePath 'tool.exe' `
            -ArgumentList @('one', 'two') `
            -SuccessExitCodes @(0, 3010) `
            -RebootExitCodes @(3010) `
            -NativeInvoker {
                [pscustomobject]@{ ExitCode = 0; Output = 'ok' }
            }
        $pending = Invoke-LemonCheckedNativeCommand `
            -FilePath 'tool.exe' `
            -ArgumentList @('one') `
            -SuccessExitCodes @(0, 3010) `
            -RebootExitCodes @(3010) `
            -NativeInvoker {
                [pscustomobject]@{ ExitCode = 3010; Output = 'restart' }
            }

        $completed.Status | Should Be 'Completed'
        $completed.ExitCode | Should Be 0
        $pending.Status | Should Be 'PendingReboot'
        $pending.ExitCode | Should Be 3010
    }

    It 'throws instead of masking an unexpected native failure' {
        Assert-LemonThrowsLike -Action { Invoke-LemonCheckedNativeCommand `
                -FilePath 'tool.exe' `
                -ArgumentList @('/dangerous') `
                -SuccessExitCodes @(0, 3010) `
                -RebootExitCodes @(3010) `
                -NativeInvoker {
                    [pscustomobject]@{ ExitCode = 5; Output = 'access denied' }
                } } -MessagePattern 'exit code 5'
    }

    It 'rejects reboot codes that are not also success codes' {
        Assert-LemonThrowsLike -Action { Invoke-LemonCheckedNativeCommand `
                -FilePath 'tool.exe' `
                -ArgumentList @() `
                -SuccessExitCodes @(0) `
                -RebootExitCodes @(3010) `
                -NativeInvoker {
                    [pscustomobject]@{ ExitCode = 0; Output = '' }
                } } -MessagePattern 'subset'
    }
}

Describe 'Lemon mutation transaction' {
    It 'rolls back the failed step and every completed step in exact reverse order' {
        $events = [Collections.Generic.List[string]]::new()
        $steps = @(
            [pscustomobject]@{
                Name = 'files'
                Apply = { $events.Add('apply-files'); return 'files-result' }.GetNewClosure()
                Rollback = {
                    param($result, $failure)
                    $events.Add("rollback-files:$result")
                }.GetNewClosure()
            },
            [pscustomobject]@{
                Name = 'service'
                Apply = { $events.Add('apply-service'); throw 'service failed' }.GetNewClosure()
                Rollback = {
                    param($result, $failure)
                    $events.Add('rollback-service')
                }.GetNewClosure()
            }
        )

        Assert-LemonThrowsLike `
            -Action { Invoke-LemonMutationTransaction -Steps $steps } `
            -MessagePattern 'service failed'
        ($events -join '|') |
            Should Be 'apply-files|apply-service|rollback-service|rollback-files:files-result'
    }

    It 'returns ordered apply results when every step succeeds' {
        $steps = @(
            [pscustomobject]@{
                Name = 'one'
                Apply = { return 11 }
                Rollback = { param($result, $failure) }
            },
            [pscustomobject]@{
                Name = 'two'
                Apply = { return 22 }
                Rollback = { param($result, $failure) }
            }
        )

        $result = Invoke-LemonMutationTransaction -Steps $steps

        (@($result.StepResults.Name) -join '|') | Should Be 'one|two'
        (@($result.StepResults.Result) -join '|') | Should Be '11|22'
    }

    It 'reports rollback failures without replacing the original failure' {
        $steps = @(
            [pscustomobject]@{
                Name = 'one'
                Apply = { return 'changed' }
                Rollback = { param($result, $failure); throw 'rollback failed' }
            },
            [pscustomobject]@{
                Name = 'two'
                Apply = { throw 'original failed' }
                Rollback = { param($result, $failure) }
            }
        )

        Assert-LemonThrowsLike `
            -Action { Invoke-LemonMutationTransaction -Steps $steps } `
            -MessagePattern 'original failed.*rollback failures.*one'
    }
}

Describe 'Lemon exact UpperFilters uninstall difference' {
    It 'preserves a missing UpperFilters value as an empty array on retry' {
        $portsClassPath = 'TestDrive:\ports-test'
        Mock Get-Item {
            $key = [pscustomobject]@{}
            $key | Add-Member -MemberType ScriptMethod -Name GetValueNames -Value { @() }
            return $key
        } -ParameterFilter { $LiteralPath -eq 'TestDrive:\ports-test' }

        $snapshot = Get-LemonUpperFiltersSnapshot
        $snapshot.Present | Should Be $false
        ($snapshot.Values -is [string[]]) | Should Be $true
        $snapshot.Values.Count | Should Be 0
    }

    It 'removes every exact case-insensitive product entry and preserves all other order' {
        $before = @('VendorA', 'commmonitorfilter', 'VendorB', 'CommMonitorFilter')

        $after = Get-LemonUpperFiltersAfterUninstall `
            -Values $before `
            -Entry 'CommMonitorFilter'

        ($after -join '|') | Should Be 'VendorA|VendorB'
        Test-LemonUpperFiltersRemoval `
            -Before $before `
            -After $after `
            -Entry 'CommMonitorFilter' | Should Be $true
    }

    It 'rejects reordered removed or injected non-product entries' {
        $before = @('VendorA', 'CommMonitorFilter', 'VendorB')

        Test-LemonUpperFiltersRemoval `
            -Before $before `
            -After @('VendorB', 'VendorA') `
            -Entry 'CommMonitorFilter' | Should Be $false
        Test-LemonUpperFiltersRemoval `
            -Before $before `
            -After @('VendorA', 'VendorB', 'Injected') `
            -Entry 'CommMonitorFilter' | Should Be $false
    }

    It 'verifies removal when the missing registry value is represented as null' {
        $before = @('CommMonitorFilter')
        $after = Get-LemonUpperFiltersAfterUninstall `
            -Values $before `
            -Entry 'CommMonitorFilter'

        @($after).Count | Should Be 0
        Test-LemonUpperFiltersRemoval `
            -Before $before `
            -After $null `
            -Entry 'CommMonitorFilter' | Should Be $true
    }

    It 'treats an already-missing registry value as an idempotent retry' {
        Test-LemonUpperFiltersRemoval `
            -Before $null `
            -After $null `
            -Entry 'CommMonitorFilter' | Should Be $true
    }
}

Describe 'Lemon protected service tree cleanup' {
    BeforeAll {
        if (-not ('LemonTests.ImageMapping' -as [type])) {
            Add-Type -Namespace LemonTests -Name ImageMapping -MemberDefinition @'
    [System.Runtime.InteropServices.DllImport("kernel32.dll", CharSet=System.Runtime.InteropServices.CharSet.Unicode)]
    public static extern System.IntPtr LoadLibraryEx(string path, System.IntPtr file, int flags);
    [System.Runtime.InteropServices.DllImport("kernel32.dll")]
    public static extern bool FreeLibrary(System.IntPtr handle);
'@
        }
    }

    BeforeEach {
        $tree = Join-Path $TestDrive 'core'
        $service = Join-Path $tree 'service'
        New-Item -ItemType Directory -Path $service -Force | Out-Null
        $dll = Join-Path $service 'service-runtime-fixture.dll'
        Copy-Item -LiteralPath "$env:SystemRoot\System32\version.dll" -Destination $dll
        # A TestDrive belongs to the test account, not SYSTEM or Administrators.
        Mock Assert-CommMonitorTrustedDirectory {} -ParameterFilter { $Path -eq $tree }
        Mock Start-Sleep {}
    }

    It 'retries a mapped DLL while the stopped service finishes unloading it' {
        # DONT_RESOLVE_DLL_REFERENCES maps the image without executing its entry point.
        $mapping = @{ Handle = [LemonTests.ImageMapping]::LoadLibraryEx($dll, [IntPtr]::Zero, 1) }
        $mapping.Handle | Should Not Be ([IntPtr]::Zero)
        try {
            Mock Start-Sleep {
                [void][LemonTests.ImageMapping]::FreeLibrary($mapping.Handle)
                $mapping.Handle = [IntPtr]::Zero
            }
            Remove-LemonProtectedTree -Path $tree | Should Be $true
            Test-Path -LiteralPath $tree | Should Be $false
        }
        finally {
            if ($mapping.Handle -ne [IntPtr]::Zero) {
                [void][LemonTests.ImageMapping]::FreeLibrary($mapping.Handle)
            }
        }
    }

    It 'defers a confirmed image lock and finishes on retry after it is released' {
        $handle = [LemonTests.ImageMapping]::LoadLibraryEx($dll, [IntPtr]::Zero, 1)
        $handle | Should Not Be ([IntPtr]::Zero)
        try {
            Remove-LemonProtectedTree -Path $tree | Should Be $false
            Test-Path -LiteralPath $dll | Should Be $true
        }
        finally { [void][LemonTests.ImageMapping]::FreeLibrary($handle) }
        Remove-LemonProtectedTree -Path $tree | Should Be $true
        Remove-LemonProtectedTree -Path $tree | Should Be $true
    }

    It 'validates the tree again before retrying a deletion' {
        $state = @{ Trusted = $true }
        Mock Assert-CommMonitorTrustedDirectory {
            if (-not $state.Trusted) { throw 'untrusted replacement' }
        } -ParameterFilter { $Path -eq $tree }
        $held = [IO.File]::OpenRead($dll)
        try {
            Mock Start-Sleep { $held.Dispose(); $state.Trusted = $false }
            Assert-LemonThrowsLike -Action {
                Remove-LemonProtectedTree -Path $tree
            } -MessagePattern 'untrusted replacement'
            Test-Path -LiteralPath $dll | Should Be $true
        }
        finally { $held.Dispose() }
    }

    It 'does not classify a denied deletion as a lock without positive evidence' {
        # Deny deletion through both file and parent rights, leaving writes
        # allowed to distinguish this case from the mapped DLL above.
        $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User
        $paths = @($service, $dll)
        $rights = @('DeleteSubdirectoriesAndFiles', 'Delete')
        $saved = @(Get-Acl -LiteralPath $service, $dll)
        try {
            for ($i = 0; $i -lt $paths.Count; $i++) {
                $acl = Get-Acl -LiteralPath $paths[$i]
                $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                        $sid, [Security.AccessControl.FileSystemRights]$rights[$i],
                        [Security.AccessControl.AccessControlType]::Deny))
                Set-Acl -LiteralPath $paths[$i] -AclObject $acl
            }
            $denied = $false
            try {
                Remove-LemonProtectedTree -Path $tree | Out-Null
            }
            catch [UnauthorizedAccessException] {
                $denied = $true
            }
            $denied | Should Be $true
            Test-Path -LiteralPath $dll | Should Be $true
        }
        finally {
            for ($i = 0; $i -lt $paths.Count; $i++) {
                if (Test-Path -LiteralPath $paths[$i]) {
                    Set-Acl -LiteralPath $paths[$i] -AclObject $saved[$i]
                }
            }
        }
    }
}

Describe 'Lemon empty owned directory cleanup' {
    It 'removes an empty ordinary directory after validating its identity' {
        $path = Join-Path $TestDrive 'empty-ai-parent'
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        $validated = [Collections.Generic.List[string]]::new()

        $result = Invoke-LemonEmptyDirectoryCleanup `
            -Path $path `
            -TrustValidator {
                param($candidate)
                $validated.Add([string]$candidate)
            }

        $result | Should Be 'Removed'
        $validated.Count | Should Be 1
        Test-Path -LiteralPath $path | Should Be $false
    }

    It 'preserves a non-empty directory and reports it as not empty' {
        $path = Join-Path $TestDrive 'non-empty-ai-parent'
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $path 'unknown.txt') -Value 'keep'

        $result = Invoke-LemonEmptyDirectoryCleanup `
            -Path $path `
            -TrustValidator { param($candidate) }

        $result | Should Be 'NotEmpty'
        Test-Path -LiteralPath (Join-Path $path 'unknown.txt') |
            Should Be $true
    }

    It 'treats an already-absent directory as an idempotent success' {
        $path = Join-Path $TestDrive 'absent-ai-parent'

        Invoke-LemonEmptyDirectoryCleanup `
            -Path $path `
            -TrustValidator { param($candidate) } | Should Be 'Absent'
    }

    It 'reports a locked empty directory as pending reboot' {
        $path = Join-Path $TestDrive 'locked-empty-ai-parent'
        New-Item -ItemType Directory -Path $path -Force | Out-Null

        $result = Invoke-LemonEmptyDirectoryCleanup `
            -Path $path `
            -TrustValidator { param($candidate) } `
            -DeleteAction {
                param($candidate)
                throw [IO.IOException]::new('directory is locked')
            }

        $result | Should Be 'PendingReboot'
        Test-Path -LiteralPath $path | Should Be $true
    }

    It 'reclassifies a raced non-empty directory instead of granting reboot authority' {
        $path = Join-Path $TestDrive 'raced-ai-parent'
        New-Item -ItemType Directory -Path $path -Force | Out-Null

        $result = Invoke-LemonEmptyDirectoryCleanup `
            -Path $path `
            -TrustValidator { param($candidate) } `
            -DeleteAction {
                param($candidate)
                Set-Content `
                    -LiteralPath (Join-Path $candidate 'unknown.txt') `
                    -Value 'keep'
                throw [IO.IOException]::new('directory changed')
            }

        $result | Should Be 'NotEmpty'
        Test-Path -LiteralPath (Join-Path $path 'unknown.txt') |
            Should Be $true
    }

    It 'does not claim that an access denial will be fixed by reboot' {
        $path = Join-Path $TestDrive 'denied-ai-parent'
        New-Item -ItemType Directory -Path $path -Force | Out-Null

        try {
            Invoke-LemonEmptyDirectoryCleanup `
                -Path $path `
                -TrustValidator { param($candidate) } `
                -DeleteAction {
                    param($candidate)
                    throw [UnauthorizedAccessException]::new('access denied')
                } | Out-Null
        }
        catch {
            $_.Exception.Message | Should Match 'access denied'
            return
        }
        throw 'Expected access denial to fail the cleanup.'
    }
}
