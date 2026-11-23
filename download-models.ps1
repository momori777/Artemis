# download-models.ps1
# AI Girlfriend 四季夏目 — 一键模型下载脚本(Windows PowerShell)
#
# 从HuggingFace 下载全部模型文件
# 需要 huggingface-cli (pip install huggingface_hub)
#
# 用法:
#   powershell -File download-models.ps1
#   powershell -File download-models.ps1 -BaseDir ".\models"
#
# 首次使用需登录:
#   huggingface-cli login
#   或设置$env:HF_TOKEN

param(
    [string]$BaseDir = ".",
    [string]$HFRepo = "TAOTAO777/ai-girlfriend-natsume",
    [switch]$Live2DOnly = $false
)

$ErrorActionPreference = "Stop"

# LLM GGUF 存放目录：环境变量 MODEL_DIR 优先，否则 <BaseDir>\llm
$LlmDir = if ($env:MODEL_DIR) { $env:MODEL_DIR } else { Join-Path $BaseDir "llm" }

# 国内用户通过 hf-mirror.com 加速下载
$env:HF_ENDPOINT = "https://hf-mirror.com"

if ($Live2DOnly) {
    Write-Host "Live2D-only mode" -ForegroundColor Cyan
    $Models = @()
}

Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  AI Girlfriend — 四季夏目 · Model Downloader         ║" -ForegroundColor Cyan
Write-Host "║ $HFRepo                                          ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# 检查huggingface-cli
$hf = Get-Command huggingface-cli -ErrorAction SilentlyContinue
if (-not $hf) {
    # Try hf CLI
    $hf = Get-Command hf -ErrorAction SilentlyContinue
}
if (-not $hf) {
    Write-Host "[ERROR] huggingface-cli not found. Install: pip install huggingface_hub" -ForegroundColor Red
    exit 1
}

Write-Host "Download tool: $($hf.Source)" -ForegroundColor Gray

# 检查认证
Write-Host "Checking auth..." -ForegroundColor Gray
$auth = & $hf auth whoami 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Yellow
    Write-Host "║ Not logged in to HuggingFace!                       ║" -ForegroundColor Yellow
    Write-Host "║                                                     ║" -ForegroundColor Yellow
    Write-Host "║ Please login first:                                 ║" -ForegroundColor Yellow
    Write-Host "║   huggingface-cli login                             ║" -ForegroundColor Yellow
    Write-Host "║                                                     ║" -ForegroundColor Yellow
    Write-Host "║ Or set environment variable:                        ║" -ForegroundColor Yellow
    Write-Host '║   $env:HF_TOKEN = "hf_xxx..."                       ║' -ForegroundColor Yellow
    Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Yellow
    exit 1
}
Write-Host "  OK: $auth" -ForegroundColor Green

# 创建目标目录
$BaseDir = Resolve-Path $BaseDir
$Dirs = @(
    "$BaseDir\llm",
    "$BaseDir\comfyui\checkpoints",
    "$BaseDir\comfyui\diffusion_models",
    "$BaseDir\comfyui\text_encoders",
    "$BaseDir\comfyui\vae",
    "$BaseDir\gpt-sovits-weights\GPT_weights_v2Pro",
    "$BaseDir\gpt-sovits-weights\SoVITS_weights_v2Pro"
)
foreach ($d in $Dirs) {
    if (-not (Test-Path $d)) {
        New-Item -ItemType Directory -Path $d -Force | Out-Null
    }
}

Write-Host ""
Write-Host "Download directory: $BaseDir" -ForegroundColor Cyan
Write-Host "Target: $HFRepo" -ForegroundColor Cyan
Write-Host "Total: ~64 GB (LLM x3 + ComfyUI x6 [WAI + qwen-image/anima 套件] + SoVITS + Live2D) — may take 30-90 min" -ForegroundColor Cyan
Write-Host ""

