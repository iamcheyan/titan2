# Unihertz Titan 2 Root 指南（Mac版）

本指南将说明如何在Mac上对Unihertz Titan 2进行Root并安装Magisk。

**⚠️ 警告：**
- 解锁Bootloader会完全清除设备数据，请提前备份重要数据
- Root后，部分应用（特别是银行类应用）可能无法正常工作
- 本操作风险自负

## 目录

1. [所需工具安装](#所需工具安装)
2. [事前准备](#事前准备)
3. [获取固件和init_boot.img](#获取固件和init_bootimg)
4. [Root步骤详解](#root步骤详解)
5. [验证Root状态](#验证root状态)
6. [状态检查命令](#状态检查命令)
7. [故障排除](#故障排除)

---

## 所需工具安装

### 1. 安装ADB和Fastboot

使用Homebrew进行安装：

```bash
brew install android-platform-tools
```

安装完成后，验证安装：

```bash
adb version
fastboot --version
```

### 2. 安装Magisk

1. 从[Magisk官方发布页面](https://github.com/topjohnwu/Magisk/releases)下载最新的`Magisk.apk`
2. 将下载的APK文件传输到Titan 2并安装

---

## 事前准备

### 步骤1：启用开发者选项

**目的：** 开启开发者模式，才能使用USB调试等功能。

**操作：**
1. 打开手机**设置**应用
2. 找到并进入**关于手机**（About phone）
3. 找到**版本号**（Build number）这一项
4. **连续快速点击版本号7次**（会看到提示"再点击X次即可成为开发者"）
5. 看到"您已成为开发者"的提示后，返回设置主界面

**提示：** 如果找不到"关于手机"，可能在不同位置，搜索"版本号"或"Build number"即可。

### 步骤2：启用USB调试和OEM解锁

**目的：** 允许电脑通过USB控制手机，并允许解锁Bootloader。

**操作：**
1. 返回**设置**主界面
2. 进入**系统**（System）
3. 找到并进入**开发者选项**（Developer options）
4. 打开**USB调试**（USB debugging）开关
5. 打开**OEM解锁**（OEM unlocking）开关

**重要提示：**
- 如果看不到"开发者选项"，说明步骤1没有成功，请重新操作步骤1
- 启用USB调试时，手机会弹出确认对话框，点击"确定"即可

---

## 获取固件和init_boot.img

### 步骤1：识别固件版本（重要）

**⚠️ 警告：选择错误的固件版本会导致设备变砖！**

在下载固件之前，必须先确认您设备的固件版本类型。

#### 1.1 查询系统构建分支

将手机连接到Mac，执行以下命令：

```bash
adb shell getprop ro.build.flavor
```

**示例结果：**
```
sys_mssi_64_64only_ww_armv82_g71v78c2k_dfl_tee-user
```

#### 1.2 判断固件类型

从命令结果中查找关键字段：

| 字段片段 | 意义 | 对应固件类型 |
|---------|------|------------|
| `...dfl_tee...` | TEE安全方案 | TEE固件 |
| `...dfl_eea...` | 欧洲EEA版本 | EEA固件 |
| `ww` | World Wide（全球版） | 不代表EEA |

**关键判断点：**

| 显示值 | 对应固件分支 | 下载文件示例名 |
|--------|------------|--------------|
| `...dfl_tee...` | TEE固件 | `g71v78c2k_dfl_tee.zip` |
| `...dfl_eea...` | EEA固件 | `g71v78c2k_dfl_eea.zip` |

**示例：**
如果命令返回包含 `g71v78c2k_dfl_tee`，则应选择TEE固件，例如：`2025111916_g71v78c2k_dfl_tee.zip`

#### 1.3 为什么不能选错？

| 固件选错 | 潜在后果 |
|---------|---------|
| TEE手机刷EEA固件 | 启动失败 / 触屏失效 / Modem不工作 |
| EEA手机刷TEE固件 | 卡logo / 无法救砖 |

### 步骤2：下载固件

根据步骤1识别的固件类型，从以下链接下载对应的固件：

**固件下载链接：**
https://drive.google.com/drive/folders/122rcnaWHDoRbJMmgMxdaRfMElZonQiOg

**注意：** 确保下载的固件文件名与您识别的固件类型匹配。

### 步骤3：提取init_boot.img

1. 下载并解压固件包
2. 在固件包中找到`init_boot.img`文件
3. 将`init_boot.img`复制到Mac上的工作目录

**验证固件类型：**
- TEE固件包中应包含`tee.img`文件
- 如果包含`tee.img`，说明是TEE支持机型，符合TEE版本特征

**重要提示：** 确保使用的`init_boot.img`与您手机当前的系统版本完全匹配，否则会导致刷机失败或设备变砖。

---

## Root步骤详解

### 目标流程

解锁 Bootloader → Patch init_boot → 刷入 Patched init_boot → 获得 Root 权限（Magisk）

### 步骤1：进入Fastboot模式

将手机连接到Mac，然后执行：

```bash
adb reboot fastboot
```

或者手动进入：
- 关机状态下，同时按住**电源键**和**音量下键**，直到进入Fastboot模式

### 步骤2：解锁Bootloader（重要）

**这是最关键的一步，必须成功解锁才能继续。**

执行以下命令：

```bash
fastboot flashing unlock
fastboot flashing unlock_critical
```

**操作：**
1. 手机会显示确认界面，选择**Yes**确认解锁
2. 解锁完成后，手机会自动重启并清除所有数据
3. 重启后，**重新进入系统设置，再次启用OEM解锁和USB调试**（解锁后这些设置会被重置）
4. 再次进入Fastboot模式：

```bash
adb reboot fastboot
```

### 步骤3：验证Bootloader解锁状态

在继续之前，确认解锁是否成功：

```bash
fastboot getvar unlocked
fastboot getvar secure
```

**正确结果应该是：**
```
unlocked: yes
secure: no
```

如果结果不是这样，`init_boot`无法写入，后续步骤会失败。请重新执行步骤2。

### 步骤4：准备Patched init_boot.img

#### 4.1 将init_boot.img传输到手机

```bash
adb push init_boot.img /sdcard/Download/
```

#### 4.2 在手机上使用Magisk修补init_boot.img

1. 打开手机上的**Magisk**应用
2. 点击首页的**"安装 / Install"**按钮
3. 选择**"修补一个文件 / Select and Patch a File"**
4. 选择文件：`/sdcard/Download/init_boot.img`
5. 等待修补完成

Magisk会生成修补后的镜像，位置通常是：
```
/sdcard/Download/magisk_patched-XXXX.img
```

#### 4.3 将修补后的镜像拉回电脑

```bash
adb pull /sdcard/Download/magisk_patched*.img .
```

验证文件：

```bash
ls -lh magisk_patched*.img
```

确认文件存在且大小合理（通常与原始init_boot.img相近）。

### 步骤5：刷入Patched init_boot.img

**这是最关键的一步，将Root权限刷入系统。**

确保手机处于Fastboot模式，然后执行：

```bash
fastboot flash init_boot magisk_patched*.img
```

**注意：** 将`magisk_patched*.img`替换为您实际的文件名。

### 步骤6：重启系统

```bash
fastboot reboot
```

手机将重启进入系统。

---

## 验证Root状态

### 方式A：通过Magisk应用验证

1. 打开手机上的**Magisk**应用
2. 如果Root成功，应该能看到：
   - Magisk已安装并运行
   - 可以开启**Superuser**管理功能

### 方式B：通过命令行验证

在Mac上执行：

```bash
adb shell
su
```

如果Root成功，命令提示符会从`$`变为`#`，表示已获得root权限。

输入`exit`两次可以退出。

---

## 状态检查命令

### 检查Bootloader解锁状态

在Fastboot模式下：

```bash
fastboot getvar unlocked
fastboot getvar secure
```

**期望结果：**
- `unlocked: yes` - Bootloader已解锁
- `secure: no` - 安全模式已关闭

### 检查ADB连接

```bash
adb devices
```

应该能看到设备列表，状态为`device`。

### 检查Fastboot连接

在Fastboot模式下：

```bash
fastboot devices
```

应该能看到设备列表。

### 检查系统构建信息

```bash
adb shell getprop ro.build.flavor
```

用于确认固件版本类型（TEE或EEA）。

---

## 故障排除

### 问题1：无法解锁Bootloader

**可能原因：**
- OEM解锁选项未启用
- 设备制造商限制

**解决方法：**
- 确认已启用OEM解锁选项
- 某些设备可能需要等待7天解锁等待期

### 问题2：fastboot flash失败

**可能原因：**
- Bootloader未完全解锁
- 使用了错误的init_boot.img版本
- 固件版本不匹配（TEE/EEA混淆）

**解决方法：**
- 使用`fastboot getvar unlocked`确认解锁状态
- 使用`adb shell getprop ro.build.flavor`确认固件类型
- 确保使用的init_boot.img与系统版本和固件类型完全匹配

### 问题3：刷机后设备无法启动

**可能原因：**
- 使用了错误的固件版本（TEE/EEA混淆）
- init_boot.img版本不匹配

**解决方法：**
- 确认固件类型是否正确（参考[识别固件版本](#步骤1识别固件版本重要)）
- 重新下载正确版本的固件
- 如果设备完全无法启动，可能需要使用SP Flash Tool等工具进行救砖

### 问题4：Root后无法使用某些应用

**可能原因：**
- 应用检测到Root权限

**解决方法：**
- 使用Magisk Hide功能隐藏Root
- 或考虑使用KernelSU等其他Root方案

---

## 后续步骤

Root成功后，您可以：

- 在Termux中使用root权限配置VSCode SSH开发环境
- 安装需要Root权限的应用和模块
- 进行系统级定制

如需配置KernelSU或其他Root隐藏方案，请提供内核版本号（设置 → 关于手机 → 内核版本）。

---

## 快速参考

### 一句话完整流程

解锁两次 → Patch init_boot → Fastboot Flash → 重启验证 su

### 关键命令序列

```bash
# 1. 确认固件版本（重要！）
adb shell getprop ro.build.flavor

# 2. 进入Fastboot
adb reboot fastboot

# 3. 解锁Bootloader
fastboot flashing unlock
fastboot flashing unlock_critical

# 4. 验证解锁状态
fastboot getvar unlocked
fastboot getvar secure

# 5. 刷入Patched init_boot
fastboot flash init_boot magisk_patched*.img

# 6. 重启
fastboot reboot

# 7. 验证Root
adb shell
su
```

### 固件版本识别快速参考

| 命令结果包含 | 应选择固件 | 示例文件名 |
|------------|----------|----------|
| `dfl_tee` | TEE固件 | `g71v78c2k_dfl_tee.zip` |
| `dfl_eea` | EEA固件 | `g71v78c2k_dfl_eea.zip` |

---

## 附录：固件版本识别详细说明

### 系统构建信息字段说明

执行 `adb shell getprop ro.build.flavor` 后，结果示例：
```
sys_mssi_64_64only_ww_armv82_g71v78c2k_dfl_tee-user
```

**字段分解：**

| 字段片段 | 说明 |
|---------|------|
| `sys_mssi_64_64only` | 系统架构信息 |
| `ww` | World Wide（全球版），不代表EEA |
| `armv82` | ARM架构版本 |
| `g71v78c2k_dfl_tee` | **关键字段**：固件类型标识 |
| `user` | 构建类型（user/release版本） |

### TEE固件验证

在固件包中查找以下文件确认TEE固件：
- `tee.img` - TEE安全方案镜像文件

如果固件包中包含`tee.img`，则说明是TEE支持机型，符合TEE版本特征。
