$ErrorActionPreference = "Stop"

# Resolve the actual Desktop folder using .NET Unicode-aware APIs.
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$page = Join-Path $root "index.html"
$icon = Join-Path $root "krebis_logo.ico"
$desktop = [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)

if ([string]::IsNullOrWhiteSpace($desktop)) {
    throw "Windows-მა Desktop საქაღალდის მისამართი ვერ დააბრუნა."
}
if (-not (Test-Path -LiteralPath $desktop)) {
    New-Item -ItemType Directory -Path $desktop -Force | Out-Null
}

# WScript.Shell's shortcut API can mishandle Georgian characters in the .lnk
# filename on some Windows code pages. Create with an ASCII temp name first.
$tempLink = Join-Path $env:TEMP ("krebis-shortcut-" + [Guid]::NewGuid().ToString("N") + ".lnk")
$finalLink = Join-Path $desktop "Krebis.lnk"

$browser = $null
$programFilesX86 = [Environment]::GetEnvironmentVariable("ProgramFiles(x86)")
$candidates = @(
    (Join-Path $env:ProgramFiles "Microsoft\Edge\Application\msedge.exe"),
    (Join-Path $programFilesX86 "Microsoft\Edge\Application\msedge.exe"),
    (Join-Path $env:ProgramFiles "Google\Chrome\Application\chrome.exe"),
    (Join-Path $programFilesX86 "Google\Chrome\Application\chrome.exe"),
    (Join-Path $env:LOCALAPPDATA "Microsoft\Edge\Application\msedge.exe"),
    (Join-Path $env:LOCALAPPDATA "Google\Chrome\Application\chrome.exe")
)
foreach ($candidate in $candidates) {
    if (-not [string]::IsNullOrWhiteSpace($candidate) -and (Test-Path -LiteralPath $candidate)) {
        $browser = $candidate
        break
    }
}

try {
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($tempLink)

    if ($browser) {
        $shortcut.TargetPath = $browser
        $shortcut.Arguments = '--app="' + ([System.Uri]$page).AbsoluteUri + '"'
    } else {
        # Windows opens the HTML file with its registered default browser.
        $shortcut.TargetPath = $page
    }

    $shortcut.WorkingDirectory = $root
    if (Test-Path -LiteralPath $icon) {
        $shortcut.IconLocation = $icon
    }
    $shortcut.Description = "Krebis reporting app"
    $shortcut.Save()

    # .NET File.Move handles Unicode destination paths reliably.
    if (Test-Path -LiteralPath $finalLink) {
        Remove-Item -LiteralPath $finalLink -Force
    }
    [System.IO.File]::Move($tempLink, $finalLink)

    # Give the shortcut a friendly Georgian name using Unicode-aware .NET.
    $georgianLink = Join-Path $desktop "კრების აღრიცხვა.lnk"
    if (Test-Path -LiteralPath $georgianLink) {
        Remove-Item -LiteralPath $georgianLink -Force
    }
    [System.IO.File]::Move($finalLink, $georgianLink)

    Write-Host "Desktop shortcut created:"
    Write-Host $georgianLink
}
finally {
    if (Test-Path -LiteralPath $tempLink) {
        Remove-Item -LiteralPath $tempLink -Force
    }
}
