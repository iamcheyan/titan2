# Android + Magisk + Ubuntu 22.04 Chroot 完整教程

本指南记录在 Titan2（Android + Magisk）上部署 Ubuntu 22.04 cloudimg 的完整步骤。

## 概述

实现功能：
- 全 root 权限的 Ubuntu chroot 环境
- 自动挂载 proc/sys/dev/devpts
- SSH 服务器（2222 端口）
- 手机开机自动启动 Ubuntu
- 完全独立于 Termux
- Mac/PC 可直接 SSH 登录 Ubuntu

## 准备工作

### 必需条件

- Titan2（已 root，已安装 Magisk）
- USB 调试已开启
- Ubuntu cloudimg ARM64 rootfs

### 下载 Ubuntu rootfs

下载地址：
```
https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-arm64-root.tar.xz
```

将文件推送到手机：
```bash
adb push jammy-server-cloudimg-arm64-root.tar.xz /sdcard/
```

## 步骤 1：解压 Ubuntu rootfs

在 Android shell 中执行：

```bash
su
mkdir -p /data/adb/ubuntu
cd /data/adb/ubuntu
tar -xf /sdcard/jammy-server-cloudimg-arm64-root.tar.xz
```

解压后应看到以下目录结构：
```
bin/
etc/
usr/
var/
dev/
proc/
sys/
root/
...
```

## 步骤 2：创建 chroot 脚本

chroot スクリプトについては、[chroot.sh](./chroot.sh) を参照してください。

脚本说明：
- 自动创建必要的目录结构
- 自动挂载 proc/sys/dev/devpts
- 清空 Android 环境变量，避免 PATH 污染
- 使用 `/usr/bin/env -i` 确保环境干净

## 步骤 3：修复 DNS 配置

Ubuntu cloudimg 默认的 `/etc/resolv.conf` 是一个指向 systemd-resolved 的符号链接，在无 systemd 的 chroot 环境中会失效。

进入 chroot：
```bash
sh /data/adb/ubuntu/chroot.sh
```

检查 resolv.conf 状态：
```bash
ls -l /etc/resolv.conf
```

如果显示为符号链接，删除并重新创建：
```bash
rm -f /etc/resolv.conf
cat > /etc/resolv.conf << 'EOF'
nameserver 8.8.8.8
nameserver 1.1.1.1
EOF
```

验证 DNS：
```bash
ping -c 1 8.8.8.8
ping -c 1 ports.ubuntu.com
```

如果两个 ping 都成功，DNS 配置完成。

## 步骤 4：更新系统并安装必要软件

在 chroot 中执行：
```bash
apt update
apt install -y openssh-server sudo
```

## 步骤 5：配置 SSH 服务

### 5.1 创建 SSH 运行目录

```bash
mkdir -p /run/sshd
```

### 5.2 生成 SSH host keys

```bash
ssh-keygen -A
```

### 5.3 配置 sshd

编辑配置文件：
```bash
vi /etc/ssh/sshd_config
```

确保包含以下配置：
```
Port 2222
PermitRootLogin yes
PasswordAuthentication yes
UsePAM no
```

说明：
- `UsePAM no` 在 chroot 环境中必须设置，否则登录会失败
- `Port 2222` 避免与系统 SSH 服务冲突

### 5.4 设置 root 密码

```bash
passwd
```

### 5.5 启动 SSH 服务

前台运行（用于调试）：
```bash
/usr/sbin/sshd -D -p 2222
```

后台运行：
```bash
/usr/sbin/sshd -p 2222
```

验证 SSH 服务：
```bash
ss -tlnp | grep 2222
```

应看到类似输出：
```
LISTEN 0      128    0.0.0.0:2222     0.0.0.0:*    users:(("sshd",pid=XXXX,fd=3))
```

### 5.6 测试 SSH 连接

从电脑连接（假设手机 IP 为 192.168.151.101）：
```bash
ssh root@192.168.151.101 -p 2222
```

## 步骤 6：创建普通用户（推荐）

### 6.1 创建用户

