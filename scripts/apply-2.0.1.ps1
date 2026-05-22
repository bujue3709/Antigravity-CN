<#
.SYNOPSIS
    Apply or restore Antigravity 2.0.1 Chinese UI localization.

.DESCRIPTION
    This script adapts the 2.0.0 localization approach to the 2.0.1 layout,
    where resources\app\out no longer exists. It fetches the current local
    /main.js bundle, generates %APPDATA%\Antigravity\zh_cn_ui_main.js, applies
    shell translations, then patches app.asar so Electron redirects only
    https://127.0.0.1:*/main.js to the translated bundle. The optional DOM
    fallback injects a runtime translator into preload.js.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -Restore
#>
[CmdletBinding()]
param(
    [switch]$Restore,
    [switch]$ShellOnly,
    [switch]$EnableDomFallback,
    [switch]$NoProcessPrompt,
    [string]$AntigravityPath = "$env:LOCALAPPDATA\Programs\antigravity",
    [string]$MainJsUrl,
    [string]$MainJsPath,
    [int]$StartupTimeoutSeconds = 45
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$WorkDir = Join-Path $ProjectRoot "work"
$BackupDir = Join-Path $ProjectRoot "backups"
$ReleaseDir = Join-Path $ProjectRoot "releases"
$StatePath = Join-Path $ReleaseDir "install-state-2.0.1.json"
$AppAsar = Join-Path $AntigravityPath "resources\app.asar"
$ExePath = Join-Path $AntigravityPath "Antigravity.exe"
$UserDataDir = Join-Path $env:APPDATA "Antigravity"
$TranslatedMainJs = Join-Path $UserDataDir "zh_cn_ui_main.js"

function New-ProjectDirs {
    New-Item -ItemType Directory -Force -Path $WorkDir, $BackupDir, $ReleaseDir, $UserDataDir | Out-Null
}

function Get-Sha256OrNull {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $null
    }
    if (Test-Path -LiteralPath $Path) {
        return (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash.ToUpperInvariant()
    }
    return $null
}

function Get-AntigravityVersion {
    if (Test-Path -LiteralPath $ExePath) {
        return (Get-Item -LiteralPath $ExePath).VersionInfo.FileVersion
    }
    return $null
}

function Assert-Install {
    if (-not (Test-Path -LiteralPath $ExePath)) {
        throw "Antigravity.exe not found: $ExePath"
    }
    if (-not (Test-Path -LiteralPath $AppAsar)) {
        throw "app.asar not found: $AppAsar"
    }
}

function Stop-Antigravity {
    $processes = Get-Process -Name "Antigravity" -ErrorAction SilentlyContinue
    if (-not $processes) {
        return
    }

    if ($NoProcessPrompt) {
        throw "Antigravity is running. Close it before applying localization."
    }

    Write-Warning "Antigravity is running and must be closed before patching app.asar."
    $choice = Read-Host "Stop Antigravity now? (y/N)"
    if ($choice -ne "y" -and $choice -ne "Y") {
        throw "Cancelled because Antigravity is still running."
    }

    $processes | Stop-Process -Force
    Start-Sleep -Seconds 2
}

function Test-MainJsUrl {
    param([string]$Url)
    $probe = Join-Path $WorkDir "main.probe.js"
    if (Test-Path -LiteralPath $probe) {
        Remove-Item -LiteralPath $probe -Force
    }

    & curl.exe -k -L --fail --silent --show-error $Url -o $probe
    $ok = ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $probe) -and ((Get-Item -LiteralPath $probe).Length -gt 100000))
    if (Test-Path -LiteralPath $probe) {
        Remove-Item -LiteralPath $probe -Force
    }
    return $ok
}

function Get-LoggedMainJsUrls {
    $mainLog = Join-Path $UserDataDir "logs\main.log"
    if (-not (Test-Path -LiteralPath $mainLog)) {
        return @()
    }

    $content = Get-Content -LiteralPath $mainLog -Raw -ErrorAction SilentlyContinue
    $matches = [regex]::Matches($content, "https://127\.0\.0\.1:(\d+)/")
    $urls = New-Object System.Collections.Generic.List[string]
    foreach ($match in $matches) {
        $urls.Add("$($match.Value.TrimEnd('/'))/main.js")
    }
    return @($urls | Select-Object -Unique)
}

