#!/bin/bash
# 批量下载ComfyUI模型，用于推送到HuggingFace
# 使用方法: ./download_models.sh [选项]
#
# 选项:
#   -p, --proxy URL     设置代理 (例如: http://127.0.0.1:7890)
#   -x, --threads NUM   每个下载的线程数 (默认: 16)
#   -r, --retries NUM   重试次数 (默认: 10)
#   -h, --help          显示帮助信息

set -e

# 默认配置
TARGET_DIR="comfyui-models"
PROXY=""
THREADS=16
RETRIES=10
RETRY_WAIT=5
SPLIT=16  # aria2 分片数

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -p|--proxy)
            PROXY="$2"
            shift 2
            ;;
        -x|--threads)
            THREADS="$2"
            shift 2
            ;;
        -r|--retries)
            RETRIES="$2"
            shift 2
            ;;
        -h|--help)
            echo "使用方法: $0 [选项]"
            echo ""
            echo "选项:"
            echo "  -p, --proxy URL     设置代理 (例如: http://127.0.0.1:7890 或 socks5://127.0.0.1:1080)"
            echo "  -x, --threads NUM   每个下载的线程数 (默认: 16)"
            echo "  -r, --retries NUM   重试次数 (默认: 10)"
            echo "  -h, --help          显示帮助信息"
            echo ""
            echo "示例:"
            echo "  $0 -p http://127.0.0.1:7890"
            echo "  $0 --proxy socks5://127.0.0.1:1080 --threads 32"
            exit 0
            ;;
        *)
            echo -e "${RED}未知选项: $1${NC}"
            exit 1
            ;;
    esac
done

# 检查 aria2 是否安装
if ! command -v aria2c &> /dev/null; then
    echo -e "${RED}错误: aria2 未安装${NC}"
    echo "请先安装 aria2:"
    echo "  macOS:   brew install aria2"
    echo "  Ubuntu:  sudo apt install aria2"
    echo "  CentOS:  sudo yum install aria2"
    exit 1
fi

echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}   ComfyUI-BJ 模型下载脚本 (aria2)      ${NC}"
echo -e "${BLUE}=========================================${NC}"
echo ""
echo -e "目标目录: ${GREEN}${TARGET_DIR}${NC}"
echo -e "线程数: ${GREEN}${THREADS}${NC}"
echo -e "重试次数: ${GREEN}${RETRIES}${NC}"
if [ -n "$PROXY" ]; then
    echo -e "代理: ${GREEN}${PROXY}${NC}"
fi
echo ""

echo "Creating directory structure..."
mkdir -p "${TARGET_DIR}/vae"
mkdir -p "${TARGET_DIR}/loras/wan"
mkdir -p "${TARGET_DIR}/unet/wan"
mkdir -p "${TARGET_DIR}/clip"
mkdir -p "${TARGET_DIR}/text_encoders"
mkdir -p "${TARGET_DIR}/interpolation/gimm-vfi"

# 下载函数，使用 aria2 多线程下载
download() {
    local url="$1"
    local output="$2"
    local filename=$(basename "$output")
    local dir=$(dirname "$output")

    if [ -f "$output" ]; then
        # 检查文件是否完整（aria2 会留下 .aria2 文件表示未完成）
        if [ ! -f "${output}.aria2" ]; then
            echo -e "${YELLOW}[SKIP]${NC} $filename already exists"
            return 0
        else
            echo -e "${YELLOW}[RESUME]${NC} $filename 继续下载未完成的文件..."
        fi
    fi

    echo -e "${BLUE}[DOWN]${NC} $filename"
    echo -e "       URL: ${url}"

    # 构建 aria2c 命令
    local aria2_opts=(
        --max-connection-per-server="$THREADS"
        --split="$SPLIT"
        --min-split-size=1M
        --max-tries="$RETRIES"
        --retry-wait="$RETRY_WAIT"
        --connect-timeout=60
        --timeout=600
        --continue=true
        --auto-file-renaming=false
        --allow-overwrite=true
        --console-log-level=notice
        --summary-interval=5
        --show-console-readout=true
        --human-readable=true
        --download-result=full
        --dir="$dir"
        --out="$filename"
    )

    # 如果设置了代理
    if [ -n "$PROXY" ]; then
        aria2_opts+=(--all-proxy="$PROXY")
    fi

    # 执行下载
    local attempt=1
    local max_outer_retries=3

    while [ $attempt -le $max_outer_retries ]; do
        if aria2c "${aria2_opts[@]}" "$url"; then
            echo -e "${GREEN}[DONE]${NC} $filename"
            return 0
        else
            echo -e "${RED}[FAIL]${NC} $filename 下载失败 (尝试 $attempt/$max_outer_retries)"
            if [ $attempt -lt $max_outer_retries ]; then
                echo -e "${YELLOW}[RETRY]${NC} 等待 ${RETRY_WAIT} 秒后重试..."
                sleep $RETRY_WAIT
            fi
            ((attempt++))
        fi
    done

    echo -e "${RED}[ERROR]${NC} $filename 下载失败，已达最大重试次数"
    return 1
}

