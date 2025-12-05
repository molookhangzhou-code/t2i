FROM runpod/worker-comfyui:5.5.0-base

RUN sed -i \
    -e 's/^COMFY_API_AVAILABLE_INTERVAL_MS = [0-9]\+/COMFY_API_AVAILABLE_INTERVAL_MS = 500/' \
    -e 's/^COMFY_API_AVAILABLE_MAX_RETRIES = [0-9]\+/COMFY_API_AVAILABLE_MAX_RETRIES = 2000/' \
    /handler.py

# 1) 关闭交互并固定时区（避免 tzdata 提示）
ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Etc/UTC

# 2) 用 BuildKit 缓存加速 + 同层 update/install + 无推荐包
#    并在最后清理 apt list 以减小镜像体积
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential clang python3-dev pkg-config ca-certificates \
 && rm -rf /var/lib/apt/lists/*

ENV CC=/usr/bin/clang CXX=/usr/bin/clang++ \
    TRITON_CACHE_DIR=/opt/triton-cache \
    TORCHINDUCTOR_CACHE_DIR=/opt/inductor-cache
RUN mkdir -p /opt/triton-cache /opt/inductor-cache && chmod -R 777 /opt/triton-cache /opt/inductor-cache

RUN pip install --upgrade gguf moviepy

#nodes - 视频处理相关
RUN comfy-node-install https://github.com/Fannovel16/ComfyUI-Frame-Interpolation
RUN comfy-node-install https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite
RUN comfy-node-install https://github.com/kijai/ComfyUI-GIMM-VFI
RUN comfy-node-install https://github.com/kijai/ComfyUI-KJNodes

#nodes - Wan视频相关
RUN comfy-node-install https://github.com/kijai/ComfyUI-WanVideoWrapper
RUN comfy-node-install https://github.com/stduhpf/ComfyUI-WanMoeKSampler

#nodes - 模型和工具
RUN comfy-node-install https://github.com/city96/ComfyUI-GGUF
RUN comfy-node-install https://github.com/ltdrdata/ComfyUI-Inspire-Pack
RUN comfy-node-install https://github.com/ltdrdata/ComfyUI-Impact-Pack
RUN comfy-node-install https://github.com/ltdrdata/was-node-suite-comfyui

#nodes - ControlNet和辅助工具
RUN comfy-node-install https://github.com/Fannovel16/comfyui_controlnet_aux
RUN comfy-node-install https://github.com/chflame163/ComfyUI_LayerStyle

#nodes - UI和工作流增强
RUN comfy-node-install https://github.com/rgthree/rgthree-comfy
RUN comfy-node-install https://github.com/chrisgoringe/cg-use-everywhere
RUN comfy-node-install https://github.com/YaserJaradeh/comfyui-yaser-nodes
RUN comfy-node-install https://github.com/yolain/ComfyUI-Easy-Use
RUN comfy-node-install https://github.com/ComfyAssets/ComfyUI-KikoTools

#nodes - Inpaint和其他功能
RUN comfy-node-install https://github.com/iacoposk8/ComfyUI-Fooocus-Inpaint-Wrapper
RUN comfy-node-install https://github.com/ClownsharkBatwing/RES4LYF
RUN comfy-node-install https://github.com/melMass/comfy_mtb

# wan2.2
# - unet
RUN comfy model download --url https://huggingface.co/QuantStack/Wan2.2-I2V-A14B-GGUF/resolve/main/HighNoise/Wan2.2-I2V-A14B-HighNoise-Q5_K_M.gguf --relative-path models/unet/wan --filename wan2.2_i2v_high_noise_14B_Q5_K_M.gguf
RUN comfy model download --url https://huggingface.co/QuantStack/Wan2.2-I2V-A14B-GGUF/resolve/main/LowNoise/Wan2.2-I2V-A14B-LowNoise-Q5_K_M.gguf  --relative-path models/unet/wan --filename wan2.2_i2v_low_noise_14B_Q5_K_M.gguf
# - vae
RUN comfy model download --url https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/vae/wan_2.1_vae.safetensors --relative-path models/vae --filename wan_2.1_vae.safetensors
# - text_encoders
RUN comfy model download --url https://huggingface.co/Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/main/split_files/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors --relative-path models/text_encoders --filename umt5_xxl_fp8_e4m3fn_scaled.safetensors
# -- 22-H-e8
RUN comfy model download --url https://huggingface.co/rahul7star/wan2.2Lora/resolve/main/NSFW-22-H-e8.safetensors --relative-path models/loras/wan --filename NSFW-22-H-e8.safetensors
RUN comfy model download --url https://huggingface.co/rahul7star/wan2.2Lora/resolve/main/NSFW-22-L-e8.safetensors --relative-path models/loras/wan --filename NSFW-22-L-e8.safetensors
# --BJ
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Blowjob%20-%20HIGH%2014B.safetensors --relative-path models/loras/wan --filename 'Wan2.2 - I2V - Blowjob - HIGH 14B.safetensors'
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Blowjob%20-%20LOW%2014B.safetensors --relative-path models/loras/wan --filename 'Wan2.2 - I2V - Blowjob - LOW 14B.safetensors'
# --iarcanar
RUN comfy model download --url https://huggingface.co/iarcanar/wan22_template/resolve/main/wan2.2-i2v-high-oral-insertion-v1.0.safetensors --relative-path models/loras/wan --filename wan2.2-i2v-high-oral-insertion-v1.0.safetensors
RUN comfy model download --url https://huggingface.co/iarcanar/wan22_template/resolve/main/wan2.2-i2v-low-oral-insertion-v1.0.safetensors --relative-path models/loras/wan --filename wan2.2-i2v-low-oral-insertion-v1.0.safetensors
# -- lightx2v
RUN comfy model download --url https://huggingface.co/lightx2v/Wan2.2-Lightning/resolve/main/Wan2.2-I2V-A14B-4steps-lora-rank64-Seko-V1/low_noise_model.safetensors --relative-path models/loras/wan --filename low_noise_model.safetensors
RUN comfy model download --url https://huggingface.co/lightx2v/Wan2.2-Lightning/resolve/main/Wan2.2-I2V-A14B-4steps-lora-rank64-Seko-V1/high_noise_model.safetensors --relative-path models/loras/wan --filename high_noise_model.safetensors
RUN comfy model download --url https://huggingface.co/lightx2v/Wan2.1-I2V-14B-480P-StepDistill-CfgDistill-Lightx2v/resolve/main/loras/Wan21_I2V_14B_lightx2v_cfg_step_distill_lora_rank64.safetensors --relative-path models/loras/wan --filename Wan21_I2V_14B_lightx2v_cfg_step_distill_lora_rank64.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/bj_tiny_selftagsvidOnly_set_1_2_3_4_5_w18-000027_converted.safetensors --relative-path models/loras/wan --filename bj_tiny_selftagsvidOnly_set_1_2_3_4_5_w18-000027_converted.safetensors

# --Missionary Sex (性交传教士体位)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Missionary%20Sex%20-%20HIGH%2014B.safetensors --relative-path models/loras/wan --filename 'Wan2.2 - I2V - Missionary Sex - HIGH 14B.safetensors'
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20I2V%20-%20Missionary%20Sex%20-%20LOW%2014B.safetensors --relative-path models/loras/wan --filename 'Wan2.2 - I2V - Missionary Sex - LOW 14B.safetensors'

# --Cumshot (射精)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/23High%20noise-Cumshot%20Aesthetics.safetensors --relative-path models/loras/wan --filename '23High noise-Cumshot Aesthetics.safetensors'
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/56Low%20noise-Cumshot%20Aesthetics.safetensors --relative-path models/loras/wan --filename '56Low noise-Cumshot Aesthetics.safetensors'
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-high-cumshot-v1.0.safetensors --relative-path models/loras/wan --filename wan2.2-i2v-high-cumshot-v1.0.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-low-cumshot-v1.0.safetensors --relative-path models/loras/wan --filename wan2.2-i2v-low-cumshot-v1.0.safetensors

# --Sex Smashcut (性爱快切/场景切换)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-high-sex-smashcut-v1.0.safetensors --relative-path models/loras/wan --filename wan2.2-i2v-high-sex-smashcut-v1.0.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2-i2v-low-sex-smashcut-v1.0.safetensors --relative-path models/loras/wan --filename wan2.2-i2v-low-sex-smashcut-v1.0.safetensors

# --Doggy Style (后入式)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/I2V_doggyslider_high.safetensors --relative-path models/loras/wan --filename I2V_doggyslider_high.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/I2V_doggyslider_low.safetensors --relative-path models/loras/wan --filename I2V_doggyslider_low.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/mql_doggy_a_wan22_t2v_v1_high_noise%20.safetensors --relative-path models/loras/wan --filename 'mql_doggy_a_wan22_t2v_v1_high_noise .safetensors'
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/mql_doggy_a_wan22_t2v_v1_low_noise.safetensors --relative-path models/loras/wan --filename mql_doggy_a_wan22_t2v_v1_low_noise.safetensors

# --POV Missionary (第一人称传教士体位)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/W22_HN_i2v_POV_Missionary_Insertion_v1.safetensors --relative-path models/loras/wan --filename W22_HN_i2v_POV_Missionary_Insertion_v1.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/W22_LN_i2v_POV_Missionary_Insertion_v1.safetensors --relative-path models/loras/wan --filename W22_LN_i2v_POV_Missionary_Insertion_v1.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2_i2v_highnoise_pov_missionary_v1.0.safetensors --relative-path models/loras/wan --filename wan2.2_i2v_highnoise_pov_missionary_v1.0.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan2.2_i2v_lownoise_pov_missionary_v1.0.safetensors --relative-path models/loras/wan --filename wan2.2_i2v_lownoise_pov_missionary_v1.0.safetensors

# --BreastPlay (乳交/玩弄胸部)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2_BreastPlay-v1-HighNoise-I2V_T2V.safetensors --relative-path models/loras/wan --filename Wan2.2_BreastPlay-v1-HighNoise-I2V_T2V.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2_BreastPlay-v1-LowNoise-I2V_T2V.safetensors --relative-path models/loras/wan --filename Wan2.2_BreastPlay-v1-LowNoise-I2V_T2V.safetensors

# --Anal Reverse Cowgirl (肛交反向女上位)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22_i2v_anal_reverse_cowgirl_pov_high.safetensors --relative-path models/loras/wan --filename wan22_i2v_anal_reverse_cowgirl_pov_high.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22_i2v_anal_reverse_cowgirl_pov_low.safetensors --relative-path models/loras/wan --filename wan22_i2v_anal_reverse_cowgirl_pov_low.safetensors

RUN comfy-node-install https://github.com/chflame163/ComfyUI_LayerStyle_Advance
RUN comfy-node-install https://github.com/chflame163/ComfyUI_LayerStyle
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
 && rm -rf /var/lib/apt/lists/*

RUN pip install sageattention==1.0.6 --no-build-isolation

RUN comfy-node-install https://github.com/filliptm/ComfyUI_Fill-Nodes

RUN comfy model download --url https://huggingface.co/laion/CLIP-ViT-H-14-laion2B-s32B-b79K/resolve/main/open_clip_model.safetensors --relative-path models/clip --filename CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors
RUN comfy model download --url https://huggingface.co/laion/CLIP-ViT-H-14-laion2B-s32B-b79K/resolve/main/open_clip_model.safetensors --relative-path models/clip_vision --filename CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors

RUN comfy model download --url https://huggingface.co/Kijai/GIMM-VFI_safetensors/resolve/main/gimmvfi_r_arb_lpips_fp32.safetensors --relative-path models/interpolation/gimm-vfi --filename gimmvfi_r_arb_lpips_fp32.safetensors


# --Cowgirl (女上位)
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors --relative-path models/loras/wan --filename wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/wan22.r3v3rs3_c0wg1rl-14b-Low-i2v_e70.safetensors --relative-path models/loras/wan --filename wan22.r3v3rs3_c0wg1rl-14b-High-i2v_e70.safetensors

# --general
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/genitals_helper_v1.0_e219.safetensors --relative-path models/loras/wan --filename genitals_helper_v1.0_e219.safetensors

# --bounceBoobs
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/bounce_test_HighNoise-000005.safetensors --relative-path models/loras/wan --filename bounce_test_HighNoise-000005.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/bounce_test_LowNoise-000005.safetensors --relative-path models/loras/wan --filename bounce_test_HighNoise-000005.safetensors

RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/slop_twerk_HighNoise_merged3_7_v2.safetensors --relative-path models/loras/wan --filename slop_twerk_HighNoise_merged3_7_v2.safetensors
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/slop_twerk_LowNoise_merged3_7_v2.safetensors --relative-path models/loras/wan --filename slop_twerk_LowNoise_merged3_7_v2.safetensors

# --Hand Job
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20T2V%20-%20POV%20Hand%20Job%20-%20HIGH%2014B.safetensors --relative-path models/loras/wan --filename "Wan2.2 - I2V - Blowjob - HIGH 14B.safetensors"
RUN comfy model download --url https://huggingface.co/zzl1183635474/MyModel/resolve/main/Wan2.2%20-%20T2V%20-%20POV%20Hand%20Job%20-%20LOW%2014B.safetensors --relative-path models/loras/wan --filename "Wan2.2 - I2V - Blowjob - LOW 14B.safetensors"

COPY modify_handler.py /tmp/modify_handler.py

RUN uv run /tmp/modify_handler.py && rm /tmp/modify_handler.py