function Resolve-MainJsUrl {
    if ($MainJsUrl) {
        if (Test-MainJsUrl $MainJsUrl) {
            return $MainJsUrl
        }
        throw "Unable to download main.js from provided URL: $MainJsUrl"
    }

    foreach ($url in (Get-LoggedMainJsUrls | Select-Object -Last 10)) {
        if (Test-MainJsUrl $url) {
            return $url
        }
    }

    Write-Host "Starting Antigravity to discover the local UI bundle..." -ForegroundColor Yellow
    Start-Process -FilePath $ExePath | Out-Null

    $deadline = (Get-Date).AddSeconds($StartupTimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 2
        foreach ($url in (Get-LoggedMainJsUrls | Select-Object -Last 10)) {
            if (Test-MainJsUrl $url) {
                return $url
            }
        }
    }

    throw "Could not discover a reachable https://127.0.0.1:<port>/main.js within $StartupTimeoutSeconds seconds."
}

function Save-CurrentMainJs {
    if ($MainJsPath) {
        if (-not (Test-Path -LiteralPath $MainJsPath)) {
            throw "Provided MainJsPath not found: $MainJsPath"
        }
        return (Resolve-Path -LiteralPath $MainJsPath).Path
    }

    $url = Resolve-MainJsUrl
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $target = Join-Path $WorkDir "ui_main.$stamp.js"
    Write-Host "Downloading UI bundle: $url" -ForegroundColor White
    & curl.exe -k -L --fail --silent --show-error $url -o $target
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $target)) {
        throw "Failed to download UI bundle from $url"
    }
    return $target
}

function Invoke-UiTranslation {
    param([string]$InputPath)

    $translator = Join-Path $PSScriptRoot "translate_ui.py"
    if (-not (Test-Path -LiteralPath $translator)) {
        throw "Translator not found: $translator"
    }

    Write-Host "Generating translated bundle..." -ForegroundColor White
    & python $translator --input $InputPath
    if ($LASTEXITCODE -ne 0) {
        throw "translate_ui.py failed."
    }
    if (-not (Test-Path -LiteralPath $TranslatedMainJs)) {
        throw "Translated bundle was not created: $TranslatedMainJs"
    }

    & node --check $TranslatedMainJs
    if ($LASTEXITCODE -ne 0) {
        throw "Generated translated bundle failed node --check."
    }
}

function Invoke-AsarPack {
    param(
        [string]$SourceDir,
        [string]$TargetAsar
    )

    $tmpAsar = "$TargetAsar.tmp"
    if (Test-Path -LiteralPath $tmpAsar) {
        Remove-Item -LiteralPath $tmpAsar -Force
    }

    & npx --yes asar pack $SourceDir $tmpAsar
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $tmpAsar)) {
        throw "Failed to pack app.asar."
    }

    Copy-Item -LiteralPath $tmpAsar -Destination $TargetAsar -Force
    Remove-Item -LiteralPath $tmpAsar -Force
}