# 记录失败的下载
FAILED_DOWNLOADS=()

# 安全下载函数（记录失败但不退出）
safe_download() {
    if ! download "$1" "$2"; then
        FAILED_DOWNLOADS+=("$2")
    fi
}

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading UNET models (GGUF ~10GB each)...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/QuantStack/Wan2.2-I2V-A14B-GGUF/resolve/main/HighNoise/Wan2.2-I2V-A14B-HighNoise-Q5_K_M.gguf" \
         "${TARGET_DIR}/unet/wan/wan2.2_i2v_high_noise_14B_Q5_K_M.gguf"
safe_download "https://huggingface.co/QuantStack/Wan2.2-I2V-A14B-GGUF/resolve/main/LowNoise/Wan2.2-I2V-A14B-LowNoise-Q5_K_M.gguf" \
         "${TARGET_DIR}/unet/wan/wan2.2_i2v_low_noise_14B_Q5_K_M.gguf"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading VAE models...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/vae/wan_2.1_vae.safetensors" \
         "${TARGET_DIR}/vae/wan_2.1_vae.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading Text Encoder models (~4GB)...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" \
         "${TARGET_DIR}/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading CLIP models...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/laion/CLIP-ViT-H-14-laion2B-s32B-b79K/resolve/main/open_clip_model.safetensors" \
         "${TARGET_DIR}/clip/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading Interpolation models...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/Kijai/GIMM-VFI_safetensors/resolve/main/gimmvfi_r_arb_lpips_fp32.safetensors" \
         "${TARGET_DIR}/interpolation/gimm-vfi/gimmvfi_r_arb_lpips_fp32.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - NSFW Base...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/rahul7star/wan2.2Lora/resolve/main/NSFW-22-H-e8.safetensors" \
         "${TARGET_DIR}/loras/wan/NSFW-22-H-e8.safetensors"
safe_download "https://huggingface.co/rahul7star/wan2.2Lora/resolve/main/NSFW-22-L-e8.safetensors" \
         "${TARGET_DIR}/loras/wan/NSFW-22-L-e8.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Blowjob...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Blowjob%20-%20HIGH%2014B.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2 - I2V - Blowjob - HIGH 14B.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Blowjob%20-%20LOW%2014B.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2 - I2V - Blowjob - LOW 14B.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Oral Insertion...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/iarcanar/wan22_template/resolve/main/wan2.2-i2v-high-oral-insertion-v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2-i2v-high-oral-insertion-v1.0.safetensors"
safe_download "https://huggingface.co/iarcanar/wan22_template/resolve/main/wan2.2-i2v-low-oral-insertion-v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2-i2v-low-oral-insertion-v1.0.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Lightning/Distill...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/lightx2v/Wan2.2-Lightning/resolve/main/Wan2.2-I2V-A14B-4steps-lora-rank64-Seko-V1/low_noise_model.safetensors" \
         "${TARGET_DIR}/loras/wan/low_noise_model.safetensors"
safe_download "https://huggingface.co/lightx2v/Wan2.2-Lightning/resolve/main/Wan2.2-I2V-A14B-4steps-lora-rank64-Seko-V1/high_noise_model.safetensors" \
         "${TARGET_DIR}/loras/wan/high_noise_model.safetensors"
