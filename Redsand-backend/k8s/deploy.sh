#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────────────
# Redsand — Kubernetes deploy helper
# Usage:
#   ./k8s/deploy.sh build              # Build & push Docker image
#   ./k8s/deploy.sh apply dev          # Apply dev overlay
#   ./k8s/deploy.sh apply prod         # Apply prod overlay
#   ./k8s/deploy.sh rollout dev        # Watch rollout status
#   ./k8s/deploy.sh secrets            # Print base64 helper for secret values
# ──────────────────────────────────────────────────────────────────────────────
set -euo pipefail

REGISTRY="${REGISTRY:-ghcr.io/your-org/redsand-app}"
TAG="${TAG:-$(git rev-parse --short HEAD)}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  grep '^#   ' "$0" | sed 's/^# /  /'
  exit 1
}

cmd_build() {
  echo "Building image $REGISTRY:$TAG ..."
  docker build -t "$REGISTRY:$TAG" -t "$REGISTRY:latest" "$SCRIPT_DIR/.."
  echo "Pushing image ..."
  docker push "$REGISTRY:$TAG"
  docker push "$REGISTRY:latest"
  echo "Done. Image: $REGISTRY:$TAG"
}

cmd_apply() {
  local env="${1:-dev}"
  local overlay="$SCRIPT_DIR/overlays/$env"
  if [[ ! -d "$overlay" ]]; then
    echo "Unknown overlay: $env (available: dev, prod)"
    exit 1
  fi
  echo "Applying $env overlay ..."
  # Patch image tag
  cd "$SCRIPT_DIR/.."
  kustomize edit set image "redsand-app=$REGISTRY:$TAG" 2>/dev/null || true
  kubectl apply -k "$overlay"
  echo "Applied. Waiting for rollout ..."
  kubectl rollout status deployment/redsand-app -n redsand --timeout=300s
}

cmd_rollout() {
  local env="${1:-dev}"
  kubectl rollout status deployment/redsand-app -n redsand --watch
}

cmd_secrets() {
  echo ""
  echo "Generate base64 values for k8s/base/secret.yaml:"
  echo ""
  for key in \
    POSTGRES_PASSWORD \
    JWT_SECRET \
    JWT_REFRESH_SECRET \
    GOOGLE_CLIENT_ID \
    GOOGLE_CLIENT_SECRET \
    GOOGLE_CALLBACK_URL \
    SMTP_USER \
    SMTP_PASS \
    TWILIO_ACCOUNT_SID \
    TWILIO_AUTH_TOKEN \
    TWILIO_PHONE_NUMBER \
    META_WHATSAPP_TOKEN \
    META_PHONE_NUMBER_ID \
    FIREBASE_PROJECT_ID \
    FIREBASE_PRIVATE_KEY \
    FIREBASE_CLIENT_EMAIL \
    RAZORPAY_KEY_ID \
    RAZORPAY_KEY_SECRET \
    RAZORPAY_WEBHOOK_SECRET \
    STRIPE_SECRET_KEY \
    STRIPE_WEBHOOK_SECRET \
    AWS_ACCESS_KEY_ID \
    AWS_SECRET_ACCESS_KEY \
    AWS_S3_BUCKET \
    CRON_SECRET; do
    read -rsp "  $key: " val
    echo ""
    echo "  $key: $(echo -n "$val" | base64)"
  done
}

case "${1:-}" in
  build)    cmd_build ;;
  apply)    cmd_apply "${2:-dev}" ;;
  rollout)  cmd_rollout "${2:-dev}" ;;
  secrets)  cmd_secrets ;;
  *)        usage ;;
esac
