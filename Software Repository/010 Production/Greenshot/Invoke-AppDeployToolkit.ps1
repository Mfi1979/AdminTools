<#
.SYNOPSIS
PSAppDeployToolkit - Deployment Script for Greenshot 1.3.315
.DESCRIPTION
Installs, uninstalls or repairs Greenshot.
.LINK
https://psappdeploytoolkit.com
#>

[CmdletBinding()]
param
(
    [Parameter(Mandatory = $false)]
    [ValidateSet('Install', 'Uninstall', 'Repair')]
    [System.String]$DeploymentType,

    [Parameter(Mandatory = $false)]
    [ValidateSet('Auto', 'Interactive', 'NonInteractive', 'Silent')]
    [System.String]$DeployMode,

    [Parameter(Mandatory = $false)]
    [System.Management.Automation.SwitchParameter]$SuppressRebootPassThru,

    [Parameter(Mandatory = $false)]
    [System.Management.Automation.SwitchParameter]$TerminalServerMode,

    [Parameter(Mandatory = $false)]
    [System.Management.Automation.SwitchParameter]$DisableLogging
)

##================================================
## MARK: Variables
##================================================

$adtSession = @{
    AppVendor           = 'Greenshot'
    AppName             = 'Greenshot'
    AppVersion          = '1.3.315'
    AppArch             = 'x64'
    AppLang             = 'MULTI'
    AppRevision         = '01'
    AppSuccessExitCodes = @(0)
    AppRebootExitCodes  = @(1641, 3010)
    AppProcessesToClose = @('Greenshot')  # Beendet laufende Instanzen vor dem Update
    AppScriptVersion    = '1.0.0'
    AppScriptDate       = '2026-09-01'
    AppScriptAuthor     = 'IT-Operations'
    RequireAdmin        = $true

    InstallName         = 'Greenshot 1.3.315'
    InstallTitle        = 'Greenshot'

    DeployAppScriptFriendlyName = $MyInvocation.MyCommand.Name
    DeployAppScriptParameters   = $PSBoundParameters
    DeployAppScriptVersion      = '4.1.8'
}

function Install-ADTDeployment
{
    [CmdletBinding()]
    param ()

    ## MARK: Pre-Install
    $adtSession.InstallPhase = "Pre-$($adtSession.DeploymentType)"

    $saiwParams = @{
        AllowDefer     = $false
        CheckDiskSpace = $true
        PersistPrompt  = $true
    }
    if ($adtSession.AppProcessesToClose.Count -gt 0) {
        $saiwParams.Add('CloseProcesses', $adtSession.AppProcessesToClose)
    }
    Show-ADTInstallationWelcome @saiwParams
    Show-ADTInstallationProgress

    ## MARK: Install
    $adtSession.InstallPhase = $adtSession.DeploymentType

    Write-ADTLogEntry -Message "Starte Installation/Update von Greenshot 1.3.315..." -Severity 1 -Source 'GreenshotSetup'

    # Inno Setup Silent Parameter
    $installerArgs = '/VERYSILENT /NORESTART /SUPPRESSMSGBOXES /CLOSEAPPLICATIONS /FORCECLOSEAPPLICATIONS /ALLUSERS /NORESTART'
    Start-ADTProcess -FilePath "$($adtSession.DirFiles)\Greenshot-INSTALLER-1.3.315-RELEASE.exe" -ArgumentList $installerArgs

    ## MARK: Post-Install
    $adtSession.InstallPhase = "Post-$($adtSession.DeploymentType)"
    Write-ADTLogEntry -Message "Greenshot erfolgreich installiert/aktualisiert." -Severity 1 -Source 'GreenshotSetup'
}

