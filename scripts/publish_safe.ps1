# =====================================================================
# publish_safe.ps1 — Quet bao mat, dong bo catalog va day len GitHub
# Kho dich: https://github.com/TuanAI-GovTech/tuanai-hub.git (main)
# =====================================================================

param(
    [string]$CommitMessage = "",
    [switch]$NonInteractive
)

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $PSScriptRoot
$ExpectedOrigin = "https://github.com/TuanAI-GovTech/tuanai-hub.git"
$MaxSizeBytes = 25 * 1024 * 1024  # 25 MB

Set-Location $RootDir

Write-Host "==============================================================" -ForegroundColor Cyan
Write-Host "  TUAN AI HUB — QUET BAO MAT & DAY WEB LEN GITHUB AN TOAN" -ForegroundColor Cyan
Write-Host "==============================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Dong bo cac tep tu catalog.json
Write-Host "[1/5] Dang dong bo CATALOG.md, CATALOG_AI_INDEX.md, MANIFEST_TONG.json..." -ForegroundColor Yellow
& (Join-Path $PSScriptRoot "sync_catalog.ps1")

# 2. Kiem tra Git & remote origin
Write-Host "[2/5] Dang kiem tra kho Git va nhanh main..." -ForegroundColor Yellow
if (-not (Test-Path (Join-Path $RootDir ".git"))) {
    git init -b main | Out-Null
}

$CurrentOrigin = ""
try {
    $CurrentOrigin = (git remote get-url origin 2>$null).Trim()
} catch {
    $CurrentOrigin = ""
}

if ([string]::IsNullOrWhiteSpace($CurrentOrigin)) {
    git remote add origin $ExpectedOrigin
} elseif ($CurrentOrigin -ne $ExpectedOrigin) {
    Write-Host "[CANH BAO] Remote origin hien tai la: $CurrentOrigin" -ForegroundColor Red
    Write-Host "           Kho du kien phai la:       $ExpectedOrigin" -ForegroundColor Red
    exit 1
}

# Dam bao dang o nhanh main
$CurrentBranch = (git branch --show-current 2>$null)
if ([string]::IsNullOrWhiteSpace($CurrentBranch)) {
    git checkout -B main | Out-Null
} elseif ($CurrentBranch.Trim() -ne "main") {
    git checkout -B main | Out-Null
}

# 3. Kiem tra file bi cam (KTCS_BI_MAT_CA_NHAN/ va file > 25MB)
Write-Host "[3/5] Dang kiem tra thu muc bi mat va dung luong file (>25MB)..." -ForegroundColor Yellow

$TrackedAndUntracked = @(git ls-files --cached --others --exclude-standard)
$Violations = @()

foreach ($Rel in $TrackedAndUntracked) {
    if ([string]::IsNullOrWhiteSpace($Rel)) { continue }
    $NormRel = $Rel -replace '\\', '/'
    if ($NormRel -match '(^|/)KTCS_BI_MAT_CA_NHAN(/|$)') {
        $Violations += "CHẶN THƯ MỤC BÍ MẬT: $NormRel"
        continue
    }

    $FullFile = Join-Path $RootDir $Rel
    if (Test-Path -Path $FullFile -PathType Leaf) {
        $Info = Get-Item $FullFile
        if ($Info.Length -gt $MaxSizeBytes) {
            $SizeMB = [Math]::Round($Info.Length / 1MB, 2)
            $Violations += "CHẶN FILE NẶNG >25MB: $NormRel ($SizeMB MB)"
        }
    }
}

# 4. Quet bao mat API key / Token / Mat khau / Private key
Write-Host "[4/5] Dang quet bao mat (API key, token, mat khau, private key)..." -ForegroundColor Yellow

$TextExtensions = @(".html", ".htm", ".css", ".js", ".json", ".md", ".txt", ".ps1", ".bat", ".yml", ".yaml", ".xml", ".svg", ".csv")
$SecretPatterns = @(
    @{ Name = "Google/Gemini API Key"; Regex = 'AIza[0-9A-Za-z\-_]{35}' },
    @{ Name = "OpenAI API Key";        Regex = 'sk-(?:proj-)?[A-Za-z0-9\-_]{20,}' },
    @{ Name = "GitHub Token";          Regex = '(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}' },
    @{ Name = "AWS Access Key";        Regex = 'AKIA[0-9A-Z]{16}' },
    @{ Name = "Slack Token";           Regex = 'xox[baprs]-[0-9A-Za-z\-]{10,}' },
    @{ Name = "Private Key Block";     Regex = '-----BEGIN (?:RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----' },
    @{ Name = "Hardcoded Secret/Pass"; Regex = '(?i)(?:api_key|apikey|secret_key|access_token|password|passwd|mat_khau)\s*[:=]\s*["''][^"'']{6,}["'']' }
)

