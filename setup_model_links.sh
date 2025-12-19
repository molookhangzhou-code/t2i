#!/bin/bash
# 从 runpod cached models 创建符号链接到 ComfyUI models 目录
# 这个脚本在容器启动时运行
# Model URL: https://huggingface.co/zzl1183635474/t2i

set -e

# runpod cached models 的基础路径
CACHE_HUB="/runpod-volume/huggingface-cache/hub"

echo "Scanning for cached models at: ${CACHE_HUB}"

# 检查缓存目录是否存在
if [ ! -d "${CACHE_HUB}" ]; then
    echo "WARNING: Cache directory not found: ${CACHE_HUB}"
    echo "Make sure you have configured Model URL in runpod endpoint settings"
    exit 0
fi

# 自动发现第一个 models-- 开头的目录
CACHE_BASE=$(find "${CACHE_HUB}" -maxdepth 1 -type d -name "models--*" | head -n 1)

if [ -z "${CACHE_BASE}" ]; then
    echo "WARNING: No models--* directory found in ${CACHE_HUB}"
    ls -la "${CACHE_HUB}" || true
    exit 0
fi

echo "Found model cache: ${CACHE_BASE}"

# 找到 snapshots 目录下的版本哈希目录
SNAPSHOT_DIR=$(find "${CACHE_BASE}/snapshots" -maxdepth 1 -type d ! -name snapshots | head -n 1)

if [ -z "${SNAPSHOT_DIR}" ]; then
    echo "WARNING: No snapshot directory found in ${CACHE_BASE}/snapshots"
    ls -la "${CACHE_BASE}/snapshots" || true
    exit 0
fi

echo "Found snapshot directory: ${SNAPSHOT_DIR}"

# ComfyUI models 目录
COMFY_MODELS="/comfyui/models"

# 创建所需的目录结构
mkdir -p "${COMFY_MODELS}/diffusion_models"
mkdir -p "${COMFY_MODELS}/text_encoders"
mkdir -p "${COMFY_MODELS}/vae"

# 创建符号链接的函数
link_model() {
    local src="$1"
    local dst="$2"

    if [ -f "${src}" ]; then
        if [ -L "${dst}" ]; then
            rm "${dst}"
        fi
        ln -sf "${src}" "${dst}"
        echo "Linked: ${dst} -> ${src}"
    else
        echo "WARNING: Source file not found: ${src}"
    fi
}

# ========================================
# 链接 Z-Image Turbo 模型文件
# ========================================

# Diffusion Model
link_model "${SNAPSHOT_DIR}/diffusion_models/z_image_turbo_bf16.safetensors" "${COMFY_MODELS}/diffusion_models/z_image_turbo_bf16.safetensors"

# Text Encoder (Qwen 3 4B)
link_model "${SNAPSHOT_DIR}/text_encoder/qwen_3_4b.safetensors" "${COMFY_MODELS}/text_encoders/qwen_3_4b.safetensors"

# VAE
link_model "${SNAPSHOT_DIR}/vae/ae.safetensors" "${COMFY_MODELS}/vae/ae.safetensors"

echo "Model linking completed!"
echo "Listing linked models:"
find "${COMFY_MODELS}" -type l -exec ls -la {} \;
