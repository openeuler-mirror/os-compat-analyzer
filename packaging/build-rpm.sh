#!/usr/bin/env bash
#
# 构建 os-checker 的 RPM 包。
#
# 用法：
#   packaging/build-rpm.sh                 # 构建当前架构的 RPM
#   VERSION=0.2.0 packaging/build-rpm.sh   # 指定版本号
#   RPM_TOPDIR=/path/to/rpmbuild packaging/build-rpm.sh
#
# 前置条件：
#   - rpmbuild、go、tar
#   - cmd/templates/report.html 已生成（可先执行 make frontend）
#
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"

NAME="os-checker"
SPEC_SRC="$SCRIPT_DIR/os-checker.spec"
SPEC_VERSION="$(sed -n 's/^Version:[[:space:]]*//p' "$SPEC_SRC" | head -n1)"
SPEC_RELEASE="$(sed -n 's/^Release:[[:space:]]*//p' "$SPEC_SRC" | head -n1 | sed 's/%{?dist}$//')"
VERSION="${VERSION:-$SPEC_VERSION}"
RELEASE="${RELEASE:-$SPEC_RELEASE}"
RPM_TOPDIR="${RPM_TOPDIR:-$REPO_DIR/rpmbuild}"
OUTPUT_DIR="${OUTPUT_DIR:-$REPO_DIR/dist}"

for tool in rpmbuild go tar; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "error: required tool not found: $tool" >&2
        exit 1
    fi
done

if [[ ! -f "$REPO_DIR/cmd/templates/report.html" ]]; then
    echo "error: $REPO_DIR/cmd/templates/report.html is missing" >&2
    echo "       run 'make frontend' first to build the embedded report template" >&2
    exit 1
fi

STAGE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/os-checker-rpm.XXXXXX")"
cleanup() {
    rm -rf "$STAGE_DIR"
}
trap cleanup EXIT

SRC_NAME="$NAME-$VERSION"
SRC_DIR="$STAGE_DIR/$SRC_NAME"
mkdir -p "$SRC_DIR" "$RPM_TOPDIR"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}

# 复制构建所需的源码，排除本地依赖、构建产物和测试数据。
cp -a \
    "$REPO_DIR/go.mod" \
    "$REPO_DIR/go.sum" \
    "$REPO_DIR/main.go" \
    "$REPO_DIR/Makefile" \
    "$REPO_DIR/cmd" \
    "$REPO_DIR/internal" \
    "$REPO_DIR/web" \
    "$REPO_DIR/docs" \
    "$SRC_DIR"/
rm -rf "$SRC_DIR/web/node_modules" "$SRC_DIR/web/dist"

# 将 Go 依赖放入源码包，使 RPM 构建无需联网。
(
    cd "$SRC_DIR"
    GOFLAGS=-mod=mod go mod vendor
)

tar -C "$STAGE_DIR" -czf "$RPM_TOPDIR/SOURCES/$SRC_NAME.tar.gz" "$SRC_NAME"

# 允许通过 VERSION/RELEASE 环境变量覆盖版本号；生成临时 spec，
# 避免源码 RPM 中使用动态宏导致重建失败。
SPEC_FILE="$SPEC_SRC"
if [[ "$VERSION" != "$SPEC_VERSION" || "$RELEASE" != "$SPEC_RELEASE" ]]; then
    SPEC_FILE="$STAGE_DIR/$NAME.spec"
    sed -e "s/^Version:.*/Version:        $VERSION/" \
        -e "s/^Release:.*/Release:        $RELEASE%{?dist}/" \
        "$SPEC_SRC" > "$SPEC_FILE"
fi

rpmbuild -ba \
    --define "_topdir $RPM_TOPDIR" \
    "$SPEC_FILE"

mkdir -p "$OUTPUT_DIR"
find "$RPM_TOPDIR/RPMS" "$RPM_TOPDIR/SRPMS" -type f -name "$NAME-*.rpm" \
    -exec cp -f {} "$OUTPUT_DIR"/ \;

echo
echo "RPM 构建完成，输出目录：$OUTPUT_DIR"
ls -lh "$OUTPUT_DIR"/"$NAME"-*.rpm