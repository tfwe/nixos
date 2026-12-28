[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet("All", "AntigravityCliDaemon", "WSLUbuntuAutostart")]
    [string]$Task = "All",
    [string]$WslDistro = "Ubuntu",
    [string]$WslUser = "carlo"
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$tasksDir = Join-Path $scriptDir "tasks"

$userSid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$domainUser = "$env:COMPUTERNAME\$env:USERNAME"
$winProfile = $env:USERPROFILE

$definitions = @(
    @{
        Key      = "AntigravityCliDaemon"
        TaskName = "\AntigravityCliDaemon"
        Template = Join-Path $tasksDir "AntigravityCliDaemon.xml.tmpl"
    },
    @{
        Key      = "WSLUbuntuAutostart"
        TaskName = "\WSL Ubuntu autostart"
        Template = Join-Path $tasksDir "WSL-Ubuntu-autostart.xml.tmpl"
    }
)

foreach ($def in $definitions) {
    if ($Task -ne "All" -and $Task -ne $def.Key) {
        continue
    }
    if (-not (Test-Path $def.Template)) {
        throw "Missing task template: $($def.Template)"
    }

    $xml = Get-Content -Raw -Encoding UTF8 $def.Template
    $xml = $xml.Replace("{{USER_SID}}", $userSid)
    $xml = $xml.Replace("{{DOMAIN_USER}}", $domainUser)
    $xml = $xml.Replace("{{WIN_USER_PROFILE}}", $winProfile)
    $xml = $xml.Replace("{{WSL_DISTRO}}", $WslDistro)
    $xml = $xml.Replace("{{WSL_USER}}", $WslUser)

    if ($PSCmdlet.ShouldProcess($def.TaskName, "Register Windows Scheduled Task")) {
        $tmpFile = [System.IO.Path]::GetTempFileName()
        try {
            [System.IO.File]::WriteAllText($tmpFile, $xml, [System.Text.Encoding]::Unicode)
            & schtasks.exe /Create /TN $def.TaskName /XML $tmpFile /F
            if ($LASTEXITCODE -ne 0) {
                throw "schtasks.exe failed for $($def.TaskName) (exit $LASTEXITCODE). Run from an elevated PowerShell prompt."
            }
            Write-Host "OK: Registered $($def.TaskName)"
        }
        finally {
            Remove-Item -Force -ErrorAction SilentlyContinue $tmpFile
        }
    }
}