function Uninstall-ADTDeployment
{
    [CmdletBinding()]
    param ()

    ## MARK: Pre-Uninstall
    $adtSession.InstallPhase = "Pre-$($adtSession.DeploymentType)"

    if ($adtSession.AppProcessesToClose.Count -gt 0) {
        Show-ADTInstallationWelcome -CloseProcesses $adtSession.AppProcessesToClose -CloseProcessesCountdown 60
    }
    Show-ADTInstallationProgress

    ## MARK: Uninstall
    $adtSession.InstallPhase = $adtSession.DeploymentType

    Write-ADTLogEntry -Message "Starte Deinstallation von Greenshot..." -Severity 1 -Source 'GreenshotSetup'

    $uninstallPaths = @(
        "$env:ProgramFiles\Greenshot\unins000.exe",
        "${env:ProgramFiles(x86)}\Greenshot\unins000.exe"
    )

    foreach ($path in $uninstallPaths) {
        if (Test-Path -Path $path) {
            Start-ADTProcess -FilePath $path -ArgumentList '/VERYSILENT /NORESTART /SUPPRESSMSGBOXES'
        }
    }

    ## MARK: Post-Uninstall
    $adtSession.InstallPhase = "Post-$($adtSession.DeploymentType)"
    Write-ADTLogEntry -Message "Deinstallation abgeschlossen." -Severity 1 -Source 'GreenshotSetup'
}

function Repair-ADTDeployment
{
    [CmdletBinding()]
    param ()

    $adtSession.InstallPhase = "Pre-$($adtSession.DeploymentType)"
    Show-ADTInstallationProgress

    $adtSession.InstallPhase = $adtSession.DeploymentType
    Start-ADTProcess -FilePath "$($adtSession.DirFiles)\Greenshot-INSTALLER-1.3.315-RELEASE.exe" -ArgumentList '/VERYSILENT /NORESTART /SUPPRESSMSGBOXES'

    $adtSession.InstallPhase = "Post-$($adtSession.DeploymentType)"
}

##================================================
## MARK: Initialization
##================================================

$ErrorActionPreference = [System.Management.Automation.ActionPreference]::Stop
$ProgressPreference = [System.Management.Automation.ActionPreference]::SilentlyContinue
Set-StrictMode -Version 1

try
{
    if (Test-Path -LiteralPath "$PSScriptRoot\PSAppDeployToolkit\PSAppDeployToolkit.psd1" -PathType Leaf)
    {
        Get-ChildItem -LiteralPath "$PSScriptRoot\PSAppDeployToolkit" -Recurse -File | Unblock-File -ErrorAction Ignore
        Import-Module -FullyQualifiedName @{ ModuleName = "$PSScriptRoot\PSAppDeployToolkit\PSAppDeployToolkit.psd1"; Guid = '8c3c366b-8606-4576-9f2d-4051144f7ca2'; ModuleVersion = '4.1.8' } -Force
    }
    else
    {
        Import-Module -FullyQualifiedName @{ ModuleName = 'PSAppDeployToolkit'; Guid = '8c3c366b-8606-4576-9f2d-4051144f7ca2'; ModuleVersion = '4.1.8' } -Force
    }

    $iadtParams = Get-ADTBoundParametersAndDefaultValues -Invocation $MyInvocation
    $adtSession = Remove-ADTHashtableNullOrEmptyValues -Hashtable $adtSession
    $adtSession = Open-ADTSession @adtSession @iadtParams -PassThru
}
catch
{
    $Host.UI.WriteErrorLine((Out-String -InputObject $_ -Width ([System.Int32]::MaxValue)))
    exit 60008
}

##================================================
## MARK: Invocation
##================================================

try
{
    Get-ChildItem -LiteralPath $PSScriptRoot -Directory | & {
        process
        {
            if ($_.Name -match 'PSAppDeployToolkit\..+$')
            {
                Get-ChildItem -LiteralPath $_.FullName -Recurse -File | Unblock-File -ErrorAction Ignore
                Import-Module -Name $_.FullName -Force
            }
        }
    }

    & "$($adtSession.DeploymentType)-ADTDeployment"
    Close-ADTSession
}
catch
{
    $mainErrorMessage = "An unhandled error within [$($MyInvocation.MyCommand.Name)] has occurred.`n$(Resolve-ADTErrorRecord -ErrorRecord $_)"
    Write-ADTLogEntry -Message $mainErrorMessage -Severity 3
    Close-ADTSession -ExitCode 60001
}