```bash
useradd -m -s /bin/bash tetsuya
passwd tetsuya
```

### 6.2 配置 sudo 权限

安装 sudo（如果未安装）：
```bash
apt install -y sudo
```

将用户加入 sudo 组：
```bash
usermod -aG sudo tetsuya
```

验证：
```bash
id tetsuya
```

应看到 `groups=...,sudo`

### 6.3 配置 SSH 只允许普通用户登录

编辑 sshd 配置：
```bash
vi /etc/ssh/sshd_config
```

修改为：
```
Port 2222
PermitRootLogin no
PasswordAuthentication yes
UsePAM no
AllowUsers tetsuya
```

重启 SSH 服务：
```bash
pkill sshd
mkdir -p /run/sshd
/usr/sbin/sshd -p 2222
```

### 6.4 使用普通用户登录

```bash
ssh tetsuya@192.168.151.101 -p 2222
```

需要 root 权限时使用 sudo：
```bash
sudo -i
# 或执行单条命令
sudo apt update
```

### 6.5 配置 SSH 密钥登录（可选，推荐）

在电脑上生成密钥（如果还没有）：
```bash
ssh-keygen
```

将公钥复制到服务器：
```bash
ssh-copy-id -p 2222 tetsuya@192.168.151.101
```

之后可以禁用密码登录：
```
PasswordAuthentication no
```

## 步骤 7：快速进入 chroot 的便捷方法

### 7.1 创建入口脚本

由于 `/data/adb` 是 noexec 挂载点，需要创建独立的入口脚本：

```bash
cat > /data/adb/enter-ubuntu << 'EOF'
#!/system/bin/sh
exec sh /data/adb/ubuntu/chroot.sh
EOF

chmod 755 /data/adb/enter-ubuntu
```

### 7.2 添加至 PATH

编辑 profile：
```bash
cat > /data/adb/.profile << 'EOF'
export PATH=/data/adb:$PATH
EOF
```

在当前 shell 中生效：
```bash
. /data/adb/.profile
```

验证：
```bash
echo $PATH | grep /data/adb
```

### 7.3 创建快捷命令（可选）

```bash
ln -s /data/adb/enter-ubuntu /data/adb/u
```

之后可以直接使用：
```bash
u
```

## 步骤 8：配置开机自动启动

### 8.1 创建 Magisk service.d 脚本

```bash
mkdir -p /data/adb/service.d
cat > /data/adb/service.d/ubuntu.sh << 'EOF'
#!/system/bin/sh

# 等待系统完全启动
sleep 20

# 启动 Ubuntu chroot + sshd
sh /data/adb/ubuntu/chroot.sh &
EOF

chmod +x /data/adb/service.d/ubuntu.sh
```

注意：由于 chroot.sh 会进入交互式 shell，自动启动时需要后台运行并配置 sshd 自动启动。

更好的方案是创建专门的启动脚本：

```bash
cat > /data/adb/ubuntu/start-sshd.sh << 'EOF'
#!/system/bin/sh

UBUNTU=/data/adb/ubuntu

# 创建必要目录
for d in dev proc sys dev/pts dev/shm run/sshd; do
    [ -d "$UBUNTU/$d" ] || mkdir -p "$UBUNTU/$d"
done

# 挂载文件系统
mount -o bind /dev "$UBUNTU/dev" 2>/dev/null
mount -t proc proc "$UBUNTU/proc" 2>/dev/null
mount -t sysfs sysfs "$UBUNTU/sys" 2>/dev/null
mount -t devpts devpts "$UBUNTU/dev/pts" 2>/dev/null
mount -t tmpfs tmpfs "$UBUNTU/dev/shm" 2>/dev/null

# 启动 sshd
chroot "$UBUNTU" /usr/sbin/sshd -p 2222
EOF

chmod +x /data/adb/ubuntu/start-sshd.sh
```

