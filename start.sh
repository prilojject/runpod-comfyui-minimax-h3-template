#!/usr/bin/env bash
# Starts ComfyUI on port 8188 and downloads the MiniMax H3 models into /workspace (pod volume).
# ComfyUI reads the models through symlinks, workflows are copied into user/default/workflows.
set -uo pipefail

COMFYUI_DIR="${COMFYUI_DIR:-/opt/ComfyUI}"
WS="${WORKSPACE_DIR:-/workspace}"
PORT="${COMFYUI_PORT:-8188}"
# Comfy-Org/MiniMax-H3 is the official ComfyUI repackage of MiniMaxAI/MiniMax-H3 and is not gated,
# so no HF token is needed.
MODEL_REPO="${MODEL_REPO:-Comfy-Org/MiniMax-H3}"
MODEL_REVISION="${MODEL_REVISION:-main}"
# Files used by the official video_minimax_h3_t2v / video_minimax_h3_i2v templates:
#   pruned FL2VA transformer INT8 (~21.0 GB), Qwen3-VL 32B text encoder NVFP4-AWQ (~15.7 GB),
#   video VAE INT8 (~2.8 GB), audio VAE FP32 (~0.6 GB).
MODEL_FILES="${MODEL_FILES:-diffusion_models/minimax_h3_fl2va_pruned_int8_convrot.safetensors text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors vae/minimax_h3_video_vae_int8_convrot.safetensors vae/minimax_h3_audio_vae_fp32.safetensors}"
# Turbo LoRA (~2.0 GB) and latent upscaler (~0.7 GB) are on switched-off branches by default, but
# ComfyUI v0.50.0 validates optional/lazy branches even when they are off, so they are downloaded
# by default. Set DOWNLOAD_OPTIONAL=false to skip them (then the preloaded workflows fail validation
# with "Value not in list" unless those nodes are removed).
DOWNLOAD_OPTIONAL="${DOWNLOAD_OPTIONAL:-true}"
OPTIONAL_FILES="${OPTIONAL_FILES:-loras/minimax_h3_fl2v_turbo_8step_v1.0_comfyui_bf16.safetensors latent_upscale_models/minimax_h3_latent_upscaler_3d_v1_bf16.safetensors}"
COMFY_EXTRA_ARGS="${COMFY_EXTRA_ARGS:-}"

MODELS="$WS/models"
LOG_DIR="$WS/logs"
DATA="$WS/comfyui"
mkdir -p "$MODELS" "$LOG_DIR" "$DATA/output" "$DATA/input" "$DATA/user" "$DATA/temp" "$WS/.cache"
STATUS="$LOG_DIR/status.txt"
status() { echo "$(date -u '+%F %T UTC') $*" | tee -a "$STATUS"; }

# --- optional SSH (RunPod injects PUBLIC_KEY) ---
if [ -n "${PUBLIC_KEY:-}" ]; then
  mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
  ssh-keygen -A >/dev/null 2>&1; /usr/sbin/sshd || true
fi

nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>/dev/null | tee -a "$STATUS"

# --- workflows + sample input (never overwrite user edits) ---
WF_DIR="$DATA/user/default/workflows"
mkdir -p "$WF_DIR"
for f in /opt/workflows/*.json; do
  [ -e "$WF_DIR/$(basename "$f")" ] || cp "$f" "$WF_DIR/"
done
[ -e "$DATA/input/transparent_rgb_gaming_mouse.png" ] || cp /opt/workflows/transparent_rgb_gaming_mouse.png "$DATA/input/"

# --- symlinks: ComfyUI model folders -> /workspace/models ---
for d in diffusion_models text_encoders vae latent_upscale_models loras model_patches checkpoints embeddings vae_approx; do
  mkdir -p "$MODELS/$d"
  rm -rf "${COMFYUI_DIR:?}/models/$d"
  ln -sfn "$MODELS/$d" "$COMFYUI_DIR/models/$d"
done

export HF_HOME="$WS/.cache/huggingface"
export HF_XET_HIGH_PERFORMANCE=1

WANTED="$MODEL_FILES"
[ "$DOWNLOAD_OPTIONAL" = "true" ] && WANTED="$WANTED $OPTIONAL_FILES"

download_models() {
  local t0=$(date +%s) f missing=()
  for f in $WANTED; do [ -s "$MODELS/$f" ] || missing+=("$f"); done
  if [ ${#missing[@]} -eq 0 ]; then status "all MiniMax H3 model files already present in $MODELS"; return; fi
  status "downloading ${#missing[@]} file(s) from $MODEL_REPO@$MODEL_REVISION -> $MODELS"
  ( while sleep 60; do status "download progress: $(du -sh "$MODELS" 2>/dev/null | cut -f1) on disk"; done ) & local mon=$!
  for i in 1 2 3 4 5 6; do
    hf download "$MODEL_REPO" "${missing[@]}" --revision "$MODEL_REVISION" --local-dir "$MODELS" >> "$LOG_DIR/download.log" 2>&1
    missing=(); for f in $WANTED; do [ -s "$MODELS/$f" ] || missing+=("$f"); done
    [ ${#missing[@]} -eq 0 ] && break
    status "download attempt $i incomplete, missing: ${missing[*]} (tail: $(tail -c 300 "$LOG_DIR/download.log" | tr '\n' ' ')), retrying in 15s"; sleep 15
  done
  kill $mon 2>/dev/null
  if [ ${#missing[@]} -ne 0 ]; then
    status "ERROR: missing model files: ${missing[*]}. If MODEL_REPO is gated, accept its terms on Hugging Face and set HF_TOKEN."
  fi
  status "download step done in $(( $(date +%s) - t0 ))s, $(du -sh "$MODELS" | cut -f1) on disk"
  for f in $WANTED; do [ -e "$MODELS/$f" ] && status "  $f $(stat -c %s "$MODELS/$f") bytes"; done
}

# ComfyUI starts immediately so the UI is reachable while models download;
# the model lists refresh on page reload once the files are in place.
download_models &

status "starting ComfyUI on :$PORT"
cd "$COMFYUI_DIR"
while true; do
  python main.py --listen 0.0.0.0 --port "$PORT" \
    --output-directory "$DATA/output" --input-directory "$DATA/input" \
    --user-directory "$DATA/user" --temp-directory "$DATA/temp" \
    $COMFY_EXTRA_ARGS >> "$LOG_DIR/comfyui.log" 2>&1
  status "ComfyUI exited with code $?, restarting in 10s (see $LOG_DIR/comfyui.log)"
  sleep 10
done
