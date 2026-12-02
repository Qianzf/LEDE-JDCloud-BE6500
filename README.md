# JDCloud BE6500 固件（LEDE / OpenWrt）

基于 [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede) 为 **JDCloud RE-CS-06 / BE6500** 定制的固件源码。

> **纯 AI 项目，零手工。** 这套固件（含设备支持、DTS、驱动补丁、默认配置、CI 流水线）
> 全部由 AI 编写、修改和验证，没有任何一行是手工抄改出来的，包括这份文档也是由 AI 创建的。

## 设备

| 项 | 值 |
|---|---|
| 型号 | JDCloud RE-CS-06 / BE6500 |
| 平台 | Qualcomm `qualcommbe` / `ipq53xx` |
| SoC | IPQ5322（4×A53 aarch64，musl） |
| 无线 | QCN6224，Wi-Fi 7（802.11be）双频 4×4 |
| 存储 | eMMC（GPT 分区），squashfs 根文件系统 + f2fs overlay |
| 内核 | Linux 6.18 |
| 镜像 | `squashfs-sysupgrade`（保留配置升级）/ `squashfs-factory`（整机写入），约 150 MB |

## 出厂默认

- 管理地址 `192.168.1.1`，LuCI 中文界面，主题 **Vantage**
- 主机名 `JDCloud`，时区 `CST-8` / `Asia/Shanghai`，国家码 `CN`
- 默认 SSID：2.4G `JDCwifi`、5G `JDCwifi-5G`（出厂默认值）

## 已启用的模块

**网络 / 代理**

- `passwall2`、`homeproxy`、`ssr-plus`、`openclash`、`gecoosac`
- `smartdns`、`ddns-scripts`、`fullconenat`、`natmapt`、`dcwapd`、`arpbind`

**服务 / 存储**

- Docker（`docker` + `dockerd` + `containerd`）
- `samba4`、`vsftpd`、`mini-diskmanager`、`partexp`
- `lucky`、`ttyd`、`vlmcsd`、`wolplus`（网络唤醒）

**监控 / 运维**

- `nlbwmon` 流量统计、`statistics`、`upnp`、`autoreboot`、`commands`、`filetransfer`
- `package-manager`、`oui`

**界面**

- `luci-theme-vantage` + 中文语言包，`luci-i18n-base-zh-cn`

## 硬件加速（PPE，QSDK NSS 栈）

本分支把**原厂的 QSDK NSS/PPE 栈移植到 Linux 6.18**，并用它替掉开源 PPE 驱动的转发路径：

| 组件 | 说明 |
|---|---|
| `qca-nss-ppe` | QSDK PPE 数据面（`package/kernel/qca-nss-ppe`），带 6.18 API 适配补丁 |
| `qca-nss-ecm` | Enhanced Connection Manager，连接级加速，含 Wi-Fi 插件 |
| `qca-nss-sfe` | Shortcut Forwarding Engine |
| `qca-nss-phy` | NSS PHY 控制 |
| `qca-nss-wifi-plugins` | Wi-Fi 与 NSS 的对接插件 |
| `ipq5332-qca-nss.dtsi` | 板级 DTS 新增 NSS/PPE 节点（289 行） |
| `907-ath12k-bind-direct-switch-to-nss-ppe.patch` | 1945 行，把 ath12k Direct Switch 绑到 NSS/PPE 栈上 |

关键提交：

```
1a9611b2c  build the QSDK NSS/PPE stack on Linux 6.18
8e87129c1  bind ath12k Direct Switch to the QSDK NSS/PPE stack
9b0ac12c0  wire up the QCA8386 switch on the QSDK ethernet stack
157dfef84  ath12k: size the Direct Switch rings like QCA does (2048)
f1a1b33e6  ath12k: fix five Direct Switch defects found by static analysis
f7fb65ed5  qca-nss-ppe: run PPE-DS index management in polling mode
3e113bef0  ath12k: give Direct Switch VPs a core mask, or the PPE sends to the CPU
83377d16d  ath12k: index the VP table by VP number and stop treating TX cookies as RX
d3e1be197  qualcommbe: keep the shared DSA CPU port reference board-local
```

> ⚠️ **当前不可用。** 本分支的 QSDK NSS/PPE 栈尚未跑通，**不要用它出包或刷机**。
> 13 个提交、90 个文件、+7183/−2636，尚未合入 `master`。
> 开源 PPE 驱动的补丁集（`0325` ~ `0392` 系列）仍留在树里，两条路径并存。
> 需要可用固件请用 `master`（v11 基线）。

## 支持程度

