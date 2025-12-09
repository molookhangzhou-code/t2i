#!/bin/bash
# 从 runpod cached models 创建符号链接到 ComfyUI models 目录
# 这个脚本在容器启动时运行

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
mkdir -p "${COMFY_MODELS}/vae"
mkdir -p "${COMFY_MODELS}/loras/wan"
mkdir -p "${COMFY_MODELS}/unet/wan"
mkdir -p "${COMFY_MODELS}/clip"
mkdir -p "${COMFY_MODELS}/clip_vision"
mkdir -p "${COMFY_MODELS}/text_encoders"
mkdir -p "${COMFY_MODELS}/interpolation/gimm-vfi"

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
# 链接所有模型文件
# ========================================

# UNET (wan2.2)
link_model "${SNAPSHOT_DIR}/unet/wan/wan2.2_i2v_high_noise_14B_Q5_K_M.gguf" "${COMFY_MODELS}/unet/wan/wan2.2_i2v_high_noise_14B_Q5_K_M.gguf"
link_model "${SNAPSHOT_DIR}/unet/wan/wan2.2_i2v_low_noise_14B_Q5_K_M.gguf" "${COMFY_MODELS}/unet/wan/wan2.2_i2v_low_noise_14B_Q5_K_M.gguf"

# VAE
link_model "${SNAPSHOT_DIR}/vae/wan_2.1_vae.safetensors" "${COMFY_MODELS}/vae/wan_2.1_vae.safetensors"

# Text Encoders
link_model "${SNAPSHOT_DIR}/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" "${COMFY_MODELS}/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors"

# CLIP
link_model "${SNAPSHOT_DIR}/clip/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors" "${COMFY_MODELS}/clip/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors"
link_model "${SNAPSHOT_DIR}/clip/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors" "${COMFY_MODELS}/clip_vision/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors"

# Interpolation
link_model "${SNAPSHOT_DIR}/interpolation/gimm-vfi/gimmvfi_r_arb_lpips_fp32.safetensors" "${COMFY_MODELS}/interpolation/gimm-vfi/gimmvfi_r_arb_lpips_fp32.safetensors"

# LoRAs - NSFW基础
link_model "${SNAPSHOT_DIR}/loras/wan/NSFW-22-H-e8.safetensors" "${COMFY_MODELS}/loras/wan/NSFW-22-H-e8.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/NSFW-22-L-e8.safetensors" "${COMFY_MODELS}/loras/wan/NSFW-22-L-e8.safetensors"

# LoRAs - Blowjob
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2 - I2V - Blowjob - HIGH 14B.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2 - I2V - Blowjob - HIGH 14B.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2 - I2V - Blowjob - LOW 14B.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2 - I2V - Blowjob - LOW 14B.safetensors"

# LoRAs - Oral Insertion
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2-i2v-high-oral-insertion-v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2-i2v-high-oral-insertion-v1.0.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2-i2v-low-oral-insertion-v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2-i2v-low-oral-insertion-v1.0.safetensors"

# LoRAs - Lightning/Distill
link_model "${SNAPSHOT_DIR}/loras/wan/low_noise_model.safetensors" "${COMFY_MODELS}/loras/wan/low_noise_model.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/high_noise_model.safetensors" "${COMFY_MODELS}/loras/wan/high_noise_model.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/Wan21_I2V_14B_lightx2v_cfg_step_distill_lora_rank64.safetensors" "${COMFY_MODELS}/loras/wan/Wan21_I2V_14B_lightx2v_cfg_step_distill_lora_rank64.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/bj_tiny_selftagsvidOnly_set_1_2_3_4_5_w18-000027_converted.safetensors" "${COMFY_MODELS}/loras/wan/bj_tiny_selftagsvidOnly_set_1_2_3_4_5_w18-000027_converted.safetensors"

# LoRAs - Missionary Sex
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2 - I2V - Missionary Sex - HIGH 14B.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2 - I2V - Missionary Sex - HIGH 14B.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2 - I2V - Missionary Sex - LOW 14B.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2 - I2V - Missionary Sex - LOW 14B.safetensors"

# LoRAs - Cumshot
link_model "${SNAPSHOT_DIR}/loras/wan/23High noise-Cumshot Aesthetics.safetensors" "${COMFY_MODELS}/loras/wan/23High noise-Cumshot Aesthetics.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/56Low noise-Cumshot Aesthetics.safetensors" "${COMFY_MODELS}/loras/wan/56Low noise-Cumshot Aesthetics.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2-i2v-high-cumshot-v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2-i2v-high-cumshot-v1.0.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2-i2v-low-cumshot-v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2-i2v-low-cumshot-v1.0.safetensors"