foreach ($Rel in $TrackedAndUntracked) {
    if ([string]::IsNullOrWhiteSpace($Rel)) { continue }
    $NormRel = $Rel -replace '\\', '/'
    # Bo qua chinh file script quet mau regex nay
    if ($NormRel -eq "scripts/publish_safe.ps1") { continue }

    $FullFile = Join-Path $RootDir $Rel
    if (-not (Test-Path -Path $FullFile -PathType Leaf)) { continue }

    $Ext = [System.IO.Path]::GetExtension($FullFile).ToLowerInvariant()
    if ($TextExtensions -notcontains $Ext) { continue }

    $Lines = Get-Content -Path $FullFile -Encoding UTF8 -ErrorAction SilentlyContinue
    if (-not $Lines) { continue }

    for ($i = 0; $i -lt $Lines.Count; $i++) {
        $LineText = $Lines[$i]
        foreach ($Rule in $SecretPatterns) {
            if ($LineText -match $Rule.Regex) {
                $Violations += "NGHI LỘ BÍ MẬT [$($Rule.Name)] tại $NormRel dòng $($i + 1)"
            }
        }
    }
}

if ($Violations.Count -gt 0) {
    Write-Host ""
    Write-Host "================ DUNG KHAN CAP — PHAT HIEN RUI RO ================" -ForegroundColor Red
    foreach ($v in $Violations) {
        Write-Host "  - $v" -ForegroundColor Red
    }
    Write-Host "==================================================================" -ForegroundColor Red
    Write-Host "Da CHAN day len GitHub de bao ve du lieu cua anh. Hay xu ly roi chay lai." -ForegroundColor Yellow
    exit 1
}

Write-Host "      [AN TOAN] Khong phat hien API key, mat khau, thu muc bi mat hay file >25MB." -ForegroundColor Green

# 5. Stage, Commit va Push len main
Write-Host "[5/5] Dang dong goi va day len GitHub ($ExpectedOrigin)..." -ForegroundColor Yellow

# Kiem tra git user.name va user.email (dat local neu may chua cau hinh)
$GitUser = (git config user.name 2>$null)
$GitEmail = (git config user.email 2>$null)
if ([string]::IsNullOrWhiteSpace($GitUser)) {
    git config user.name "Khuc Van Tuan (Tuan AI)"
}
if ([string]::IsNullOrWhiteSpace($GitEmail)) {
    git config user.email "tuanai-govtech@users.noreply.github.com"
}

git add -A

$PendingChanges = git status --porcelain
if ([string]::IsNullOrWhiteSpace($PendingChanges)) {
    Write-Host "[INFO] Khong co thay doi moi can commit. Kiem tra dong bo voi remote main..." -ForegroundColor Cyan
} else {
    if ([string]::IsNullOrWhiteSpace($CommitMessage)) {
        if (-not $NonInteractive) {
            $UserMsg = Read-Host "Nhap ghi chu cap nhat (hoac nhan Enter de dung mac dinh)"
            $CommitMessage = $UserMsg
        }
    }
    if ([string]::IsNullOrWhiteSpace($CommitMessage)) {
        $CommitMessage = "Cap nhat Sieu Thi Cong Cu Tuan AI ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))"
    }
    git commit -m $CommitMessage
}

git push -u origin main

Write-Host ""
Write-Host "==============================================================" -ForegroundColor Green
Write-Host "  THANH CONG! DA DAY WEB AN TOAN LEN GITHUB (NHANH main)" -ForegroundColor Green
Write-Host "  Kho GitHub : https://github.com/TuanAI-GovTech/tuanai-hub" -ForegroundColor Cyan
Write-Host "  GitHub Pages: https://tuanai-govtech.github.io/tuanai-hub/" -ForegroundColor Cyan
Write-Host "==============================================================" -ForegroundColor Green
