# Jaccho Agent Browser Skill

一个优化版的 Chrome 调试配置 skill，支持增量同步，让你的 agent-browser 启动更快！

## 📦 包含内容

- **智能启动脚本** - 自动检测现有调试端口，避免重复启动
- **增量同步** - 首次复制 Chrome 配置，后续只同步变更（2-5秒启动）
- **跨平台支持** - Windows、macOS、Linux
- **登录状态保持** - 自动复制 Chrome 用户数据，无需重复登录

## 🚀 快速开始

### 1. 安装依赖

```bash
# 安装 agent-browser
npm install -g agent-browser
agent-browser install
```

### 2. 放置 skill

**Windows:**
```powershell
# 解压到用户 skill 目录
Expand-Archive -Path "jaccho-agent-browser.zip" -DestinationPath "$env:USERPROFILE\.agents\skills\jaccho-agent-browser"
```

**macOS/Linux:**
```bash
# 解压到用户 skill 目录
unzip jaccho-agent-browser.zip -d ~/.agents/skills/
```

### 3. 使用

```powershell
# 进入 skill 目录
cd ~/.agents/skills/jaccho-agent-browser

# 启动 Chrome（首次会复制配置，约30-60秒）
.\scripts\start-chrome-debug.ps1

# 后续启动（增量同步，仅需2-5秒）
.\scripts\start-chrome-debug.ps1

# 使用 agent-browser
agent-browser --cdp 9222 open https://x.com
```

## 📂 目录结构

```
jaccho-agent-browser/
├── SKILL.md                    # 技能文档
├── scripts/
│   ├── start-chrome-debug.ps1  # 主启动脚本
│   ├── check-debug-port.ps1    # 端口检查
│   └── stop-chrome.ps1         # 停止 Chrome
└── user-data/                  # Chrome 配置存储（自动生成）
```

## 💡 核心特性

| 特性 | 说明 |
|------|------|
| **智能检测** | 自动检查 9222 端口，如已开启则直接使用 |
| **增量同步** | 首次全量复制，后续只同步变更文件 |
| **跨平台** | 自动检测 Windows/macOS/Linux 的 Chrome 路径 |
| **配置持久** | Chrome 配置保存在 skill 目录，不丢失 |

## 🛠️ 参数说明

```powershell
# 强制重新同步配置（如果配置损坏）
.\scripts\start-chrome-debug.ps1 -FullSync

# 强制重启 Chrome（关闭现有进程）
.\scripts\start-chrome-debug.ps1 -ForceRestart

# 使用不同端口
.\scripts\start-chrome-debug.ps1 -Port 9223

# 指定 Chrome 路径
.\scripts\start-chrome-debug.ps1 -ChromePath "/path/to/chrome"
```

## ⚠️ 注意事项

1. **首次运行**会复制 Chrome 用户数据（约30-60秒，取决于配置大小）
2. **后续运行**采用增量同步（仅需2-5秒）
3. 确保 Chrome 在首次复制时处于**关闭状态**
4. 排除的缓存目录：`Code Cache`, `GPUCache`, `Cache`, `blob_storage`

## 🔧 故障排除

### "Chrome not found"
```powershell
# 手动指定 Chrome 路径
.\scripts\start-chrome-debug.ps1 -ChromePath "C:\Program Files\Google\Chrome\Application\chrome.exe"
```

### "Port already in use"
```powershell
# 使用不同端口
.\scripts\start-chrome-debug.ps1 -Port 9223
```

### "Profile sync failed"
```powershell
# 强制重新同步
.\scripts\start-chrome-debug.ps1 -FullSync
```

## 📊 性能对比

| 操作 | 传统方式 | Jaccho Agent Browser |
|------|---------|---------------------|
| 首次启动 | 30-60秒 | 30-60秒 |
| 后续启动 | 30-60秒 | **2-5秒** ⭐ |
| 配置持久 | 临时目录 | **Skill 目录持久保存** ⭐ |
| 跨平台 | 需手动配置 | **自动检测** ⭐ |

## 📝 技术说明

- **增量同步原理**: 使用 `robocopy /XO` (Windows) 或 `rsync` (macOS/Linux) 只复制新/变更文件
- **Chrome 136+ 兼容**: 自动添加 `--user-data-dir` 参数解决调试端口问题
- **智能检测**: 启动前检查端口 9222 是否已开放，避免重复启动

## 🤝 分享者信息

Created by: Jaccho
Version: 1.0
Date: 2026-03-10

---

**Enjoy fast browser automation! 🚀**