# LoRAs - Sex Smashcut
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2-i2v-high-sex-smashcut-v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2-i2v-high-sex-smashcut-v1.0.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2-i2v-low-sex-smashcut-v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2-i2v-low-sex-smashcut-v1.0.safetensors"

# LoRAs - Doggy Style
link_model "${SNAPSHOT_DIR}/loras/wan/I2V_doggyslider_high.safetensors" "${COMFY_MODELS}/loras/wan/I2V_doggyslider_high.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/I2V_doggyslider_low.safetensors" "${COMFY_MODELS}/loras/wan/I2V_doggyslider_low.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/mql_doggy_a_wan22_t2v_v1_high_noise .safetensors" "${COMFY_MODELS}/loras/wan/mql_doggy_a_wan22_t2v_v1_high_noise .safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/mql_doggy_a_wan22_t2v_v1_low_noise.safetensors" "${COMFY_MODELS}/loras/wan/mql_doggy_a_wan22_t2v_v1_low_noise.safetensors"

# LoRAs - POV Missionary
link_model "${SNAPSHOT_DIR}/loras/wan/W22_HN_i2v_POV_Missionary_Insertion_v1.safetensors" "${COMFY_MODELS}/loras/wan/W22_HN_i2v_POV_Missionary_Insertion_v1.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/W22_LN_i2v_POV_Missionary_Insertion_v1.safetensors" "${COMFY_MODELS}/loras/wan/W22_LN_i2v_POV_Missionary_Insertion_v1.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2_i2v_highnoise_pov_missionary_v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2_i2v_highnoise_pov_missionary_v1.0.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan2.2_i2v_lownoise_pov_missionary_v1.0.safetensors" "${COMFY_MODELS}/loras/wan/wan2.2_i2v_lownoise_pov_missionary_v1.0.safetensors"

# LoRAs - BreastPlay
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2_BreastPlay-v1-HighNoise-I2V_T2V.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2_BreastPlay-v1-HighNoise-I2V_T2V.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2_BreastPlay-v1-LowNoise-I2V_T2V.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2_BreastPlay-v1-LowNoise-I2V_T2V.safetensors"

# LoRAs - Anal Reverse Cowgirl
link_model "${SNAPSHOT_DIR}/loras/wan/wan22_i2v_anal_reverse_cowgirl_pov_high.safetensors" "${COMFY_MODELS}/loras/wan/wan22_i2v_anal_reverse_cowgirl_pov_high.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan22_i2v_anal_reverse_cowgirl_pov_low.safetensors" "${COMFY_MODELS}/loras/wan/wan22_i2v_anal_reverse_cowgirl_pov_low.safetensors"

# LoRAs - Cowgirl
link_model "${SNAPSHOT_DIR}/loras/wan/wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors" "${COMFY_MODELS}/loras/wan/wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/wan22.r3v3rs3_c0wg1rl-14b-Low-i2v_e70.safetensors" "${COMFY_MODELS}/loras/wan/wan22.r3v3rs3_c0wg1rl-14b-Low-i2v_e70.safetensors"

# LoRAs - General
link_model "${SNAPSHOT_DIR}/loras/wan/genitals_helper_v1.0_e219.safetensors" "${COMFY_MODELS}/loras/wan/genitals_helper_v1.0_e219.safetensors"

# LoRAs - Bounce Boobs
link_model "${SNAPSHOT_DIR}/loras/wan/bounce_test_HighNoise-000005.safetensors" "${COMFY_MODELS}/loras/wan/bounce_test_HighNoise-000005.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/bounce_test_LowNoise-000005.safetensors" "${COMFY_MODELS}/loras/wan/bounce_test_LowNoise-000005.safetensors"

# LoRAs - Twerk
link_model "${SNAPSHOT_DIR}/loras/wan/slop_twerk_HighNoise_merged3_7_v2.safetensors" "${COMFY_MODELS}/loras/wan/slop_twerk_HighNoise_merged3_7_v2.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/slop_twerk_LowNoise_merged3_7_v2.safetensors" "${COMFY_MODELS}/loras/wan/slop_twerk_LowNoise_merged3_7_v2.safetensors"

# LoRAs - Hand Job
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2 - T2V - POV Hand Job - HIGH 14B.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2 - T2V - POV Hand Job - HIGH 14B.safetensors"
link_model "${SNAPSHOT_DIR}/loras/wan/Wan2.2 - T2V - POV Hand Job - LOW 14B.safetensors" "${COMFY_MODELS}/loras/wan/Wan2.2 - T2V - POV Hand Job - LOW 14B.safetensors"

echo "Model linking completed!"
echo "Listing linked models:"
find "${COMFY_MODELS}" -type l -exec ls -la {} \;
