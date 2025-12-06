# Android 上的 Visual Studio Code + 通过 SSH 远程开发（无根）

在 Android 上运行 Visual Studio Code 和/或 VSCodium 的指南，通过 SSH 远程运行代码。

## 架构流程

```
Android > Termux > (proot) Ubuntu > VSCode/VSCodium
```

## 其他方法

虽然还有以下替代方案：

1. **基于云端，仅前端**：github.dev、vscode.dev、GitHub Codespaces
2. **完整后端，本地执行**：code-server（在 proot 发行版上），在浏览器中打开
3. **Play 商店应用**：VScode for Android，基本上是一个网页应用，和 2 类一样

它们的共同点是都运行在浏览器中。没关系，但你不能做某些事情，比如通过 SSH 连接到远程机器。某些扩展不被基于网页的 VSCode 支持，而 remote-ssh 就是其中之一。

### 关于 Remote - Tunnel 扩展

但有个条件。尝试在 Android 上安装桌面 VSCode 并 SSH 连接到远程机器，最初只是概念验证，但在这个过程中，我发现 Microsoft 已经通过 **Remote - Tunnel** 扩展解决了这个问题，该扩展既支持桌面版，也支持网页版的 VSCode。

通过它，客户端可以通过安全隧道连接到安装了 VS Code 服务器的远程机器，无需使用 SSH！客户端可以远程运行代码，并在任何支持 vscode.dev 或 GitHub 代码空间等网页应用的浏览器中进行修改，使整个过程实现平台无关。

相比之下，在 Android 的 Termux 中 proot-ed 的 Ubuntu 上运行桌面 VSCode 则是较差的选择，原因有几个：

- Remote - Tunnel 更简单
- 延迟远低于用 VNC 桌面查看器来处理 Proot Ubuntu
- 功耗更低