function Set-FileText {
    param(
        [string]$Path,
        [string]$Content
    )
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

function Apply-ShellTranslations {
    param([string]$ExtractDir)

    $menuPath = Join-Path $ExtractDir "dist\menu.js"
    if (Test-Path -LiteralPath $menuPath) {
        $content = Get-Content -LiteralPath $menuPath -Raw -Encoding UTF8
        $content = $content.Replace("'New Window'", "'新建窗口'")
        $content = $content.Replace("'Docs'", "'使用文档'")
        $content = $content.Replace("label: 'Docs'", "label: '使用文档'")
        $content = $content.Replace("label: 'New Window'", "label: '新建窗口'")
        Set-FileText -Path $menuPath -Content $content
        Write-Host "  Applied shell translation: dist/menu.js" -ForegroundColor Green
    }

    $mainPath = Join-Path $ExtractDir "dist\main.js"
    if (Test-Path -LiteralPath $mainPath) {
        $content = Get-Content -LiteralPath $mainPath -Raw -Encoding UTF8
        $content = $content.Replace("'No agents running'", "'没有运行中的智能体'")
        $content = $content.Replace("label: 'No agents running'", "label: '没有运行中的智能体'")
        $content = $content.Replace("'Quit'", "'退出'")
        $content = $content.Replace("label: 'Quit'", "label: '退出'")
        $content = $content -replace '`Open \$\{electron_1\.app\.getName\(\)\}`', '`打开 ${electron_1.app.getName()}`'
        $content = $content -replace "buttons:\s*\[\s*'Cancel'\s*,\s*'退出'\s*\]", "buttons: ['取消', '退出']"
        $content = $content -replace "title:\s*'Confirm Quit'", "title: '确认退出'"
        $content = $content -replace "message:\s*'Are you sure you want to quit\?'", "message: '你确定要退出吗？'"
        $content = $content -replace "detail:\s*'There may be agents or background tasks running\.'", "detail: '可能还有智能体或后台任务在运行。'"
        Set-FileText -Path $mainPath -Content $content
        Write-Host "  Applied shell translation: dist/main.js" -ForegroundColor Green
    }

    $trayPath = Join-Path $ExtractDir "dist\tray.js"
    if (Test-Path -LiteralPath $trayPath) {
        $content = Get-Content -LiteralPath $trayPath -Raw -Encoding UTF8
        $content = $content -replace "countItem\.label\s*=\s*\(count\s*>\s*0\s*\?\s*`\$\{count\}`\s*:\s*'No'\)\s*\+\s*' agent'\s*\+\s*\(count\s*===\s*1\s*\?\s*''\s*:\s*'s'\)\s*\+\s*' running';", "countItem.label = (count > 0 ? `${count} 个智能体运行中` : '没有运行中的智能体');"
        Set-FileText -Path $trayPath -Content $content
        Write-Host "  Applied shell translation: dist/tray.js" -ForegroundColor Green
    }

    $updaterPath = Join-Path $ExtractDir "dist\updater.js"
    if (Test-Path -LiteralPath $updaterPath) {
        $content = Get-Content -LiteralPath $updaterPath -Raw -Encoding UTF8
        $content = $content.Replace('"Check for Updates"', '"检查更新"')
        $content = $content.Replace('"Checking for Updates..."', '"正在检查更新..."')
        $content = $content.Replace('"Downloading Update..."', '"正在下载更新..."')
        $content = $content.Replace('"Restart to Update"', '"重启以应用更新"')
        $content = $content.Replace("'Check for Updates'", "'检查更新'")
        $content = $content.Replace("'No updates available'", "'当前已是最新版本'")
        $content = $content.Replace("message: 'No updates available'", "message: '当前已是最新版本'")
        Set-FileText -Path $updaterPath -Content $content
        Write-Host "  Applied shell translation: dist/updater.js" -ForegroundColor Green
    }

    $wizardPath = Join-Path $ExtractDir "dist\ideInstall\wizardHtml.js"
    if (Test-Path -LiteralPath $wizardPath) {
        $content = Get-Content -LiteralPath $wizardPath -Raw -Encoding UTF8
        $content = $content.Replace("<title>Welcome to Antigravity</title>", "<title>欢迎使用 Antigravity</title>")
        $content = $content.Replace("Setting up…", "正在设置...")
        $content = $content.Replace("Welcome to the new Antigravity!", "欢迎使用全新的 Antigravity！")
        $content = $content.Replace("Download the Antigravity IDE", "下载 Antigravity IDE")
        $content = $content.Replace("Explore the new Antigravity", "探索全新的 Antigravity")
        $content = $content.Replace("Antigravity has been redesigned to put agents first with new capabilities. If you'd still like a code editor, you can download it as a separate app named <b>Antigravity IDE</b>.", "Antigravity 经过重新设计，以智能体为核心并赋予了全新能力。如果您仍需要代码编辑器，可以将其作为独立应用下载，名为 <b>Antigravity IDE</b>。")
        Set-FileText -Path $wizardPath -Content $content
        Write-Host "  Applied shell translation: dist/ideInstall/wizardHtml.js" -ForegroundColor Green
    }
}

function Add-DomFallback {
    param([string]$ExtractDir)

    $preloadPath = Join-Path $ExtractDir "dist\preload.js"
    $domTranslatorPath = Join-Path $ProjectRoot "patches\domTranslator.js"
    if (-not (Test-Path -LiteralPath $preloadPath)) {
        throw "preload.js not found in extracted app.asar."
    }
    if (-not (Test-Path -LiteralPath $domTranslatorPath)) {
        throw "DOM translator patch not found: $domTranslatorPath"
    }

    $content = Get-Content -LiteralPath $preloadPath -Raw -Encoding UTF8
    if ($content.Contains("// === Antigravity Injected DOM Translator ===")) {
        Write-Host "  DOM fallback already present in dist/preload.js" -ForegroundColor Yellow
        return
    }

    $translator = Get-Content -LiteralPath $domTranslatorPath -Raw -Encoding UTF8
    Set-FileText -Path $preloadPath -Content ($content + "`n" + $translator)
    Write-Host "  Applied experimental DOM fallback: dist/preload.js" -ForegroundColor Green
}

function Patch-AppAsar {
    param(
        [bool]$ApplyBundleUi,
        [bool]$ApplyDomFallback
    )

    $patchPath = Join-Path $ProjectRoot "patches\customScheme.ai-ui.js"
    if ($ApplyBundleUi -and -not (Test-Path -LiteralPath $patchPath)) {
        throw "Patch template not found: $patchPath"
    }

    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $backupAsar = Join-Path $BackupDir "app.asar.$stamp.bak"
    Copy-Item -LiteralPath $AppAsar -Destination $backupAsar -Force

    $extractDir = Join-Path $WorkDir "app.asar.extracted"
    if (Test-Path -LiteralPath $extractDir) {
        Remove-Item -LiteralPath $extractDir -Recurse -Force
    }

    Write-Host "Extracting app.asar..." -ForegroundColor White
    & npx --yes asar extract $AppAsar $extractDir
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to extract app.asar."
    }

    Apply-ShellTranslations -ExtractDir $extractDir

    if ($ApplyBundleUi) {
        $targetCustomScheme = Join-Path $extractDir "dist\customScheme.js"
        if (-not (Test-Path -LiteralPath $targetCustomScheme)) {
            throw "customScheme.js not found in extracted app.asar."
        }
        Copy-Item -LiteralPath $patchPath -Destination $targetCustomScheme -Force
        Write-Host "  Applied bundle UI redirect: dist/customScheme.js" -ForegroundColor Green
    }

    if ($ApplyDomFallback) {
        Add-DomFallback -ExtractDir $extractDir
    }

    Write-Host "Repacking patched app.asar..." -ForegroundColor White
    Invoke-AsarPack -SourceDir $extractDir -TargetAsar $AppAsar

    return $backupAsar
}

