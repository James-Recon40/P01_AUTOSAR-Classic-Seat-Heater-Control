[CmdletBinding()]
param(
    [string]$BaseProject,
    [string]$OutputRoot = [System.IO.Path]::GetTempPath(),
    [ValidateRange(1, 64)]
    [int]$Jobs = 1
)

$ErrorActionPreference = 'Stop'

$projectName = 'edu_mpc5606b_r2401_hot_io'
$repository = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path

if ([string]::IsNullOrWhiteSpace($BaseProject)) {
    $bundledBase = Join-Path (Split-Path -Parent $repository) "local\$projectName"
    if (-not [string]::IsNullOrWhiteSpace($env:AUTOSAR_HOT_IO_BASE)) {
        $BaseProject = $env:AUTOSAR_HOT_IO_BASE
    }
    elseif (Test-Path -LiteralPath (Join-Path $bundledBase '.project') -PathType Leaf) {
        $BaseProject = $bundledBase
    }
    else {
        throw 'Supply the local hot_io training project with -BaseProject.'
    }
}

if (-not (Test-Path -LiteralPath $BaseProject -PathType Container)) {
    throw "Missing licensed training project: $BaseProject. Supply the original hot_io project with -BaseProject."
}
$base = (Resolve-Path -LiteralPath $BaseProject).Path

$baseEntries = @('.project', '.cproject', 'Build', 'Configuration', 'Generated', 'Library', 'Static_Code')
foreach ($entry in $baseEntries) {
    if (-not (Test-Path -LiteralPath (Join-Path $base $entry))) {
        throw "Missing base project entry: $entry in $base"
    }
}

[xml]$projectDescription = Get-Content -Raw -LiteralPath (Join-Path $base '.project')
if ($projectDescription.projectDescription.name -cne $projectName) {
    throw "Wrong base project. Expected Eclipse project name $projectName."
}

$overlay = [ordered]@{
    'src\HeatingDial.c' = 'Static_Code\App_Code\HeatingDial.c'
    'src\SHControl.c' = 'Static_Code\App_Code\SHControl.c'
    'src\SeatHeating.c' = 'Static_Code\App_Code\SeatHeating.c'
    'config\App_SeatHeating.arxml' = 'Configuration\System\Swcd_App\App_SeatHeating.arxml'
}
$modelPath = 'config\App_SeatHeating.arxml'
$portfolioModel = [System.IO.File]::ReadAllText((Join-Path $repository $modelPath)) -replace '\r\n', "`n"
$baseModel = [System.IO.File]::ReadAllText((Join-Path $base $overlay[$modelPath])) -replace '\r\n', "`n"
if ($portfolioModel -cne $baseModel) {
    throw 'The application ARXML differs from the base project. Use the matching hot_io base and its generated RTE.'
}

$rteFile = Join-Path $base 'Generated\Bsw_Output\src\Rte.c'
$rte = Get-Content -Raw -LiteralPath $rteFile
foreach ($symbol in @('Re_HeatingDial', 'Re_SHControl', 'Re_SeatHeating', 'Rte_PDAV_IoHwAbP_Led4_1')) {
    if ($rte -notmatch ('\b' + [regex]::Escape($symbol) + '\b')) {
        throw "Generated RTE is missing $symbol. Use the generated files from the matching hot_io project."
    }
}

$buildScript = 'Build\SConstruct'
$construct = [System.IO.File]::ReadAllText((Join-Path $base $buildScript))
$generatorCall = '(?m)^[\t ]*SConscript\(generateScript, exports=\[''env'', \]\)(?=\r?$)'
if ([regex]::Matches($construct, $generatorCall).Count -ne 1) {
    throw 'Unrecognized build entry point. Use the original hot_io SConstruct.'
}

$pythonHome = 'C:\ts_mirr\python\Portable_Python_2.7.6.1\App'
$sconsHome = 'C:\ts_mirr\scons\scons-local-2.3.4'
$codeWarrior = 'C:\ts_mirr\cw_mcu\MCU\PA_Tools\Command_Line_Tools'
$python = Join-Path $pythonHome 'python.exe'
$tools = @($python, (Join-Path $sconsHome 'scons.py'))
$tools += @('mwcceppc.exe', 'mwldeppc.exe', 'mwasmeppc.exe') | ForEach-Object { Join-Path $codeWarrior $_ }
foreach ($tool in $tools) {
    if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) {
        throw "Missing tool: $tool. Install the course toolchain in its expected C:\ts_mirr layout."
    }
}

