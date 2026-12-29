# ComfyUI + MiniMax-H3 (Image-to-Video & Text-to-Video)

One-click RunPod Pod template: ComfyUI v0.50.0 with MiniMax H3 (MiniMaxAI, image-text-to-video with native stereo audio) ready for text-to-video and image-to-video.

- **No Hugging Face token needed.** Models come from the ungated official ComfyUI repackage `Comfy-Org/MiniMax-H3`.
- **Models downloaded on first boot (~42.7 GB):** pruned FL2VA transformer INT8 21.0 GB, Qwen3-VL 32B text encoder NVFP4-AWQ 15.7 GB, video VAE INT8 2.8 GB, audio VAE FP32 0.6 GB, turbo 8-step LoRA 2.0 GB, latent upscaler 0.7 GB.
- **Workflows preloaded:** `video_minimax_h3_t2v` and `video_minimax_h3_i2v` (official ComfyUI templates, core nodes only). Sample I2V image `transparent_rgb_gaming_mouse.png` is in the input folder.
- **GPU:** one 48 GB GPU (A40, L40S, RTX A6000, RTX 6000 Ada) or bigger.
- **Measured on SECURE A40 48 GB (2026-12-29):** ComfyUI was up about 4 min 20 s after rental; the default preloaded T2V workflow (5 s, 864x480, 24 fps, 20 steps, audio) rendered in 488 s.

## Quick start

1. Deploy on a 48 GB GPU.
2. Open Connect -> HTTP 8188. ComfyUI starts while models download on first boot. Reload the page when the download finishes.
3. Open Workflows -> video_minimax_h3_t2v or video_minimax_h3_i2v, write a prompt (upload a first frame for I2V), press Run.

Outputs: `/workspace/comfyui/output/video/`. Logs: `/workspace/logs/`.

Storage: 30 GB container disk, 80 GB volume at `/workspace`.

Source: https://github.com/prilojject/runpod-comfyui-minimax-h3-template
Image: ghcr.io/prilojject/runpod-comfyui-minimax-h3-template:latest
