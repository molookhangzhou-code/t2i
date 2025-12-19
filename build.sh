#!/bin/bash
# Docker build script for Z-Image T2I
# 简化的构建脚本，移除了Bazel支持

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

IMAGE_NAME="${IMAGE_NAME:-comfyui-t2i}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
REGISTRY="${REGISTRY:-}"

echo "=========================================="
echo "Z-Image T2I Docker Build Script"
echo "=========================================="

# Function to show usage
usage() {
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  build       Build Docker image (with models embedded)"
    echo "  modelcache  Build Docker image (for runpod cached models)"
    echo "  push        Push image to registry"
    echo ""
    echo "Environment Variables:"
    echo "  IMAGE_NAME  Image name (default: comfyui-t2i)"
    echo "  IMAGE_TAG   Image tag (default: latest)"
    echo "  REGISTRY    Registry URL (optional)"
    exit 1
}

# Docker build with embedded models
docker_build() {
    echo "Building Docker image: ${IMAGE_NAME}:${IMAGE_TAG}"
    docker build \
        --progress=plain \
        -f Dockerfile \
        -t "${IMAGE_NAME}:${IMAGE_TAG}" \
        .
    echo "✓ Docker build complete: ${IMAGE_NAME}:${IMAGE_TAG}"
}

# Docker build for modelcache (runpod cached models)
docker_build_modelcache() {
    echo "Building Docker image (modelcache): ${IMAGE_NAME}:${IMAGE_TAG}-modelcache"
    docker build \
        --progress=plain \
        -f Dockerfile.modelcache \
        -t "${IMAGE_NAME}:${IMAGE_TAG}-modelcache" \
        .
    echo "✓ Docker build complete: ${IMAGE_NAME}:${IMAGE_TAG}-modelcache"
}

# Push to registry
push_image() {
    if [ -z "$REGISTRY" ]; then
        echo "Error: REGISTRY environment variable not set"
        exit 1
    fi

    FULL_TAG="${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
    echo "Pushing to: ${FULL_TAG}"
    docker tag "${IMAGE_NAME}:${IMAGE_TAG}" "${FULL_TAG}"
    docker push "${FULL_TAG}"
    echo "✓ Push complete: ${FULL_TAG}"
}

# Main
case "${1:-build}" in
    build)
        docker_build
        ;;
    modelcache)
        docker_build_modelcache
        ;;
    push)
        push_image
        ;;
    help|--help|-h)
        usage
        ;;
    *)
        echo "Unknown command: $1"
        usage
        ;;
esac