# 模型文件清单 (repo_path, download_dir, local_path, description)
# LLM 两个模型为本地文件; 若缺失会尝试从 HF llm/ 目录补下载并移动到目标路径
$Models = @(
    @{RepoPath="llm/Inkling-2-Mini-26B-Heretic-Uncensored-Turbo-Brilliance-50X-V2-AGI-NEO-Q4_K_M.gguf"; DownloadDir="$LlmDir"; LocalPath="$LlmDir\Inkling-2-Mini-26B-Heretic-Uncensored-Turbo-Brilliance-50X-V2-AGI-NEO-Q4_K_M.gguf"; Desc="LLM GGUF — Inkling-2-Mini-26B Heretic Q4_K_M (~16.3 GB, 主模型, 6G显存+16G内存)"},
    @{RepoPath="llm/Qwen3.8-27B-Ultimate-Heretic-Uncn-Turbo-Brilli-50x-AGI-NEO-MTP-Q4_K_M.gguf"; DownloadDir="$LlmDir"; LocalPath="$LlmDir\Qwen3.8-27B-Ultimate-Heretic-Uncn-Turbo-Brilli-50x-AGI-NEO-MTP-Q4_K_M.gguf"; Desc="LLM GGUF — Qwen3.8-27B Ultimate Heretic MTP Q4_K_M (~15.7 GB, 工具模型, 24G显存级)"},
    # DeepSeek-V4-Pro-Qwen3.5-9B heretic Q4_K_M: 自有仓库 llm/ 镜像 (与其它两个模型同目录); 8G 显存可全量装载
    # 取代原 Ternary-Bonsai-2-27B PTQ1_0 镜像 (已从 llm/ 移除); 上游: Jackrong → xtools-at heretic uncensored (Apache-2.0) → mradermacher Q4_K_M
    # ⚠️ 启动时必须 -ctk q4_0 -ctv q4_0，启动命令见 STARTUP_CODE.md §1（调参详见 LLAMA_TUNING.md）
    @{RepoPath="llm/DeepSeek-V4-Pro-Qwen3.5-9B-UNCENSORED-heretic-Q4_K_M.gguf"; DownloadDir="$LlmDir"; LocalPath="$LlmDir\DeepSeek-V4-Pro-Qwen3.5-9B-UNCENSORED-heretic-Q4_K_M.gguf"; Desc="LLM GGUF — DeepSeek-V4-Pro-Qwen3.5-9B heretic Q4_K_M (~6.1 GB, 8G显存可全装)"},
    # ComfyUI: 除 WAI (SDXL/Illustrious) 外均为 qwen-image/anima 架构，共用 qwen_image_vae
    @{RepoPath="comfyui/checkpoints/WAI-Nsfw-Illustrious-17.safetensors"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\comfyui\checkpoints\WAI-Nsfw-Illustrious-17.safetensors"; Desc="ComfyUI Checkpoint — WAI SDXL/Illustrious (6.46 GB)"},
    @{RepoPath="comfyui/diffusion_models/miaomiaoHarem_29BBETA10.safetensors"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\comfyui\diffusion_models\miaomiaoHarem_29BBETA10.safetensors"; Desc="ComfyUI Diffusion — Miaomiao Harem 29B anima/qwen (5.44 GB)"},
    @{RepoPath="comfyui/diffusion_models/oneObsession_anima29BV1.safetensors"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\comfyui\diffusion_models\oneObsession_anima29BV1.safetensors"; Desc="ComfyUI Diffusion — oneObsession anima 29B (5.44 GB)"},
    @{RepoPath="comfyui/diffusion_models/qwen-image-2.1-Q6_K.gguf"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\comfyui\diffusion_models\qwen-image-2.1-Q6_K.gguf"; Desc="ComfyUI Diffusion GGUF — qwen-image-2.1 Q6_K (5.47 GB)"},
    @{RepoPath="comfyui/text_encoders/qwen3vl_8b_int8_convrot.safetensors"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\comfyui\text_encoders\qwen3vl_8b_int8_convrot.safetensors"; Desc="ComfyUI Text Encoder — qwen3vl_8b int8 convrot (8.71 GB, qwen-image-2.1 用)"},
    @{RepoPath="comfyui/vae/qwen_image_vae.safetensors"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\comfyui\vae\qwen_image_vae.safetensors"; Desc="ComfyUI VAE — qwen_image_vae (242 MB, 所有非 WAI 模型共用)"},
    @{RepoPath="gpt-sovits-weights/GPT_weights_v2Pro/xxx-e30.ckpt"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\gpt-sovits-weights\GPT_weights_v2Pro\xxx-e30.ckpt"; Desc="GPT-SoVITS ckpt (155 MB)"},
    @{RepoPath="gpt-sovits-weights/SoVITS_weights_v2Pro/xxx_e20_s6240.pth"; DownloadDir="$BaseDir"; LocalPath="$BaseDir\gpt-sovits-weights\SoVITS_weights_v2Pro\xxx_e20_s6240.pth"; Desc="GPT-SoVITS pth (135 MB)"}
)

# Live2D 模型单独处理（tar.gz 需要解压）
$Live2D = @{
    RepoPath = "live2d-model/shiki_natsume.tar.gz"
    ArchivePath = "$BaseDir\live2d-model\shiki_natsume.tar.gz"
    ExtractDir = "$BaseDir\live2d\model"
    Desc = "Live2D Model — Shiki Natsume (~209 MB)"
}

$total = $Models.Count
$current = 0
$failed = @()

foreach ($m in $Models) {
    $current++
    
    # 检查是否已存在
    if (Test-Path $m.LocalPath) {
        $existingSize = (Get-Item $m.LocalPath).Length
        Write-Host "[$current/$total] $($m.Desc) — already exists, skipping" -ForegroundColor DarkGray
        continue
    }
    
    Write-Host "[$current/$total] Downloading $($m.Desc)..." -ForegroundColor Yellow
    Write-Host "         From: $($m.RepoPath)" -ForegroundColor Gray
    Write-Host "         To:   $($m.LocalPath)" -ForegroundColor Gray
    
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    
    if (-not (Test-Path $m.DownloadDir)) {
        New-Item -ItemType Directory -Path $m.DownloadDir -Force | Out-Null
    }
    $repo = if ($m.Repo) { $m.Repo } else { $HFRepo }
    $output = & $hf download $repo $m.RepoPath --local-dir $m.DownloadDir 2>&1
    $exitCode = $LASTEXITCODE
    
    $sw.Stop()
    $elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 1)
    
    if ($exitCode -eq 0) {
        # 下载落点可能带 repo 子路径 (llm\)，移动到目标 LocalPath
        if (-not (Test-Path $m.LocalPath)) {
            $landed = @(
                (Join-Path $m.DownloadDir ($m.RepoPath -replace '/', '\')),
                (Join-Path $m.DownloadDir (Split-Path $m.RepoPath -Leaf))
            ) | Where-Object { Test-Path $_ } | Select-Object -First 1
            if ($landed) {
                New-Item -ItemType Directory -Path (Split-Path $m.LocalPath -Parent) -Force | Out-Null
                Move-Item $landed $m.LocalPath -Force
            }
        }
        Write-Host "         OK ($elapsed s)" -ForegroundColor Green
    } else {
        Write-Host "         FAILED ($elapsed s) — exit code $exitCode" -ForegroundColor Red
        $failed += $m.Desc
    }
    Write-Host ""
}

# ============================================
# Live2D 模型下载 (tar.gz 需要解压
# ============================================
$current++
$total++

$live2dMarker = Join-Path $Live2D.ExtractDir "shiki_natsume\final\shiki_natsume.model3.json"
if (Test-Path $live2dMarker) {
    Write-Host "[$current/$total] $($Live2D.Desc) — already exists, skipping" -ForegroundColor DarkGray
} else {
    Write-Host "[$current/$total] Downloading $($Live2D.Desc)..." -ForegroundColor Yellow
    Write-Host "         From: $($Live2D.RepoPath)" -ForegroundColor Gray
    
    $null = New-Item -ItemType Directory -Path (Split-Path $Live2D.ArchivePath) -Force
    $null = New-Item -ItemType Directory -Path $Live2D.ExtractDir -Force
    
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $output = & $hf download $HFRepo $Live2D.RepoPath --local-dir $BaseDir 2>&1
    $exitCode = $LASTEXITCODE
    $sw.Stop()
    $elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 1)
    
    if ($exitCode -eq 0) {
        Write-Host "         Downloaded ($elapsed s)" -ForegroundColor Green
        Write-Host "         Extracting to $($Live2D.ExtractDir)..." -ForegroundColor Gray
        tar -xzf $Live2D.ArchivePath -C $Live2D.ExtractDir
        if ($LASTEXITCODE -eq 0) {
            Write-Host "         Extracted OK" -ForegroundColor Green
        } else {
            Write-Host "         Extract FAILED" -ForegroundColor Yellow
            $failed += $Live2D.Desc
        }
    } else {
        Write-Host "         FAILED ($elapsed s) — exit code $exitCode" -ForegroundColor Red
        $failed += $Live2D.Desc
    }
}
Write-Host ""

# 汇总
Write-Host "══════════════════════════════════════════════════════" -ForegroundColor Cyan
$finalTotal = $total
$finalSuccess = $finalTotal - $failed.Count
Write-Host "Done: $finalSuccess / $finalTotal items" -ForegroundColor $(if ($failed.Count -eq 0) { "Green" } else { "Yellow" })

if ($failed.Count -gt 0) {
    Write-Host ""
    Write-Host "Failed models (re-run to retry):" -ForegroundColor Red
    $failed | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
}

if ($finalSuccess -eq $finalTotal) {
    Write-Host ""
    Write-Host "All models downloaded to:" -ForegroundColor Green
    Write-Host "  $BaseDir" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next step: open models.yaml and update local_path fields" -ForegroundColor Cyan
    Write-Host "to match your directory structure." -ForegroundColor Cyan
}