**可用**：日常路由 / NAT 加速 / Wi-Fi 7 双频 4×4（2.4G HE20、5G EHT80/EHT160）/
Docker / 上述全部插件。

**已修复的坑**

| 问题 | 原因 | 处理 |
|---|---|---|
| Wi-Fi 出不了信号 | 频段能力位在上游被裁掉，驱动不下发 band caps | 补丁改回 `0x19e7`，2.4G/5G 正常起 BSS |
| 启动卡住 ~60 秒 | `ath12k` 先试 `firmware-2.bin`，IPQ5332 上没有这个文件，`request_firmware()` 干等 60 s 超时 | 补丁 919：改走 `request_firmware_direct()`，缺失立即返回（8.824 s → 8.832 s） |
| 部分设备搜不到 5G | `channel=auto` 时脚本把 `acs_survey` 当 0 算中心频点，得到 `seg0=-6`（`center_freq1=4970MHz`），DFS 判定失败；ACS 还会选到 DFS 信道 | `mac80211.sh`：ACS 不写 seg0，交给 hostapd 选完信道再算；`acs_exclude_dfs` 默认开 |

**已知限制**

- 5G 用 **160 MHz** 时，带宽会跨到 DFS 频段，开机需 CAC 60–90 秒，期间搜不到；
  用 EHT80 + 非 DFS 信道则无此问题（ACS 已默认排除 DFS）。
- 频率相关行为受客户端国家码影响，不同设备可见信道不同，属正常现象。
- 驱动里保留了 `ATH_DEBUG` 便于现场抓日志，但 `debug_mask` 默认为 0，不产生额外开销。

## 自行编译

```bash
git clone https://github.com/Qianzf/LEDE-JDCloud-BE6500.git
cd LEDE-JDCloud-BE6500
./scripts/feeds update -a && ./scripts/feeds install -a
cp .config.example .config 2>/dev/null || true   # 或从 CI 仓库取 config/jdcloud-be6500.config
make defconfig && make -j$(nproc) V=w
```

产物在 `bin/targets/qualcommbe/ipq53xx/`。

也可用配套的 GitHub Actions 流水线出包：[Qianzf/LEDE-CI](https://github.com/Qianzf/LEDE-CI)。

## 分支说明

本仓库用多个分支承载不同的硬件加速路线，选错分支会得到完全不同的转发行为。

| 分支 | 内容 | 状态 |
|---|---|---|
| `master` | **v11 基线**。开源 PPE 驱动 + `ppe_bridge` 桥接卸载 + 中断分散 + RPS 延迟服务。无线↔有线吞吐约 150 MB/s，有线↔有线走 QCA8386 芯片直通约 280 MB/s | 可用，推荐 |
| `ppe-athtag-experiment` | 与 `master` 同内容（v11） | 可用 |
| `ppe-bridge-flow-patch` | v11 + 两个桥接 flow 补丁（`0691`、firewall4 `040`）。实测 flow 能建立但帧仍绕道 CPU，吞吐回落到 60 MB/s | 存档，勿用于生产 |
| `qca-nss-ds-stack` | **QSDK NSS/PPE 全栈路线（本分支）**。引入 `qca-nss-ppe` / `qca-nss-ecm` / `qca-nss-sfe` / `qca-nss-phy`，把 ath12k Direct Switch 绑到 QSDK 栈上 | ⚠️ **当前不可用**，不要出包 |
| `ppe-multinapi` | 多网卡（multi-NAPI）配置分支 | 保留 |

### 为什么有 `qca-nss-ds-stack` 这条线

`master` 上实测发现一条硬限制：`ppe_vp_hw_set()` 给无线 VP 分配的
`physical_port` 是 `PPE_VP_CPU_PORT`（0），所以即使 flow 表里 `fwd_type:4` 建了起来、
`bridge_port` 指向无线 VP，PPE 最终仍把帧送到 CPU 端口（实测 `VPORT TX(port=0000)`
的增长量是 VP 出口的数十倍）。要让无线真正走硬件，必须把 Direct Switch 绑到
提供 VP→队列映射的完整栈上，这就是本分支引入 QSDK NSS/PPE 的原因。

### 有线↔有线不受 PPE 改动影响

两个 LAN 口之间的流量由 QCA8386 芯片内部直通，不经过 PPE、不经过 CPU。
实测该场景下 `lan1/lan2` 的 netdev 统计、`switch` 接口统计、`/sys/kernel/debug/ppe/*` 全部不动。

## 说明

- 本项目只是上述 LEDE 源码的一个定制分支，遵循其原始许可证（GPL-2.0）。
- 刷机有风险，自担；`factory` 镜像会写 `0:HLOS` 与 `rootfs` 两个分区，务必确认机型相符。