safe_download "https://huggingface.co/lightx2v/Wan2.1-I2V-14B-480P-StepDistill-CfgDistill-Lightx2v/resolve/main/loras/Wan21_I2V_14B_lightx2v_cfg_step_distill_lora_rank64.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan21_I2V_14B_lightx2v_cfg_step_distill_lora_rank64.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/bj_tiny_selftagsvidOnly_set_1_2_3_4_5_w18-000027_converted.safetensors" \
         "${TARGET_DIR}/loras/wan/bj_tiny_selftagsvidOnly_set_1_2_3_4_5_w18-000027_converted.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Missionary Sex...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Missionary%20Sex%20-%20HIGH%2014B.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2 - I2V - Missionary Sex - HIGH 14B.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Missionary%20Sex%20-%20LOW%2014B.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2 - I2V - Missionary Sex - LOW 14B.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Cumshot...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/23High%20noise-Cumshot%20Aesthetics.safetensors" \
         "${TARGET_DIR}/loras/wan/23High noise-Cumshot Aesthetics.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/56Low%20noise-Cumshot%20Aesthetics.safetensors" \
         "${TARGET_DIR}/loras/wan/56Low noise-Cumshot Aesthetics.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-high-cumshot-v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2-i2v-high-cumshot-v1.0.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-low-cumshot-v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2-i2v-low-cumshot-v1.0.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Sex Smashcut...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-high-sex-smashcut-v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2-i2v-high-sex-smashcut-v1.0.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-low-sex-smashcut-v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2-i2v-low-sex-smashcut-v1.0.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Doggy Style...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/I2V_doggyslider_high.safetensors" \
         "${TARGET_DIR}/loras/wan/I2V_doggyslider_high.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/I2V_doggyslider_low.safetensors" \
         "${TARGET_DIR}/loras/wan/I2V_doggyslider_low.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/mql_doggy_a_wan22_t2v_v1_high_noise%20.safetensors" \
         "${TARGET_DIR}/loras/wan/mql_doggy_a_wan22_t2v_v1_high_noise .safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/mql_doggy_a_wan22_t2v_v1_low_noise.safetensors" \
         "${TARGET_DIR}/loras/wan/mql_doggy_a_wan22_t2v_v1_low_noise.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - POV Missionary...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/W22_HN_i2v_POV_Missionary_Insertion_v1.safetensors" \
         "${TARGET_DIR}/loras/wan/W22_HN_i2v_POV_Missionary_Insertion_v1.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/W22_LN_i2v_POV_Missionary_Insertion_v1.safetensors" \
         "${TARGET_DIR}/loras/wan/W22_LN_i2v_POV_Missionary_Insertion_v1.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2_i2v_highnoise_pov_missionary_v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2_i2v_highnoise_pov_missionary_v1.0.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2_i2v_lownoise_pov_missionary_v1.0.safetensors" \
         "${TARGET_DIR}/loras/wan/wan2.2_i2v_lownoise_pov_missionary_v1.0.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - BreastPlay...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2_BreastPlay-v1-HighNoise-I2V_T2V.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2_BreastPlay-v1-HighNoise-I2V_T2V.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2_BreastPlay-v1-LowNoise-I2V_T2V.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2_BreastPlay-v1-LowNoise-I2V_T2V.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Anal Reverse Cowgirl...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22_i2v_anal_reverse_cowgirl_pov_high.safetensors" \
         "${TARGET_DIR}/loras/wan/wan22_i2v_anal_reverse_cowgirl_pov_high.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22_i2v_anal_reverse_cowgirl_pov_low.safetensors" \
         "${TARGET_DIR}/loras/wan/wan22_i2v_anal_reverse_cowgirl_pov_low.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Cowgirl...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors" \
         "${TARGET_DIR}/loras/wan/wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22.r3v3rs3_c0wg1rl-14b-Low-i2v_e70.safetensors" \
         "${TARGET_DIR}/loras/wan/wan22.r3v3rs3_c0wg1rl-14b-Low-i2v_e70.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - General...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/genitals_helper_v1.0_e219.safetensors" \
         "${TARGET_DIR}/loras/wan/genitals_helper_v1.0_e219.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Bounce Boobs...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/bounce_test_HighNoise-000005.safetensors" \
         "${TARGET_DIR}/loras/wan/bounce_test_HighNoise-000005.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/bounce_test_LowNoise-000005.safetensors" \
         "${TARGET_DIR}/loras/wan/bounce_test_LowNoise-000005.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Twerk...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/slop_twerk_HighNoise_merged3_7_v2.safetensors" \
         "${TARGET_DIR}/loras/wan/slop_twerk_HighNoise_merged3_7_v2.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/slop_twerk_LowNoise_merged3_7_v2.safetensors" \
         "${TARGET_DIR}/loras/wan/slop_twerk_LowNoise_merged3_7_v2.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}Downloading LoRA models - Hand Job...${NC}"
echo -e "${BLUE}=========================================${NC}"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20T2V%20-%20POV%20Hand%20Job%20-%20HIGH%2014B.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2 - T2V - POV Hand Job - HIGH 14B.safetensors"
safe_download "https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20T2V%20-%20POV%20Hand%20Job%20-%20LOW%2014B.safetensors" \
         "${TARGET_DIR}/loras/wan/Wan2.2 - T2V - POV Hand Job - LOW 14B.safetensors"

echo ""
echo -e "${BLUE}=========================================${NC}"
if [ ${#FAILED_DOWNLOADS[@]} -eq 0 ]; then
    echo -e "${GREEN}Download complete! All files downloaded successfully.${NC}"
else
    echo -e "${YELLOW}Download complete with some failures:${NC}"
    for failed in "${FAILED_DOWNLOADS[@]}"; do
        echo -e "  ${RED}✗${NC} $failed"
    done
    echo ""
    echo -e "${YELLOW}可以重新运行脚本来重试失败的下载${NC}"
fi
echo -e "${BLUE}=========================================${NC}"
echo ""
echo -e "${GREEN}Directory structure:${NC}"
find "${TARGET_DIR}" -type f -exec ls -lh {} \; 2>/dev/null || true
echo ""
echo -e "${GREEN}Total size:${NC}"
du -sh "${TARGET_DIR}" 2>/dev/null || echo "N/A"
echo ""
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}To upload to HuggingFace:${NC}"
echo -e "${BLUE}=========================================${NC}"
echo "  cd ${TARGET_DIR}"
echo "  huggingface-cli login"
echo "  huggingface-cli upload YOUR_USERNAME/comfyui-bj-models . --repo-type model"
echo ""

# 如果有失败的下载，返回非零状态码
if [ ${#FAILED_DOWNLOADS[@]} -gt 0 ]; then
    exit 1
fi
