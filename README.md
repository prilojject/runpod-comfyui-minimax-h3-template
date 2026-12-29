# ComfyUI + MiniMax-H3 (Image-to-Video & Text-to-Video)

One-click RunPod Pod template: ComfyUI v0.50.0 with MiniMax H3 (MiniMaxAI, image-text-to-video with native stereo audio) ready for text-to-video and image-to-video.

## Deploy

[![Deploy on RunPod](assets/deploy-on-runpod.svg)](https://console.runpod.io/deploy?template=uzqw8snbk7)

Template: https://console.runpod.io/deploy?template=uzqw8snbk7

## What's inside

- **No Hugging Face token needed.** Models come from the ungated official ComfyUI repackage `Comfy-Org/MiniMax-H3` (anonymous download returns 302).
- **Models downloaded on first boot (~42.7 GB):**
  - `diffusion_models/minimax_h3_fl2va_pruned_int8_convrot.safetensors` (21.0 GB)
  - `text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors` (15.7 GB)
  - `vae/minimax_h3_video_vae_int8_convrot.safetensors` (2.8 GB)
  - `vae/minimax_h3_audio_vae_fp32.safetensors` (0.6 GB)
  - `loras/minimax_h3_fl2v_turbo_8step_v1.0_comfyui_bf16.safetensors` (2.0 GB, turbo mode, off by default)
  - `latent_upscale_models/minimax_h3_latent_upscaler_3d_v1_bf16.safetensors` (0.7 GB, latent upscale, off by default)
- **Workflows preloaded:** `video_minimax_h3_t2v` and `video_minimax_h3_i2v` (official ComfyUI templates, core nodes only, no custom nodes). Sample I2V image `transparent_rgb_gaming_mouse.png` is in the input folder.
- **GPU:** one 48 GB GPU (A40, L40S, RTX A6000, RTX 6000 Ada) or bigger.

## Quick start

1. Deploy on a 48 GB GPU.
2. Open **Connect -> HTTP 8188**. ComfyUI starts while models download on first boot. Reload the page when the download finishes (`/workspace/logs/status.txt`).
3. Open **Workflows -> video_minimax_h3_t2v** (or **video_minimax_h3_i2v**), write a prompt (and upload a first frame for I2V), press **Run**.

Outputs are saved to `/workspace/comfyui/output/video/`.

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `MODEL_REPO` | `Comfy-Org/MiniMax-H3` | Source repo for the MiniMax H3 files |
| `MODEL_REVISION` | `main` | Repo revision |
| `MODEL_FILES` | the four core files above | Space-separated files (paths inside the repo) |
| `DOWNLOAD_OPTIONAL` | `true` | Also downloads the turbo LoRA and the latent upscaler. Keep it on: with these files missing, the preloaded workflows fail validation (`Value not in list`) even when turbo mode and latent upscale are off |
| `HF_TOKEN` | empty | Only needed for gated/private repos |
| `COMFY_EXTRA_ARGS` | empty | Extra `main.py` flags (e.g. `--lowvram`) |

## Storage

Models, outputs, inputs, workflows and logs live under `/workspace` (template default: 80 GB volume): `/workspace/models`, `/workspace/comfyui/{output,input,user}`, `/workspace/logs` (`status.txt`, `download.log`, `comfyui.log`). Restarts reuse the downloaded models.

## Measured test

Measured on 2026-12-29, SECURE A40 48 GB ($0.59/h), cold pod:

- Pod rented 12:28:37 BKK, ComfyUI `/system_stats` first returned 200 at 12:32:56 BKK (~4 min 20 s, includes image pull). All six model files were present and both preloaded workflows were listed (identical to this repo) by ~12:33 BKK.
- Text-to-video with the default preloaded `video_minimax_h3_t2v` workflow (default prompt, 16:9 at 0.4 MP = 864x480, duration 5 s, 20 steps, turbo off, latent upscale off): **488.2 s** from execution start to finish, including first model load. Output `video/MiniMax_H3_00001_.mp4`, 1.61 MB, H.264 864x480 + AAC stereo 32 kHz, 124 frames, 5.17 s.

License: MIT (this repo). MiniMax H3 weights are under the MiniMax H3 Community License; ComfyUI is GPL-3.0.