如果你想试试 Remote - Tunnel，这里有 VSCode 开发者的快速视频，帮助你入门。更多信息请见[此处](https://code.visualstudio.com/docs/remote/tunnels)。

## 本指南

不过，这里有一份安装 VSCode/VSCodium 桌面版并通过 SSH 连接到远程桌面的指南。

按照本指南操作后，你将能够使用包含所有桌面扩展和功能的完整桌面应用。

## 先决条件

- **Termux**：从 [F-Droid](https://f-droid.org/) 或[官方页面](https://termux.dev/)（非 Play 商店）获取
- **Andronix**：从 Play 商店安装
- **VNC 查看器**：从 Play 商店安装，如 RealVNC
- **约 €2**：在你的银行账户里购买 Andronix 的 mod 发行版

> **付费发行版的理由**：虽然 Andronix 提供了多个免费发行版，但修改后的操作系统版本包含预装的 VSCode（及其他应用程序）。我尝试在免费发行版上手动安装 VSCode，但由于特定的补丁要求，失败了。

### 可选设备

- 键盘、鼠标和外接显示器
- 或者，在笔记本电脑和安卓设备上都配备一台笔记本 + 三星 DeX

## 修复 Android 12+ 导致分支子进程被杀害的问题

在 Android >=12 下，应用最多可生成的分支子进程数限制为 32 个。为了防止 Android 终止这些进程，你必须提高这个限制。

修复方案已经[在这里](https://andronix.app/blog/android-12-fork-bomb-fix/)，感谢 Andronix 的开发者。

内容相当详尽，所以只要按照你具体情况的步骤操作就行了。🎉

## 更新 Termux 中的仓库和包

打开 Termux 并运行：

```bash
termux-change-repo
```

选择"单镜像"并选择你的地区。更新包：

```bash
pkg update && \
pkg upgrade
```

## 安装 Ubuntu 发行版

### 在 Andronix 中：

1. 进入"Andronix Modded OS"，选择"Ubuntu XFCE"
2. 完成购买即可获得带密钥的下载链接
3. 安装命令会自动复制到剪贴板上

### 在 Termux 中：

1. （可选）创建一个目录供安装发行版（方便管理多个发行版）：
   ```bash
   mkdir ubun22 && \
   cd ubun22
   ```

2. 粘贴复制的安装命令（你可以从 Andronix 重新复制），然后运行。它会在当前目录里安装发行版

3. 请按照屏幕上的指示操作

> **注意**：你在安装时为用户设置的密码也会作为 VNC 密码，用来显示 Ubuntu 图形界面。

安装完成后，你将登录 Ubuntu 的用户账户（CLI）。你应该看到 `<user>@localhost:`。

## 启动 Ubuntu

每次打开 Termux，你都需要运行一个 bash 文件才能启动 Ubuntu。如果你安装后没有关闭 Termux，但看到 `<user>@localhost:`，可以跳过下一步继续。

在 Termux 中，运行上述命令生成的 bash 文件（在当前目录，ubun22）：

```bash
./start-andronix.sh
```

现在你应该以 Ubuntu 用户身份登录，并看到 `<user>@localhost:`。

启动桌面图形界面的 VNC 服务器：

```bash
vncserver-start
```

更新包（仅限首次运行）：

```bash
sudo apt update && \
sudo apt upgrade
```

选择你想要的分辨率后，它会在 `localhost:<port>` 启动 VNC 服务器，默认是 `localhost:1`。

> **重要**：不要关闭 Termux

### 在 VNC 查看器应用中：

1. 将地址设置为 `localhost:1`，并可选地给它命名
2. 输入你的用户密码（就是你在 Ubuntu 安装时设置的那个）才能访问它
3. 你现在应该会看到一个 Ubuntu 桌面

> **提示**：如果显示质量差或者某些图标加载不正常，可以在 VNC 应用中将画质设置为高。

## 终止 Ubuntu 会话

要正确终止 Ubuntu 会话，请执行以下操作：

### 1. 停止 VNC 服务器

在 Termux Ubuntu shell（和你启动 VNC 服务器的同一个 shell，`<user>@localhost:`），运行：

```bash
vncserver-stop
```

输入 `1` 并按回车以终止运行中的 VNC 服务器，地址为 `localhost:1`。

> **注意**：如果运行在不同的端口，就输入那个端口而不是 1。要验证，运行 `vncserver -list`，列出所有活跃的 VNC 服务器及其运行端口。

### 2. 断开 VNC 显示

在你的 VNC 查看器应用中断开 VNC 显示屏。

### 3. 登出 Ubuntu CLI

- **选项 1**：在终端按 `CTRL+D`
- **选项 2**：运行 `exit` 或 `logout`

这样你就可以登出 Ubuntu，现在你可以关闭 Termux 了（这里也可以按 `CTRL+D`、`exit` 或 `logout`）。

## 设置 Python、pip 等

如果不需要，可以直接跳到"问题与修复"部分。

1. **启动 Ubuntu**：启动 VNC 服务器，连接到 VNC 显示屏
2. **打开终端**并执行以下命令

### 添加 Python PPA

```bash
sudo apt install -y software-properties-common
```

### 安装 Python

```bash
sudo add-apt-repository ppa:deadsnakes/ppa && \
sudo apt update && \
sudo apt install python3.11
```

### 创建符号链接（可选）

如果你想创建一个符号链接，使 `python` 指向 `python3`：

```bash
sudo ln -sf /usr/bin/python3 /usr/bin/python
```

### 安装 pip 和 venv

```bash
sudo apt install python3-pip && \
sudo apt install python3.11-venv
```

### 安装 Jupyter（可选）

如果你想使用笔记本，安装 Jupyter：

```bash
sudo apt install jupyter ipykernel
```

## 问题与修复

启动 Ubuntu 图形界面后，你可能会发现虽然许多预装应用程序能正常工作，但有些则无法使用。特别是 Firefox 和 VSCode 可能需要修复。

> **注意**：从这里开始，所有命令都用 Ubuntu 终端运行，不要用 Termux。

### 修复 Firefox

**问题**：标签页崩溃，错误提示："啊！你的标签页崩溃了！"什么都打不开。

**修复方法**：

1. 打开 Firefox，在地址栏输入 `about:config`，然后按回车
2. 点击"接受风险并继续"
3. 在搜索偏好栏中，输入 `sandbox` 并：
   - 将 `media.cubeb-sandbox` 从 `true` 改为 `false`
   - 将 `security.sandbox.content.level` 从 `<num>` 改为 `0`
4. 重启 Firefox。现在应该能正常工作了。🎉

### 修复 VSCode/VSCodium

如果你想用 VSCodium 而不是 VSCode，可以从[官方源码](https://vscodium.com/)下载并安装。他们的问题是一样的，修复方法也一样。区别是什么？看到 `code` 的地方，请在下面所有命令中用 `codium` 替换。

**问题**：它无法启动。问题很多。

#### 步骤 1：验证是否启动

**图形启动**：在开始菜单中搜索 VSCode（VSCodium）并点击它。

> **注意**：它无法在我的设备（三星 S24 Ultra）启动，但看起来这个问题是 proot 安装的普遍问题。

如果它打开了，就跳到下一部分。

**终端启动**：运行

```bash
code
# 或 `codium`；从这里开始要注意...
```

如果它打开了，就跳到下一部分。

#### 步骤 2：解决 /proc/version: Permission denied 错误

如果你还在看这篇，VSCode 没有启动（大约需要 2-3 秒）。

当你运行 `code` 时，你可能会看到类似这样的错误：

```
grep: /proc/version: Permission denied
```

这是因为 `/usr/bin/code` 正在尝试访问 `/proc/version` 进行 WSL 安装检查，而 WSL 是 Android 中的受保护文件。

**修复方法**：注释掉相关代码

1. 安装你喜欢的文本编辑器（例如 gedit）：
   ```bash
   sudo apt install gedit
   ```

2. 编辑 code 文件（你可以通过运行 `which code` 来确认路径）：
   ```bash
   gedit /usr/bin/code
   ```

3. 找到这个 if 块：
   ```bash
   if grep -qi Microsoft /proc/version && [ -z "$DONT_PROMPT_WSL_INSTALL" ]; then
   ```

4. 将整个区块注释到对应的 `fi`；要么在每行开头加上 `#`，要么用 shell 注释包住块（以 `: '` 开头，以 `'` 结尾）。

   例如：
   ```bash
   : '
   if grep -qi Microsoft /proc/version && [ -z "$DONT_PROMPT_WSL_INSTALL" ]; then
           echo To use Visual Studio Code with the Windows Subsystem for Linux, please install Visual Studio Code in Windows and uninstall the Linux version in WSL. You can then use the `code` command in a WSL terminal just as you would in a normal command prompt. 1>&2
           printf Do you want to continue anyway? [y/N]  1>&2
           read -r YN
           YN=
           case  in
                   y | yes )
                   ;;
                   * )
                           exit 1
                   ;;
           esac
           echo To no longer see this prompt, start Visual Studio Code with the environment variable DONT_PROMPT_WSL_INSTALL defined. 1>&2
   fi
   '
   ```

5. 保存更改后，重新运行 `code`，`/proc/version: Permission denied` 应该会消失。🎉

#### 步骤 3：修复 SUID 沙箱错误

如果 VSCode 仍然无法启动，请运行：

```bash
code --verbose
```

你可能会看到类似这样的错误：

```
- [10548:0218/173116.917214:FATAL:setuid_sandbox_host.cc(163)]
The SUID sandbox helper binary was found, but is not configured correctly.
Rather than run without sandboxing I'm aborting now.
+ You need to make sure that /usr/share/code/chrome-sandbox is owned by root and has mode 4755.
```

**修复方法**：

在终端中，执行以下两个命令：

```bash
sudo chown root:root /usr/share/code/chrome-sandbox && \
sudo chmod 4755 /usr/share/code/chrome-sandbox
```

如果错误代码的路径不同，请用代码的错误信息中的路径替换 `/usr/share/code/chrome-sandbox`。

这基本上应该能解决问题。重新加载 Ubuntu 后再试一次运行代码（我没加载，所以还是执行了以下命令）。

如果它在这之后启动，请跳到下一部分。

如果还是启动不了，就运行：

```bash
echo 'export DONT_PROMT_WSL_INSTALL=true' >> ~/.bashrc && \
echo 'export ELECTRON_DISABLE_SANDBOX=1' >> ~/.bashrc && \
source ~/.bashrc
```

现在当你运行 `code`（`codium`）时，它应该能在你的安卓设备上成功启动 VSCode（VSCodium）。🦾🎉

> **提示**：有时，点击开始菜单或桌面图标启动 VSCode 时无法正常工作。在这种情况下，右键点击图标，选择"编辑启动器"。把命令设置为 `/usr/bin/code`（或者代码路径所在的位置）。现在，一切就绪 🎉

在 VSCode/VSCodium 中，根据你需要安装必要的软件包，比如语言、Jupyter、remote-ssh 等。

### 修复 Jupyter 内核加载错误

（假设你安装了必要的 Python 包：见本节）

在 VSCode 中使用 Python 笔记本时，你可能会遇到类似这样的错误：

```
- Failed to start the Kernel. 
/home/<user>/<workspace>/<py_venv_dir>/lib/python3.11/site-packages/jupyter_client/localinterfaces.py:56: 
- UserWarning: Unexpected error discovering local network interfaces: 
- [Errno 13] Permission denied ret = f(**kwargs) Permission denied (src/ip_resolver.cpp:542). 
+ View Jupyter log for further details.
```

这是 proot 已知的问题。

**修复方法**：

1. **在终端运行**：
   ```bash
   mkdir -p ~/jupyter_fix && \
   gedit ~/jupyter_fix/skip_getifaddrs.c
   ```

2. **将以下内容粘贴到 `~/jupyter_fix/skip_getifaddrs.c`**：
   ```c
   #include <errno.h>
   #include <ifaddrs.h>

   int getifaddrs(struct ifaddrs **ifap) {
       errno = EOPNOTSUPP;
       return -1;
   }
   ```

3. **编译成共享库**：
   ```bash
   gcc -shared -fPIC -o ~/jupyter_fix/skip_getifaddrs.so ~/jupyter_fix/skip_getifaddrs.c
   ```

4. **在 VSCode 中**：
   - 按 `Ctrl+Shift+P`，查找"Preferences: Open Settings (UI)"
   - 搜索"env file"，找"Python: Env File"
   - 确保路径是 `${workspaceFolder}/.env`。如果没有，就让它实现

5. **在工作区文件夹中**，创建（或编辑）一个名为 `.env` 的文件，并添加以下行：
   ```
   LD_PRELOAD=~/jupyter_fix/skip_getifaddrs.so
   ```

6. **重启 VSCode**，内核应该可以正常启动了。🎉

> **注意**：如果你用的是虚拟环境，确保安装了 Jupyter 和 ipywidgets，否则输出不会显示出来。

## 通过 VSCode/VSCodium 对远程机器进行 SSH 处理，用于远程开发

开箱即用，这没有什么大问题。但有些事情必须解决。

**上下文**：我在 Ubuntu（不是 Termux Android）里设置了 SSH 密钥。我连接了一个私人 VPN（使用 OpenVPN 应用（安卓版））。我还在 VSCode 安装了必要的 SSH 扩展。

### 问题

它成功通过 SSH 连接了远程机器，但无法识别远程机器中已有的内核和虚拟环境。

### 修复方法

在 VSCode 中 SSH 连接到远程机器后，在工作区目录中创建一个新的目录 `.vscode`，并在其中创建文件 `settings.json`。

在 `settings.json` 中，添加以下几行：

```json
{
    "python.defaultInterpreterPath": "<path>/<to>/your>/<venv>/bin/python<X>",
    "python.analysis.extraPaths": ["<path>/<to>/your>/<venv>/lib/python<X.XX>/site-packages"]
}
```

> **注意**：将路径和版本替换为 venv 的实际路径及其远程机器中的 Python 版本

保存它并重启 VSCode。现在，一切应该都能正常运行。🎉

## 其他应用

Andronix 修补了一些有用的软件：浏览器、GIMP、IDE 和 Libre Office。

> **注意**：在修复这个问题之前，我从 IDE 页面重新安装了 VSCode。它又弹出了一个新错误：非法指令，我认为这和我设备（三星 S24 Ultra）的 CPU 架构有关。所以，重新安装前先备份已安装的 VSCode。

## 总结

祝你编程愉快！🦾

---

## 关于

在 Android 上运行 Visual Studio Code 和/或 VSCodium，然后通过 SSH 连接到远程服务器进行远程开发的指南。不需要根。

## 相关主题

android, ssh, visual-studio, ubuntu, vscode, visual-studio-code, termux, dex, proot, remote-ssh, codium, vscodium, vscode-remote, andronix, proot-android, remote-development, samsung-dex, proot-distro, remote-tunnel, proot-distro-termux

