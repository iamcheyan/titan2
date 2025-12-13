# Android 开机自动启动 chroot SSH

Android 开机自动启动 chroot 里的 SSH，唯一正确、长期稳定的方式是：**使用 Magisk 的 boot service**。

❌ 其他方式不可行：
- crontab
- rc.local
- systemd
- adb shell 常驻

✅ 只有 Magisk service 是正解。

---

## 核心原理

Android 启动顺序：

```
bootloader → kernel → init → data 挂载 → Magisk post-fs-data / service.d → Android 系统起来
```

关键点：
- chroot 在 `/data`
- 必须等 `/data` 可写
- 必须有 root
- 必须在系统级别运行

👉 Magisk 的 `/data/adb/service.d` 正好满足这四点。

---

## 最终架构

```
/data/adb/
├── service.d/
│   └── chroot-sshd.sh   ← 开机自动执行
├── enter-ubuntu
└── ubuntu/
    └── chroot.sh
```

---

## 实现步骤

### 1. 创建 Magisk service 脚本

在 Android root shell 中执行：

```bash
cat > /data/adb/service.d/chroot-sshd.sh << 'EOF'
#!/system/bin/sh
# Magisk service: auto start chroot sshd

UBUNTU=/data/adb/ubuntu
CHROOT_SH=/data/adb/ubuntu/chroot.sh

# 等待 /data 完全可用
sleep 5

# 确保 rootfs 存在
[ -x "$UBUNTU/bin/bash" ] || exit 0

# 防止重复启动
if pgrep -f "sshd.*$UBUNTU" >/dev/null; then
    exit 0
fi

# 启动 chroot 并拉起 sshd（不进入交互）
/system/bin/sh "$CHROOT_SH" <<'INNER_EOF'
exit
INNER_EOF
EOF
```

### 2. 设置执行权限

```bash
chmod 755 /data/adb/service.d/chroot-sshd.sh
```

---

## 设计说明

### 为什么复用 chroot.sh

必须复用已有的 `chroot.sh`，因为：
- mount 操作
- `env -i` 环境清理
- `/run/sshd` 目录创建
- PATH 设置

全部都在那里面。

### 使用 heredoc + exit 的原因

```bash
/system/bin/sh "$CHROOT_SH" <<'EOF'
exit
EOF
```

作用：
- 执行完整 chroot 流程
- sshd 被拉起
- 不进入交互 shell
- 脚本立刻返回

这是开机脚本必须的行为。

### 为什么要 sleep 5

Android 上：
- `/data` 有时候"看起来挂了"
- 实际权限还没完全 ready

`sleep 5` 是经验值，不是多余。

---

## 验证方法

### 1. 检查 sshd 是否在运行

```bash
ps -ef | grep sshd
```

或：

```bash
ss -lntp | grep 2222
```

应该看到：

```
LISTEN 0 128 0.0.0.0:2222
```

### 2. 从外部直接连接

```bash
ssh -p 2222 root@手机IP
```

不需要手动 `enter-ubuntu`。

---

## 常见失败点

### ❌ 放错目录

只认：

```
/data/adb/service.d/
```

不是：
- `/system/etc/init.d`
- `/data/local`
- `/sdcard`

### ❌ 没加执行权限

```bash
chmod 755
```

少一步，整个脚本当文本。

### ❌ 在 service 脚本里直接写 chroot 命令

会导致：
- 环境不一致
- mount 重复
- sshd 起不来

---

## 安全建议

既然是开机就起 SSH，务必做这三件事：

1. **配置 `/etc/ssh/sshd_config`**：

```
PasswordAuthentication no
PermitRootLogin prohibit-password
```

2. **只用 key 认证**
3. **端口不要 22**（你已经是 2222，很好）

---

## 总结

Android 开机自动 sshd = **Magisk service + 你现有 chroot.sh**

不多，不少，不玄学。

---

## 后续扩展（可选）

如果需要，可以进一步：
- 把 chroot 的启动 / 停止 / 重启做成一整套
- 加 watchdog，sshd 掉了自动拉起
- 做一个「开机但只在 Wi-Fi 下启动」的版本
