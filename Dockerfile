FROM runpod/worker-comfyui:5.5.0-base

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
#nodes
RUN comfy-node-install https://github.com/Fannovel16/ComfyUI-Frame-Interpolation
RUN comfy-node-install https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite
RUN comfy-node-install https://github.com/ltdrdata/ComfyUI-Inspire-Pack
RUN comfy-node-install https://github.com/kijai/ComfyUI-KJNodes
RUN comfy-node-install https://github.com/kijai/ComfyUI-WanVideoWrapper
RUN comfy-node-install https://github.com/kijai/ComfyUI-GIMM-VFI
RUN comfy-node-install https://github.com/Fannovel16/comfyui_controlnet_aux
RUN comfy-node-install https://github.com/kijai/ComfyUI-KJNodes
RUN comfy-node-install https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite
RUN comfy-node-install https://github.com/city96/ComfyUI-GGUF
RUN comfy-node-install https://github.com/rgthree/rgthree-comfy
RUN comfy-node-install https://github.com/ClownsharkBatwing/RES4LYF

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

RUN pip install 'sageattention==1.0.6'
RUN comfy-node-install https://github.com/melMass/comfy_mtb