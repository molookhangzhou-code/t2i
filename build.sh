#!/bin/bash
# Hybrid build script: Docker build + Bazel management
# This script handles the complex Dockerfile then integrates with Bazel

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

IMAGE_NAME="${IMAGE_NAME:-comfyui-bj}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
REGISTRY="${REGISTRY:-}"

echo "=========================================="
echo "ComfyUI-BJ Docker Build Script"
echo "=========================================="

# Function to show usage
usage() {
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  build       Build Docker image using Dockerfile"
    echo "  bazel       Build using Bazel (base layer only)"
    echo "  push        Push image to registry"
    echo "  load        Load Bazel tarball to Docker"
    echo "  clean       Clean Bazel cache"
    echo ""
    echo "Environment Variables:"
    echo "  IMAGE_NAME  Image name (default: comfyui-bj)"
    echo "  IMAGE_TAG   Image tag (default: latest)"
    echo "  REGISTRY    Registry URL (optional)"
    exit 1
}

# Docker build (recommended for this complex Dockerfile)
docker_build() {
    echo "Building Docker image: ${IMAGE_NAME}:${IMAGE_TAG}"
    docker build \
        --progress=plain \
        -t "${IMAGE_NAME}:${IMAGE_TAG}" \
        .
    echo "✓ Docker build complete: ${IMAGE_NAME}:${IMAGE_TAG}"
}

# Bazel build (for base layer only)
bazel_build() {
    echo "Building with Bazel..."
    bazel build //:comfyui_bj_tarball
    echo "✓ Bazel build complete"
    echo "Tarball: bazel-bin/comfyui_bj_tarball/tarball.tar"
}

# Load Bazel tarball to Docker
bazel_load() {
    echo "Loading Bazel tarball to Docker..."
    bazel build //:comfyui_bj_tarball
    docker load < bazel-bin/comfyui_bj_tarball/tarball.tar
    echo "✓ Image loaded: comfyui-bj:bazel"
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

# Clean Bazel cache
clean() {
    echo "Cleaning Bazel cache..."
    bazel clean --expunge
    echo "✓ Clean complete"
}

# Main
case "${1:-build}" in
    build)
        docker_build
        ;;
    bazel)
        bazel_build
        ;;
    load)
        bazel_load
        ;;
    push)
        push_image
        ;;
    clean)
        clean
        ;;
    help|--help|-h)
        usage
        ;;
    *)
        echo "Unknown command: $1"
        usage
        ;;
esac
