<#
.SYNOPSIS
Builds iMS_Studio WPF project (Framework 4.6.2) using full MSBuild.
#>

# --- 1. Find Visual Studio / Build Tools installation ---
$vswhere = "vswhere.exe"

# Find the latest installed VS with MSBuild
$vsInstallPath = & $vswhere -latest -products * -requires Microsoft.Component.MSBuild -property installationPath

if (-not $vsInstallPath) {
    Write-Error "No Visual Studio installation with MSBuild found."
    exit 1
}

$msbuildExe = Join-Path $vsInstallPath "MSBuild\Current\Bin\MSBuild.exe"

if (-not (Test-Path $msbuildExe)) {
    Write-Error "MSBuild.exe not found in $msbuildExe"
    exit 1
}

Write-Host "Please ensure all Nuget packages are restored from the Visual Studio GUI"

# --- 2. Build the solution ---
$solutionPath = ".\iMS_Studio.sln"
$configuration = "Release"

# The VS Code C# Dev Kit injects its design-time targets into integrated terminals via
# these environment variables. Its task DLL targets .NET 10 and cannot load in .NET Framework
# MSBuild (error MSB4062), so hide them from this build and restore them afterwards.
$devKitVars = @(
    'CustomAfterMicrosoftCommonTargets',
    'CustomAfterMicrosoftCommonCrossTargetingTargets',
    'CSDEVKIT_PROJECTDATA_TASKS_ASSEMBLY',
    'EnableProjectDataOnBuild',
    'EnableProjectDataInProjectFolder'
)
$savedVars = @{}
foreach ($v in $devKitVars) {
    $savedVars[$v] = [Environment]::GetEnvironmentVariable($v, 'Process')
    [Environment]::SetEnvironmentVariable($v, $null, 'Process')
}

Write-Host "Building solution..."
try {
    & $msbuildExe $solutionPath `
        /t:Clean,Build `
        /p:Configuration=$configuration `
        /p:Platform="Any CPU" `
        /nodeReuse:false `
        /v:m
}
finally {
    foreach ($v in $devKitVars) {
        [Environment]::SetEnvironmentVariable($v, $savedVars[$v], 'Process')
    }
}

if ($LASTEXITCODE -ne 0) {
    Write-Error "Build failed."
    exit $LASTEXITCODE
}

Write-Host "Build completed successfully."