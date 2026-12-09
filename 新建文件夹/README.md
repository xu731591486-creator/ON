# 局域网远程关机（巨魔 TrollStore 版）

包含 **电脑端接收服务（Python）** 与 **iPhone 端控制软件（SwiftUI 源码 + 自动打包脚本）**。

## 一、电脑端配置

1. 打开 `pc_server/config.json`，修改 `token`（安全密钥，默认 `change_me_123`）和端口（默认 `8899`）。
2. **Windows 用户**：
   - 确保已安装 Python 3（安装时勾选 Add Python to PATH）。
   - 双击运行 `pc_server/install_windows_autostart.bat`，会自动添加开机静默自启并立即启动服务。
   - 首次启动时若弹出 Windows 防火墙提示，请勾选允许“专用网络”通信。
3. **macOS / Linux 用户**：
   - 运行 `python3 pc_server/pc_shutdown_server.py`。
   - 若需免密执行 `shutdown`，可执行 `sudo visudo` 为当前用户添加 `/sbin/shutdown` 的 `NOPASSWD` 权限。

## 二、编译生成巨魔 `.ipa` 安装包

### 方式 A：没有 Mac（使用 GitHub Actions 云端免费编译）
1. 在 GitHub 新建一个私有或公开仓库，将本压缩包内的所有文件（注意包含隐藏目录 `.github`）上传到仓库。
2. 进入仓库的 **Actions** 页面，运行 **Build TrollStore IPA** 工作流。
3. 等待约 2 分钟编译完成后，在页面底部的 **Artifacts** 中下载 `RemoteShutdown-TrollStore-IPA` 压缩包，解压即可得到 `RemoteShutdown-TrollStore.ipa`。

### 方式 B：本地有 Mac + Xcode
1. 在终端进入本目录，执行：
   ```bash
   chmod +x build_trollstore_ipa.sh
   ./build_trollstore_ipa.sh
   ```
2. 同目录下会生成 `RemoteShutdown-TrollStore.ipa`。

## 三、巨魔安装与使用

1. 将 `RemoteShutdown-TrollStore.ipa` 发送到 iPhone（隔空投送或“文件”App），分享并使用 **TrollStore** 打开安装。
2. 打开“远程关机”App，填入电脑的局域网 IP（可在电脑命令行输入 `ipconfig` 或 `ifconfig` 查看）、端口和 `config.json` 中一致的密钥。
3. 点击**测试连接**，首次弹出本地网络权限时选择**允许**，显示已连接后即可使用关机、重启、睡眠及取消关机功能。
