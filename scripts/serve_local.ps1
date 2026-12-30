# =====================================================================
# serve_local.ps1 — May chu web cuc bo thuan PowerShell (khong can Node.js)
# =====================================================================

param(
    [int]$Port = 8080,
    [string]$RootDir = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = "Stop"

$MimeTypes = @{
    ".html" = "text/html; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".md"   = "text/markdown; charset=utf-8"
    ".txt"  = "text/plain; charset=utf-8"
    ".svg"  = "image/svg+xml"
    ".png"  = "image/png"
    ".jpg"  = "image/jpeg"
    ".jpeg" = "image/jpeg"
    ".webp" = "image/webp"
    ".ico"  = "image/x-icon"
}

$Listener = New-Object System.Net.HttpListener
$Prefix = "http://127.0.0.1:$Port/"
$Listener.Prefixes.Add($Prefix)
$Listener.Start()

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  TUAN AI HUB — MAY CHU XEM THU CUC BO (CPU-ONLY)" -ForegroundColor Cyan
Write-Host "  Dia chi: $Prefix" -ForegroundColor Green
Write-Host "  Thu muc: $RootDir" -ForegroundColor Gray
Write-Host "  Dong cua so nay hoac nhan Ctrl+C de tat may chu." -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

Start-Process $Prefix

try {
    while ($Listener.IsListening) {
        $Context = $Listener.GetContext()
        $Request = $Context.Request
        $Response = $Context.Response

        $RelPath = [System.Uri]::UnescapeDataString($Request.Url.AbsolutePath.TrimStart('/'))
        if ([string]::IsNullOrWhiteSpace($RelPath)) {
            $RelPath = "index.html"
        }

        $FullPath = [System.IO.Path]::GetFullPath((Join-Path $RootDir $RelPath))
        $SafeRoot = [System.IO.Path]::GetFullPath($RootDir)

        if (-not $FullPath.StartsWith($SafeRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
            $Response.StatusCode = 403
            $Response.Close()
            continue
        }

        if (Test-Path -Path $FullPath -PathType Leaf) {
            $Ext = [System.IO.Path]::GetExtension($FullPath).ToLowerInvariant()
            $ContentType = if ($MimeTypes.ContainsKey($Ext)) { $MimeTypes[$Ext] } else { "application/octet-stream" }
            $Bytes = [System.IO.File]::ReadAllBytes($FullPath)
            $Response.ContentType = $ContentType
            $Response.ContentLength64 = $Bytes.Length
            $Response.StatusCode = 200
            $Response.OutputStream.Write($Bytes, 0, $Bytes.Length)
        } else {
            $Response.StatusCode = 404
            $Msg = [System.Text.Encoding]::UTF8.GetBytes("404 - Khong tim thay tep")
            $Response.ContentType = "text/plain; charset=utf-8"
            $Response.ContentLength64 = $Msg.Length
            $Response.OutputStream.Write($Msg, 0, $Msg.Length)
        }
        $Response.Close()
    }
} finally {
    $Listener.Stop()
    $Listener.Close()
}
