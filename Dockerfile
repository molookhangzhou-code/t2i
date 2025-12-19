FROM runpod/worker-comfyui:5.6.0-base

RUN sed -i \
    -e 's/^COMFY_API_AVAILABLE_INTERVAL_MS = [0-9]\+/COMFY_API_AVAILABLE_INTERVAL_MS = 500/' \
    -e 's/^COMFY_API_AVAILABLE_MAX_RETRIES = [0-9]\+/COMFY_API_AVAILABLE_MAX_RETRIES = 2000/' \
    /handler.py

# 关闭交互并固定时区
ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Etc/UTC \
    TRITON_CACHE_DIR=/opt/triton-cache \
    TORCHINDUCTOR_CACHE_DIR=/opt/inductor-cache

# 安装 C 编译器和开发库 (Triton 编译 CUDA kernel 需要)
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    g++ \
    python3-dev \
 && rm -rf /var/lib/apt/lists/*

# ========================================
# Custom Nodes - 仅 T2I 相关
# ========================================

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
RUN comfy-node-install https://github.com/yolain/ComfyUI-Easy-Use
RUN comfy-node-install https://github.com/ComfyAssets/ComfyUI-KikoTools

#nodes - Inpaint和其他功能
RUN comfy-node-install https://github.com/iacoposk8/ComfyUI-Fooocus-Inpaint-Wrapper
RUN comfy-node-install https://github.com/melMass/comfy_mtb

RUN comfy-node-install https://github.com/chflame163/ComfyUI_LayerStyle_Advance
RUN comfy-node-install https://github.com/filliptm/ComfyUI_Fill-Nodes

# ========================================
# Z-Image Turbo 模型下载
# 从 https://huggingface.co/zzl1183635474/t2i
# ========================================

# Diffusion Model (~12.3GB)
RUN comfy model download --url https://huggingface.co/zzl1183635474/t2i/resolve/main/diffusion_models/z_image_turbo_bf16.safetensors --relative-path models/diffusion_models --filename z_image_turbo_bf16.safetensors

# Text Encoder - Qwen 3 4B (~8GB)
RUN comfy model download --url https://huggingface.co/zzl1183635474/t2i/resolve/main/text_encoder/qwen_3_4b.safetensors --relative-path models/text_encoders --filename qwen_3_4b.safetensors

# VAE - Flux 1 VAE (~335MB)
RUN comfy model download --url https://huggingface.co/zzl1183635474/t2i/resolve/main/vae/ae.safetensors --relative-path models/vae --filename ae.safetensors

# 修改 handler.py
COPY modify_handler.py /tmp/modify_handler.py
RUN python3 /tmp/modify_handler.py && rm /tmp/modify_handler.py
