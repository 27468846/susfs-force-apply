# SuSFS Force Apply

开机强制应用 BL 属性伪装 + SuSFS 运行时开关 + bootconfig 伪装的 KernelSU / Magisk 脚本模块。无 native 二进制，全部为 shell 脚本，日志写入 `/data/adb/susfs_force.log`。

> 基线：SukiSU / KernelSU 内核，且内核已编译 SuSFS 补丁；依赖 `resetprop` 与 `ksud susfs` 命令。

## 解决什么

1. **更早、更强制的属性伪装**：不依赖管理器的「上锁状态」脚本（late_start + sleep 30），本模块在 `post-fs-data` 阶段就用 `resetprop` 全量强制改掉 `ro.boot.*` 等属性，比 App 启动更早。
2. **开机自动下发 SuSFS 运行时命令**：`enable-log 1`、`enable-avc-log-spoofing 1`、`hide-sus-mnts-for-non-su-procs 1`；管理器里开关保存后重启会丢状态，这里不丢。
3. **bootconfig / cmdline 伪装**：读取本机真实 `/proc/bootconfig`（回退 `/proc/cmdline`），只替换 `verifiedbootstate`、`device_state`、`flash.locked`、`warranty_bit` 四组值，其余原样保留，再交给内核 `set-cmdline-or-bootconfig`，让 `/proc/bootconfig` 对外显示 green / locked。

## 模块文件

| 文件 | 阶段 | 作用 |
|---|---|---|
| `post-fs-data.sh` | post-fs-data | 定位 `resetprop`，逐项强制写入 BL / vbmeta / warranty / secure / debuggable / build 等属性并回读校验 |
| `service.sh` | late_start | 等待 `ksud`，下发三条 SuSFS 开关；生成伪装 bootconfig 文件并执行 `set-cmdline-or-bootconfig`；最后复查 status |
| `boot-completed.sh` | boot-completed | 开机完成后重新执行一次 `service.sh`（`reapply`），补齐被后续流程冲掉的状态 |
| `module.prop` | — | 模块元信息（id / name / version / author） |

## 伪装的属性（`post-fs-data.sh`）

- 启动状态：`ro.boot.verifiedbootstate`、`vendor.boot.verifiedbootstate` → `green`
- 锁定状态：`ro.boot.flash.locked`、`ro.boot.vbmeta.device_state`、`vendor.boot.vbmeta.device_state`、`ro.secureboot.lockstate` → `locked`
- vbmeta：`veritymode enforcing`、`warranty_bit 0`、`avb_version 1.2`、`hash_alg sha256`、`size 19968`、`invalidate_on_error yes`
- 调试面：`ro.secure 1`、`ro.adb.secure 1`、`ro.debuggable 0`、`ro.force.debuggable 0`、`sys.oem_unlock_allowed 0`
- 构建态：`ro.build.type user`、`ro.build.tags release-keys`、`ro.crypto.state encrypted`

## 安装

把 `prebuilt/susfs-force-v1.0.0.zip`（或 Release 附件）丢进 KernelSU 管理器 → 模块 → 从本地安装 → 重启。

## 配置开关

- **关闭 bootconfig 伪装**：在模块目录建一个空文件 `disable_bootconfig_spoof` 再重启即可恢复，无需卸载。
- 其余属性伪装没有单独开关，移除模块并重启即恢复原状。

## 日志与排错

所有动作写入 `/data/adb/susfs_force.log`，每行 `SET / FAIL / ok` 或 `rc=0 out=...`：

- `FAIL`：该属性被系统底层锁死，`resetprop` 改不动；
- `rc=非0`：内核拒绝了这条 `susfs` 命令。

## 边界与免责

- 本模块只改**运行时属性**与 `/proc/bootconfig` 的显示值，**不修改** bootloader、vbmeta / AVB 分区，也不碰硬件密钥与 Keymint 认证链。
- 不覆盖用户态层：PMS 包名可见性、TEE / KeyMint 证明等需对应模块（如 Oh My Keymint）处理。
- 属性被底层锁死时会记录 `FAIL`，不代表伪装一定生效；建议装完按日志回读校验。
- 刷机前务必备份可回滚 boot。

## 校验

成品包 SHA256 见根目录 [`SHA256SUMS`](SHA256SUMS)。