然后修改 service.d 脚本：
```bash
cat > /data/adb/service.d/ubuntu.sh << 'EOF'
#!/system/bin/sh

# 等待系统完全启动
sleep 20

# 启动 SSH 服务
sh /data/adb/ubuntu/start-sshd.sh
EOF

chmod +x /data/adb/service.d/ubuntu.sh
```

### 8.2 验证自动启动

重启手机后，验证 SSH 服务：
```bash
adb shell su -c "ss -tlnp | grep 2222"
```

应看到 SSH 服务正在监听 2222 端口。

## 故障排查

### 1. sysfs 挂载报错

如果看到以下错误：
```
mount: 'sysfs'->'/data/adb/ubuntu/sys': Device or resource busy
[!] mount FAILED: sysfs
```

说明 sysfs 已经挂载，可以忽略此错误。

### 2. PTY allocation failed

说明 devpts 未正确挂载。检查并手动挂载：
```bash
mount -t devpts devpts /data/adb/ubuntu/dev/pts
```

### 3. SSH 登录失败：Permission denied

可能原因：
- root 密码未设置或密码错误
- sshd 配置中 `PermitRootLogin` 或 `PasswordAuthentication` 设置错误
- `UsePAM` 未设置为 `no`

解决方法：
1. 确保已设置 root 密码：`passwd`
2. 检查并修改 `/etc/ssh/sshd_config`
3. 重启 sshd 服务

### 4. DNS 解析失败

检查 `/etc/resolv.conf`：
```bash
ls -l /etc/resolv.conf
cat /etc/resolv.conf
```

如果是指向 systemd-resolved 的符号链接，按步骤 3 修复。

### 5. SSH 服务启动失败

查看详细错误信息：
```bash
/usr/sbin/sshd -D -p 2222 -e
```

常见问题：
- 缺少 `/run/sshd` 目录：`mkdir -p /run/sshd`
- 缺少 host keys：`ssh-keygen -A`
- `/dev/null` 不可用：检查 `/dev` 是否正确挂载

### 6. 命令找不到或行为异常

可能是 Android PATH 污染导致。确保 chroot 脚本使用了 `/usr/bin/env -i` 清空环境变量。

## 目录结构说明

最终目录结构：
```
/data/adb/
├── enter-ubuntu        # chroot 入口脚本
├── u -> enter-ubuntu   # 快捷命令（可选）
├── .profile            # PATH 配置
├── service.d/          # Magisk 自启动脚本目录
│   └── ubuntu.sh       # Ubuntu 自启动脚本
└── ubuntu/             # Ubuntu rootfs
    ├── chroot.sh       # chroot 主脚本
    ├── start-sshd.sh   # SSH 服务启动脚本
    ├── bin/
    ├── etc/
    ├── usr/
    └── ...
```

## 高级扩展（可选）

### 自动挂载 Android 存储

在 chroot.sh 中添加：
```bash
if [ -d /storage/emulated/0 ]; then
    mkdir -p $UBUNTU/mnt/sdcard
    mount -o bind /storage/emulated/0 $UBUNTU/mnt/sdcard
fi
```

### 使用 VS Code / Cursor Remote SSH

直接使用 SSH 连接：
```bash
ssh tetsuya@192.168.151.101 -p 2222
```

在 VS Code 或 Cursor 中配置 Remote SSH，添加：
```
Host titan2
    HostName 192.168.151.101
    Port 2222
    User tetsuya
```

### 配置 systemd（高级）

如需在 chroot 中运行 systemd，需要额外的配置，包括：
- 挂载 cgroup
- 配置 namespaces
- 修改启动方式

这超出了本文档的范围。

## 总结

完成以上步骤后，你将拥有：
- ✅ 真 chroot Ubuntu 22.04 环境
- ✅ 网络连接和 DNS 解析
- ✅ SSH 远程访问（2222 端口）
- ✅ 普通用户 + sudo 权限
- ✅ 开机自动启动（可选）
- ✅ 快速进入 chroot 的命令

系统已可长期稳定使用，支持：
- VS Code / Cursor Remote SSH
- 标准 Linux 开发环境
- 运行各种 Linux 服务和应用
