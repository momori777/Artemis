# AMD GPU Adaptation Pack

> **2026-11 rebuild**: no more overwriting project scripts. The main line now has a `llama_backend` switch — AMD / Intel users only swap in a Vulkan llama.cpp build and change one config line.

---

## Usage

### 1. Download a Vulkan build of llama.cpp

🔗 https://github.com/ggml-org/llama.cpp/releases

Find `llama-bXXXX-bin-win-vulkan-x64.zip` (**not** the CUDA build). The current primary model Inkling-2-Mini-26B uses the `inkling2_loop` architecture, so the **build must be ≥ b12521** — the Vulkan build included.

### 2. Edit config.yaml

```yaml
llama_backend: vulkan          # default cuda; set vulkan on AMD / Intel
llama_exe: "D:\\your_path\\llama-bXXXX-bin-win-vulkan-x64\\llama-server.exe"
llama_port: 9931               # 8080 is taken by the Strata engine; llama.cpp stays on 9931
```

### 3. Start as usual

`start.ps1`, `shiki_daemon.py` and `restart_llama_degraded.ps1` all read `llama_backend` — nothing to overwrite.

---

## How it works

`skills/shared/llama_config.py` branches on `llama_backend`:

| Backend | Generated llama.cpp args |
|---------|--------------------------|
| `cuda` (default) | `--flash-attn on -ctk <ctk> -ctv <ctv>` |
| `vulkan` | drops the CUDA-only `--flash-attn` / `-ctk` / `-ctv`, uses `-ngl 99` (full offload, Vulkan unified memory) |

The fallback branches in `start.ps1` and `restart_llama_degraded.ps1` (used when `llama_config.py` is unavailable) read the same key.

---

## Optional: setup-llama.ps1

AMD hardware detection + a standalone Vulkan launcher (`llama-config/launch-llama.ps1`); it does not touch `config.yaml`, useful for a first smoke test of the Vulkan backend.

---

## Notes

- Vulkan has no `-ctk` / `-ctv` (KV cache is f16), so big contexts eat RAM: with 16 GB keep `-c` around 32K–64K.
- `--cpu-moe` comes from the model profile; keep it on for MoE models like Inkling-2 (experts in RAM).
- With pure Vulkan (no ROCm torch), `llama_lifecycle.py` skips the VRAM wait (no CUDA/HIP to query) and the GPU handoff falls back to a fixed wait.
- ComfyUI / GPT-SoVITS need their own AMD story (DirectML / ZLUDA / CPU) — out of scope here.
- The old overrides (`start.ps1`, `llama_lifecycle.py`, `restart_llama_degraded.ps1`, `asr_call.py`, `comfyui_call.py`) were removed — they were 2026-06/08 copies and would regress the main line.