if (-not (Test-Path -LiteralPath $OutputRoot -PathType Container)) {
    throw "Output root must be an existing directory: $OutputRoot"
}
$output = (Resolve-Path -LiteralPath $OutputRoot).Path
foreach ($protected in @($repository, $base)) {
    $prefix = $protected.TrimEnd('\') + '\'
    if (($output -ieq $protected) -or $output.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose an output root outside the Git checkout and the base project.'
    }
}

# Keep response-file paths short for the legacy CodeWarrior compiler.
$buildId = 'sh-' + [guid]::NewGuid().ToString('N').Substring(0, 12)
$buildRoot = Join-Path $output $buildId
$stagedProject = Join-Path $buildRoot $projectName
$toolTemp = Join-Path $buildRoot 'tmp'
[System.IO.Directory]::CreateDirectory($stagedProject) | Out-Null
[System.IO.Directory]::CreateDirectory($toolTemp) | Out-Null
Write-Host "Base project: $base"
Write-Host "Build project: $stagedProject"

foreach ($entry in $baseEntries) {
    Copy-Item -LiteralPath (Join-Path $base $entry) -Destination $stagedProject -Recurse -Force
}
foreach ($entry in @('.settings', '.pydevproject')) {
    $optionalEntry = Join-Path $base $entry
    if (Test-Path -LiteralPath $optionalEntry) {
        Copy-Item -LiteralPath $optionalEntry -Destination $stagedProject -Recurse -Force
    }
}
foreach ($entry in $overlay.GetEnumerator()) {
    Copy-Item -LiteralPath (Join-Path $repository $entry.Key) -Destination (Join-Path $stagedProject $entry.Value) -Force
}

# The base registers generators as dependencies of Compile. Use its saved generated files.
$compileOnly = [regex]::Replace($construct, $generatorCall, "`t# Use the saved AUTOSAR generated sources for this build.")
[System.IO.File]::WriteAllText((Join-Path $stagedProject $buildScript), $compileOnly)

$buildEnvironment = @{
    PYTHON_HOME = $pythonHome
    SCONS_HOME = $sconsHome
    TEMP = $toolTemp
    TMP = $toolTemp
}
$previousEnvironment = @{}
Push-Location -LiteralPath $stagedProject
try {
    foreach ($variable in $buildEnvironment.Keys) {
        $previousEnvironment[$variable] = [System.Environment]::GetEnvironmentVariable($variable, 'Process')
        [System.Environment]::SetEnvironmentVariable($variable, $buildEnvironment[$variable], 'Process')
    }
    & $python (Join-Path $stagedProject 'Build\site_scons\Build.py') Compile "-j$Jobs"
    if ($LASTEXITCODE -ne 0) {
        throw "Compile failed with exit code $LASTEXITCODE. See $stagedProject\.log\last_build.log."
    }
}
finally {
    foreach ($variable in $previousEnvironment.Keys) {
        [System.Environment]::SetEnvironmentVariable($variable, $previousEnvironment[$variable], 'Process')
    }
    Pop-Location
}

$elf = Join-Path $stagedProject "Debug\$projectName.elf"
$map = Join-Path $stagedProject "Debug\$projectName.map"
$srecord = Join-Path $stagedProject "Debug\$projectName.sre"
foreach ($artifact in @($elf, $map, $srecord)) {
    if (-not (Test-Path -LiteralPath $artifact -PathType Leaf) -or (Get-Item -LiteralPath $artifact).Length -eq 0) {
        throw "Missing or empty fresh build artifact: $artifact"
    }
}
$linkMap = Get-Content -Raw -LiteralPath $map
foreach ($runnable in @('Re_HeatingDial', 'Re_SHControl', 'Re_SeatHeating')) {
    if ($linkMap -notmatch ('\s' + $runnable + '\s+\w+\.o\b')) {
        throw "Link map does not contain an application entry for $runnable."
    }
}

Write-Host "ELF: $elf"
Write-Host "Link map: $map"
Write-Host "S-record: $srecord"
