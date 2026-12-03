# ==========================================
# Suzerain Unbound - Automated Release Build
# ==========================================

$version = "1.9.0-beta.1"
$modName = "SuzerainUnbound"

# Paths
$dllFiles = "bin\Release\net6.0\*.dll"
$assetsDir = "ReleaseAssets"
$outputDir = "Releases"
$stagingDir = "$outputDir\Staging"

# Configuration File Name
$configFile = "com.onehalf.suzerainunbound.cfg"

# As of v1.8.0 the DLLs ship inside BepInEx\plugins\$modName instead of loose in
# plugins, which keeps our dependencies from colliding with other plugins' copies
# and gives the Custom Asset Loader an AssetMods folder to live in.
# Compress-Archive drops empty directories, so the readme is what makes the empty
# AssetMods folder survive zipping.
$assetModsReadme = "README_Asset_Mods.txt"

# Suzerain build 215 runs on Unity 6000.3.27, which the BepInEx server has no base
# libraries for, so a fresh install fails on first launch with a 404. Point BepInEx at
# the closest version it does have. Set this to "" to go back to the BepInEx default once
# https://unity.bepinex.dev/libraries/6000.3.27.zip exists.
$unityLibsUrl = "https://unity.bepinex.dev/libraries/6000.3.26.zip"

Write-Host "Starting build process for v$version..." -ForegroundColor Cyan

# 1. Compile a fresh Release DLL
Write-Host "Compiling project..."
dotnet build -c Release
if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed! Aborting." -ForegroundColor Red
    Pause
    exit
}

# 2. Prepare Directories
if (Test-Path $stagingDir) { Remove-Item -Recurse -Force $stagingDir }
if (!(Test-Path $outputDir)) { New-Item -ItemType Directory -Path $outputDir | Out-Null }
New-Item -ItemType Directory -Path $stagingDir | Out-Null

# ==========================================
# BUILD 1: PLUGIN ONLY
# ==========================================
Write-Host "Packaging Plugin-Only Build..."
$pluginDir = "$stagingDir\PluginOnly"
$pluginModDir = "$pluginDir\$modName"
New-Item -ItemType Directory -Path "$pluginModDir\AssetMods" -Force | Out-Null

# Copy ALL DLLs into the mod's own subfolder, and the Config alongside it
Copy-Item $dllFiles -Destination $pluginModDir
Copy-Item "$assetsDir\$assetModsReadme" -Destination "$pluginModDir\AssetMods"
Copy-Item "$assetsDir\$configFile" -Destination $pluginDir

# Read the README, replace the {{VERSION}} tag, and write it to the staging folder
(Get-Content "$assetsDir\README_PluginOnly.txt") -replace "\{\{VERSION\}\}", $version | Set-Content "$pluginDir\README.txt" -Encoding UTF8

# Zip it
$pluginZip = "$outputDir\${modName}_v${version}_PluginOnly.zip"
if (Test-Path $pluginZip) { Remove-Item $pluginZip -Force }
Compress-Archive -Path "$pluginDir\*" -DestinationPath $pluginZip -Force


# ==========================================
# BUILD 2: WITH MODLOADER
# ==========================================
Write-Host "Packaging With Modloader Build..."
$bundleDir = "$stagingDir\WithModloader"

# Find the newest BepInEx zip in the ReleaseAssets folder
$bepinexZips = Get-ChildItem -Path $assetsDir -Filter "BepInEx-Unity.IL2CPP*.zip" | Sort-Object LastWriteTime -Descending
if ($bepinexZips.Count -eq 0) {
    Write-Host "ERROR: Could not find a BepInEx zip file in the $assetsDir folder!" -ForegroundColor Red
    Pause
    exit
}
$bepinexZip = $bepinexZips[0]

Write-Host "Extracting $($bepinexZip.Name)... (This might take a few seconds)"
Expand-Archive -Path $bepinexZip.FullName -DestinationPath $bundleDir -Force

# Delete changelog.txt from the bundle
$changelogPath = "$bundleDir\changelog.txt"
if (Test-Path $changelogPath) { Remove-Item $changelogPath -Force }

# Ensure BepInEx folders exist (Extracting a fresh zip doesn't create empty folders)
$pluginsPath = "$bundleDir\BepInEx\plugins"
$configPath = "$bundleDir\BepInEx\config"
if (!(Test-Path $pluginsPath)) { New-Item -ItemType Directory -Path $pluginsPath | Out-Null }
if (!(Test-Path $configPath)) { New-Item -ItemType Directory -Path $configPath | Out-Null }

# Copy Mod Files
$bundleModDir = "$pluginsPath\$modName"
New-Item -ItemType Directory -Path "$bundleModDir\AssetMods" -Force | Out-Null
Copy-Item $dllFiles -Destination $bundleModDir
Copy-Item "$assetsDir\$assetModsReadme" -Destination "$bundleModDir\AssetMods"
Copy-Item "$assetsDir\$configFile" -Destination $configPath

# BepInEx fills in the rest of its config file with defaults on first launch
if ($unityLibsUrl) {
    Set-Content "$configPath\BepInEx.cfg" -Value "[IL2CPP]", "", "UnityBaseLibrariesSource = $unityLibsUrl" -Encoding ASCII
}

# Read the README, replace the {{VERSION}} tag, and write it
(Get-Content "$assetsDir\README_WithModloader.txt") -replace "\{\{VERSION\}\}", $version | Set-Content "$bundleDir\README.txt" -Encoding UTF8

# Zip it
$bundleZip = "$outputDir\${modName}_v${version}_WithModloader.zip"
if (Test-Path $bundleZip) { Remove-Item $bundleZip -Force }
Compress-Archive -Path "$bundleDir\*" -DestinationPath $bundleZip -Force


# ==========================================
# CLEANUP
# ==========================================
Remove-Item -Recurse -Force $stagingDir
Write-Host "Build Complete! Files saved to the '$outputDir' folder." -ForegroundColor Green
Pause