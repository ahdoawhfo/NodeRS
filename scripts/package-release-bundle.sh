#!/usr/bin/env bash
set -euo pipefail

BIN_NAME="${BIN_NAME:-noders}"
RELEASE_TAG=""
TARGET=""
ASSET_SUFFIX=""

usage() {
  cat <<'EOF'
Usage: package-release-bundle.sh --release-tag <tag> --target <rust-target> --asset-suffix <suffix>
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --release-tag)
      RELEASE_TAG="$2"
      shift 2
      ;;
    --target)
      TARGET="$2"
      shift 2
      ;;
    --asset-suffix)
      ASSET_SUFFIX="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

[[ -n "$RELEASE_TAG" && -n "$TARGET" && -n "$ASSET_SUFFIX" ]] || {
  usage >&2
  exit 1
}

package_dir="dist/${BIN_NAME}-${RELEASE_TAG}-${ASSET_SUFFIX}"
rm -rf "$package_dir"
mkdir -p "$package_dir/packaging/systemd" "$package_dir/packaging/openrc" "$package_dir/lib"
cp "target/${TARGET}/release/${BIN_NAME}" "$package_dir/${BIN_NAME}"
cp README.md LICENSE config.example.toml "$package_dir/"
cp scripts/install.sh "$package_dir/install.sh"
cp scripts/install-openrc.sh "$package_dir/install-openrc.sh"
cp scripts/lib/install-common.sh "$package_dir/lib/install-common.sh"
cp scripts/upgrade.sh "$package_dir/upgrade.sh"
if [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
  printf '%s\n' "$GITHUB_REPOSITORY" > "$package_dir/release-repository"
fi
cp packaging/systemd/noders.service "$package_dir/packaging/systemd/noders.service"
cp packaging/systemd/noders-update-check.{service,timer} "$package_dir/packaging/systemd/"
cp packaging/openrc/noders-update-check "$package_dir/packaging/openrc/"
chmod +x "$package_dir/install.sh" "$package_dir/install-openrc.sh" "$package_dir/upgrade.sh" "$package_dir/${BIN_NAME}"
binary_checksum="$(sha256sum "$package_dir/${BIN_NAME}")"
printf '%s %s\n' "$RELEASE_TAG" "${binary_checksum%% *}" > "$package_dir/installed-release"
tar -C dist -czf "${package_dir}.tar.gz" "$(basename "$package_dir")"
(
  cd dist
  archive="$(basename "$package_dir").tar.gz"
  sha256sum "$archive" > "$archive.sha256"
)
