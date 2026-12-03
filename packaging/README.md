# RPM 打包

本目录包含 `os-checker` 的 RPM 打包文件。

## 构建

```bash
# 1. 如前端模板尚未生成，先构建前端（需要 Node.js/npm）
make frontend

# 2. 构建 RPM
make rpm
# 或
./packaging/build-rpm.sh
```

构建产物输出到 `dist/`：

- `os-checker-<version>-<release>.<arch>.rpm`：二进制安装包
- `os-checker-<version>-<release>.src.rpm`：源码包，可用于 `rpmbuild --rebuild`

中间文件位于项目根目录的 `rpmbuild/`，两个目录均已加入 `.gitignore`。

## 自定义版本

```bash
VERSION=0.2.0 RELEASE=1 ./packaging/build-rpm.sh
```

## 安装

```bash
sudo dnf install ./dist/os-checker-0.1.0-1.aarch64.rpm
# 或
sudo rpm -ivh ./dist/os-checker-0.1.0-1.aarch64.rpm
```

安装后可直接运行：

```bash
os-checker collect -o os_a.json
os-checker collect -o os_b.json
os-checker report os_a.json os_b.json -o report.html
```

## 说明

- 安装包只包含静态链接的 `/usr/bin/os-checker`，运行时依赖 `rpm` 命令。
- 前端报告模板已内嵌在二进制中，运行 `report` 不需要 Node.js 或网络。
- RPM 构建会执行 `go mod vendor` 将依赖打入源码包，因此 `rpmbuild` 阶段无需联网。
- 源码树当前没有许可证文件，spec 中的 `License` 暂填为 `Proprietary`；如项目使用其他许可证，请同步修改 `os-checker.spec`。