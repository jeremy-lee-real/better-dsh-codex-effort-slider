param(
  [Parameter(Mandatory = $true)][string]$Tag,
  [Parameter(Mandatory = $true)][string]$Title,
  [Parameter(Mandatory = $true)][string]$NotesPath,
  # 用 ';' 分隔的附件路径（-File 调用时数组绑定不可靠）
  [Parameter(Mandatory = $true)][string]$Assets,
  [string]$Repo = "jeremy-lee-real/better-dsh-codex-effort-slider",
  [string]$CredTarget = "git:https://github.com",
  # 目录方只取 release body 的前 4KB；0 = 不限制
  [int]$MaxBytes = 4096
)

$ErrorActionPreference = "Stop"

# ── 0) 发布纪律：正文必须有「更新内容」，且默认不超过 4KB ──
if (-not (Test-Path -LiteralPath $NotesPath)) { Write-Output "NOTES_MISSING"; exit 6 }
$raw = Get-Content -LiteralPath $NotesPath -Raw -Encoding utf8
if ($raw -notmatch '(?m)^##\s*更新内容\s*$') {
    Write-Output "NOTES_WITHOUT_UPDATE_SECTION"
    Write-Output "发布纪律：notes 第一段必须是 '## 更新内容'（插件市场的 What changed 就取这段）。见 RELEASING.md。"
    exit 7
}
$bodyBytes = [System.Text.Encoding]::UTF8.GetByteCount($raw)
if ($MaxBytes -gt 0 -and $bodyBytes -gt $MaxBytes) {
    Write-Output ("NOTES_TOO_LONG " + $bodyBytes + " > " + $MaxBytes + " bytes")
    Write-Output "插件市场只展示 release body 的前 4KB；请把结论写在最前面，或加 -MaxBytes 0 关闭检查。"
    exit 8
}
Write-Output ("notes ok: " + $bodyBytes + " bytes, has 更新内容")

$credScript = Join-Path $env:TEMP "readcred.ps1"
$token = $env:GITHUB_TOKEN
if (-not $token) {
    $token = (pwsh -NoProfile -ExecutionPolicy Bypass -File $credScript -Target $CredTarget 2>&1 | Out-String).Trim()
}
if (-not $token -or $token -like "READ_FAILED*") { Write-Output "NO_TOKEN"; exit 2 }

$headers = @{
    Authorization          = "Bearer $token"
    Accept                 = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
    "User-Agent"           = "dsh-release-helper"
}

# ── 1) 建 release（已存在则直接取）──
$payload = @{
    tag_name               = $Tag
    name                   = $Title
    body                   = $raw
    draft                  = $false
    prerelease             = $false
    generate_release_notes = $false
} | ConvertTo-Json -Depth 4

try {
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases" -Method POST -Headers $headers `
        -Body ([System.Text.Encoding]::UTF8.GetBytes($payload)) -ContentType "application/json; charset=utf-8"
    Write-Output ("RELEASE_CREATED id=" + $rel.id)
} catch {
    $detail = $_.ErrorDetails.Message
    if ($detail -match 'already_exists') {
        $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/tags/$Tag" -Method GET -Headers $headers
        Write-Output ("RELEASE_EXISTS id=" + $rel.id)
    } else {
        Write-Output ("RELEASE_FAILED " + $_.Exception.Message)
        Write-Output ("DETAIL=" + $detail)
        exit 3
    }
}

Write-Output ("html_url=" + $rel.html_url)

# ── 2) 逐个上传附件 ──
foreach ($asset in ($Assets -split ';' | Where-Object { $_.Trim() })) {
    $asset = $asset.Trim()
    if (-not (Test-Path -LiteralPath $asset)) { Write-Output ("MISSING_ASSET " + $asset); exit 4 }
    $name = Split-Path -Leaf $asset
    $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $asset))

    $existing = @($rel.assets | Where-Object { $_.name -eq $name })
    foreach ($old in $existing) {
        Invoke-RestMethod -Uri ("https://api.github.com/repos/$Repo/releases/assets/" + $old.id) -Method DELETE -Headers $headers | Out-Null
        Write-Output ("ASSET_REPLACED " + $name)
    }

    $upUrl = "https://uploads.github.com/repos/$Repo/releases/" + $rel.id + "/assets?name=" + [uri]::EscapeDataString($name)
    $upHeaders = @{
        Authorization          = "Bearer $token"
        Accept                 = "application/vnd.github+json"
        "X-GitHub-Api-Version" = "2022-11-28"
        "User-Agent"           = "dsh-release-helper"
        "Content-Type"         = "application/zip"
    }
    try {
        $assetResp = Invoke-RestMethod -Uri $upUrl -Method POST -Headers $upHeaders -Body $bytes
        Write-Output ("ASSET_OK " + $assetResp.name + " " + $assetResp.size + " bytes state=" + $assetResp.state)
    } catch {
        Write-Output ("ASSET_FAILED " + $name + " :: " + $_.Exception.Message)
        if ($_.ErrorDetails) { Write-Output ("DETAIL=" + $_.ErrorDetails.Message) }
        exit 5
    }
}

Write-Output "DONE"
