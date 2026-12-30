# =====================================================================
# sync_catalog.ps1
# Dong bo CATALOG.md, CATALOG_AI_INDEX.md, MANIFEST_TONG.json va
# assets/js/catalog-fallback.js tu nguon chuan catalog.json (UTF-8)
# Khong can Node.js — chay thuan tren Windows PowerShell 5.1+
# =====================================================================

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $PSScriptRoot
$CatalogPath = Join-Path $RootDir "catalog.json"

if (-not (Test-Path $CatalogPath)) {
    Write-Error "Khong tim thay file nguon: $CatalogPath"
    exit 1
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$RawJson = [System.IO.File]::ReadAllText($CatalogPath, [System.Text.Encoding]::UTF8)
$Data = $RawJson | ConvertFrom-Json

$Tools = @($Data.tools | Sort-Object order)
$ToolCount = $Tools.Count
$Brand = $Data.brand
$UpdatedAt = if ($Data.updated_at) { $Data.updated_at } else { (Get-Date -Format "yyyy-MM-dd") }

# 1. Tao CATALOG.md
$CatalogMd = New-Object System.Text.StringBuilder
[void]$CatalogMd.AppendLine("# $($Brand.title) — Danh Mục Công Cụ (CATALOG)")
[void]$CatalogMd.AppendLine("")
[void]$CatalogMd.AppendLine("> **Tác giả:** $($Brand.author)  ")
[void]$CatalogMd.AppendLine("> **Định vị:** $($Brand.role)  ")
[void]$CatalogMd.AppendLine("> **Khẩu hiệu:** `"$($Brand.slogan)`"  ")
[void]$CatalogMd.AppendLine("> **Cập nhật:** $UpdatedAt · **Tổng số công cụ:** $ToolCount")
[void]$CatalogMd.AppendLine("")
[void]$CatalogMd.AppendLine("Tệp này được đồng bộ tự động từ `catalog.json`.")
[void]$CatalogMd.AppendLine("")
[void]$CatalogMd.AppendLine("## Bảng tổng hợp nhanh")
[void]$CatalogMd.AppendLine("")
[void]$CatalogMd.AppendLine("| STT | Mã | Tên công cụ | Nhóm | Chế độ | Tầng | Hiệu quả |")
[void]$CatalogMd.AppendLine("|---:|---|---|---|---|---|---|")

foreach ($t in $Tools) {
    $line = "| $($t.order) | ``$($t.code)`` | **$($t.name)** | $($t.nhom) | $($t.che_do) | $($t.tang) | $($t.time_save) |"
    [void]$CatalogMd.AppendLine($line)
}

[void]$CatalogMd.AppendLine("")
[void]$CatalogMd.AppendLine("## Chi tiết từng công cụ")
[void]$CatalogMd.AppendLine("")

foreach ($t in $Tools) {
    [void]$CatalogMd.AppendLine("### $($t.order). $($t.name) (``$($t.code)``)")
    [void]$CatalogMd.AppendLine("")
    [void]$CatalogMd.AppendLine("- **Nhóm:** $($t.nhom) · **Chế độ:** $($t.che_do) · **Tầng:** $($t.tang)")
    [void]$CatalogMd.AppendLine("- **Đối tượng phù hợp:** $($t.audience)")
    [void]$CatalogMd.AppendLine("- **Tóm tắt:** $($t.summary)")
    [void]$CatalogMd.AppendLine("- **Từ khóa:** $(($t.tags -join ', '))")
    [void]$CatalogMd.AppendLine("")
    [void]$CatalogMd.AppendLine("**Cách dùng nhanh:**")
    $stepIdx = 1
    foreach ($s in $t.steps) {
        [void]$CatalogMd.AppendLine("$stepIdx. $s")
        $stepIdx++
    }
    [void]$CatalogMd.AppendLine("")
    [void]$CatalogMd.AppendLine("``````text")
    [void]$CatalogMd.AppendLine($t.prompt)
    [void]$CatalogMd.AppendLine("``````")
    [void]$CatalogMd.AppendLine("")
}

[void]$CatalogMd.AppendLine("---")
[void]$CatalogMd.AppendLine("$($Brand.footer)")
[System.IO.File]::WriteAllText((Join-Path $RootDir "CATALOG.md"), $CatalogMd.ToString(), $Utf8NoBom)

# 2. Tao CATALOG_AI_INDEX.md (toi uu cho AI / Agent doc & tra cuu nhanh)
$AiIndex = New-Object System.Text.StringBuilder
[void]$AiIndex.AppendLine("# CATALOG_AI_INDEX — Chỉ Mục Tra Cứu Nhanh Cho AI & Trợ Lý")
[void]$AiIndex.AppendLine("")
[void]$AiIndex.AppendLine("- **Site ID:** $($Data.site_id)")
[void]$AiIndex.AppendLine("- **Schema Version:** $($Data.schema_version)")
[void]$AiIndex.AppendLine("- **Updated At:** $UpdatedAt")
[void]$AiIndex.AppendLine("- **Owner:** $($Brand.author)")
[void]$AiIndex.AppendLine("- **Positioning:** $($Brand.role)")
[void]$AiIndex.AppendLine("- **Slogan:** $($Brand.slogan)")
[void]$AiIndex.AppendLine("- **Source of Truth:** ``catalog.json``")
[void]$AiIndex.AppendLine("- **Total Tools:** $ToolCount")
[void]$AiIndex.AppendLine("")
[void]$AiIndex.AppendLine("## Bộ phân loại chuẩn (Taxonomy)")
[void]$AiIndex.AppendLine("")
[void]$AiIndex.AppendLine("- **Nhóm:** $(($Data.filters.nhom -join ' | '))")
[void]$AiIndex.AppendLine("- **Chế độ:** $(($Data.filters.che_do -join ' | '))")
[void]$AiIndex.AppendLine("- **Tầng:** $(($Data.filters.tang -join ' | '))")
[void]$AiIndex.AppendLine("")
[void]$AiIndex.AppendLine("## Danh sách định tuyến công cụ (Tool Routing Index)")
[void]$AiIndex.AppendLine("")

foreach ($t in $Tools) {
    [void]$AiIndex.AppendLine("- **[$($t.code)] $($t.name)** (``id: $($t.id)``)")
    [void]$AiIndex.AppendLine("  - Phân loại: Nhóm=$($t.nhom) | Chế độ=$($t.che_do) | Tầng=$($t.tang)")
    [void]$AiIndex.AppendLine("  - Mục đích: $($t.summary)")
    [void]$AiIndex.AppendLine("  - Đối tượng: $($t.audience)")
    [void]$AiIndex.AppendLine("  - Từ khóa định tuyến: $(($t.tags -join ', '))")
}

[void]$AiIndex.AppendLine("")
[void]$AiIndex.AppendLine("## Quy tắc an toàn kho Public")
[void]$AiIndex.AppendLine("")
[void]$AiIndex.AppendLine("- Tuyệt đối không đưa mật khẩu, API key, token hoặc tài liệu nội bộ cơ quan vào kho.")
[void]$AiIndex.AppendLine("- Thư mục ``KTCS_BI_MAT_CA_NHAN/`` và các tệp video/media >25MB bị chặn bởi ``.gitignore`` và ``Dua_Web_Len_Mang.bat``.")
[System.IO.File]::WriteAllText((Join-Path $RootDir "CATALOG_AI_INDEX.md"), $AiIndex.ToString(), $Utf8NoBom)

# 3. Tao MANIFEST_TONG.json
$GroupCounts = [ordered]@{}
foreach ($g in $Data.filters.nhom) {
    $GroupCounts[$g] = @($Tools | Where-Object { $_.nhom -eq $g }).Count
}
$ModeCounts = [ordered]@{}
foreach ($m in $Data.filters.che_do) {
    $ModeCounts[$m] = @($Tools | Where-Object { $_.che_do -eq $m }).Count
}
$TierCounts = [ordered]@{}
foreach ($tr in $Data.filters.tang) {
    $TierCounts[$tr] = @($Tools | Where-Object { $_.tang -eq $tr }).Count
}

$ToolIndex = @()
foreach ($t in $Tools) {
    $ToolIndex += [ordered]@{
        order   = $t.order
        code    = $t.code
        id      = $t.id
        name    = $t.name
        nhom    = $t.nhom
        che_do  = $t.che_do
        tang    = $t.tang
        tags    = @($t.tags)
    }
}

$ManifestObj = [ordered]@{
    manifest_version = "1.0.0"
    synced_from      = "catalog.json"
    synced_at        = $UpdatedAt
    site_id          = $Data.site_id
    brand            = $Brand
    summary          = [ordered]@{
        total_tools = $ToolCount
        by_nhom     = $GroupCounts
        by_che_do   = $ModeCounts
        by_tang     = $TierCounts
    }
    core_files       = @(
        "index.html",
        "catalog.json",
        "CATALOG.md",
        "CATALOG_AI_INDEX.md",
        "MANIFEST_TONG.json",
        "assets/css/styles.css",
        "assets/js/app.js",
        "assets/js/catalog-fallback.js",
        "Xem_Web_Cua_Toi.bat",
        "Dua_Web_Len_Mang.bat"
    )
    security_policy  = [ordered]@{
        public_safe_only       = $true
        blocked_folder         = "KTCS_BI_MAT_CA_NHAN/"
        max_media_size_mb      = 25
        secret_scan_on_publish = $true
    }
    tools_index      = $ToolIndex
}

$ManifestJson = $ManifestObj | ConvertTo-Json -Depth 8
[System.IO.File]::WriteAllText((Join-Path $RootDir "MANIFEST_TONG.json"), $ManifestJson + "`n", $Utf8NoBom)

# 4. Tao assets/js/catalog-fallback.js (du phong khi mo truc tiep file://)
$JsDir = Join-Path $RootDir "assets\js"
if (-not (Test-Path $JsDir)) {
    New-Item -ItemType Directory -Path $JsDir -Force | Out-Null
}
$FallbackContent = "// Tu dong dong bo tu catalog.json — dung lam du phong khi mo truc tiep qua file://`nwindow.TUANAI_CATALOG_FALLBACK = " + $RawJson.Trim() + ";`n"
[System.IO.File]::WriteAllText((Join-Path $JsDir "catalog-fallback.js"), $FallbackContent, $Utf8NoBom)

Write-Output "[OK] Da dong bo thanh cong: CATALOG.md, CATALOG_AI_INDEX.md, MANIFEST_TONG.json, assets/js/catalog-fallback.js ($ToolCount cong cu)."