function Write-State {
    param(
        [string]$Mode,
        [string]$Reason,
        [string]$MainJsSource,
        [string]$BackupAsar
    )

    $state = [ordered]@{
        mode = $Mode
        reason = $Reason
        writtenAt = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssK")
        antigravityPath = $AntigravityPath
        antigravityVersion = Get-AntigravityVersion
        appAsarSha256 = Get-Sha256OrNull $AppAsar
        translatedMainJs = $TranslatedMainJs
        translatedMainJsSha256 = Get-Sha256OrNull $TranslatedMainJs
        mainJsSource = $MainJsSource
        mainJsSourceSha256 = Get-Sha256OrNull $MainJsSource
        backupAsar = $BackupAsar
    }
    $state | ConvertTo-Json -Depth 5 | Out-File -LiteralPath $StatePath -Encoding UTF8
}

function Restore-AppAsar {
    if (-not (Test-Path -LiteralPath $StatePath)) {
        throw "No install state found: $StatePath"
    }

    $state = Get-Content -LiteralPath $StatePath -Raw -Encoding UTF8 | ConvertFrom-Json
    $backupAsar = $state.backupAsar
    if (-not $backupAsar -or -not (Test-Path -LiteralPath $backupAsar)) {
        throw "Backup app.asar not found: $backupAsar"
    }

    Stop-Antigravity
    Copy-Item -LiteralPath $backupAsar -Destination $AppAsar -Force
    Write-State -Mode "restored" -Reason "Restored app.asar from backup" -MainJsSource $state.mainJsSource -BackupAsar $backupAsar
    Write-Host "Restored app.asar from: $backupAsar" -ForegroundColor Green
}

Write-Host "=== Antigravity 2.0.1 Chinese Localization ===" -ForegroundColor Cyan
New-ProjectDirs
Assert-Install

if ($Restore) {
    Restore-AppAsar
    exit 0
}

$version = Get-AntigravityVersion
if ($version -ne "2.0.1") {
    Write-Warning "Detected Antigravity version $version. This script was written for 2.0.1."
}

$applyBundleUi = -not $ShellOnly
$mainJs = $null

if ($applyBundleUi) {
    $mainJs = Save-CurrentMainJs
    Invoke-UiTranslation -InputPath $mainJs
} else {
    Write-Host "ShellOnly mode: skipping /main.js bundle capture and redirect." -ForegroundColor Yellow
}

Stop-Antigravity
$backup = Patch-AppAsar -ApplyBundleUi $applyBundleUi -ApplyDomFallback ([bool]$EnableDomFallback)

$modeParts = @("stable-shell")
if ($applyBundleUi) { $modeParts += "bundle-ui" }
if ($EnableDomFallback) { $modeParts += "dom-fallback" }
$mode = ($modeParts -join "+")
Write-State -Mode $mode -Reason "Patched app.asar with selected localization layers" -MainJsSource $mainJs -BackupAsar $backup

Write-Host "Localization applied." -ForegroundColor Green
if ($applyBundleUi) {
    Write-Host "Translated bundle: $TranslatedMainJs" -ForegroundColor Green
}
Write-Host "Backup app.asar: $backup" -ForegroundColor Green
if ($applyBundleUi) {
    Write-Host "Start Antigravity and confirm main.log contains: Serving translated AI UI bundle" -ForegroundColor Yellow
}
if ($EnableDomFallback) {
    Write-Host "DOM fallback is experimental. Check code blocks, logs, and model output for unwanted translation." -ForegroundColor Yellow
}
