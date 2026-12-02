# JDCloud BE6500 固件（LEDE / OpenWrt）

基于 [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede) 为 **JDCloud RE-CS-06 / BE6500** 定制的固件源码。

> **纯 AI 项目，零手工。** 这套固件（含设备支持、DTS、驱动补丁、默认配置、CI 流水线）
> 全部由 AI 编写、修改和验证，没有任何一行是手工抄改出来的，包括这份文档也是由 AI 创建的。

## 设备

| 项 | 值 |
|---|---|
| 型号 | JDCloud ZhaoYun BE6500 |
| 平台 | Qualcomm `qualcommbe` / `ipq53xx` |
| SoC | IPQ5322（4×A53 aarch64，musl） |
| 无线 | 2.4G IPQ5332 内置 + 5G QCN6224，Wi-Fi 7（802.11be）双频 4×4 |
| 存储 | eMMC（GPT 分区），squashfs 根文件系统 + f2fs overlay |
| 内核 | Linux 6.18 |
| 镜像 | `squashfs-sysupgrade`（保留配置升级）/ `squashfs-factory`（整机写入），约 160 MB |
| 固件标识 | `LEDE R<yy.mm.dd> BUILT BY QIANZF` |

> DTS 的 `model` 已改为 `JDCloud ZhaoYun BE6500`；`compatible` 仍是
> `jdcloud,re-cs-06`，所以 sysupgrade 兼容性与分区识别不受影响。

## 出厂默认

- 管理地址 `10.0.0.1`，LuCI 中文界面，主题 **Vantage**
- 主机名 `JDBox`，时区 `CST-8` / `Asia/Shanghai`，国家码 `CN`
- 固件版本号在编译时生成：`LEDE R<yy.mm.dd> BUILT BY QIANZF`
  （日期取 `TZ=Asia/Shanghai date +%y.%-m.%-d`，见 `default-settings/Makefile`）
- 无线 SSID 由 `uci-defaults` 在首次启动时生成，之后不再覆盖用户设置

## 已启用的模块

**网络 / 代理**

- `passwall2`、`homeproxy`、`ssr-plus`、`openclash`、`gecoosac`
- `smartdns`、`ddns-scripts`、`fullconenat`、`natmapt`、`dcwapd`、`arpbind`

**服务 / 存储**

- Docker（`docker` + `dockerd` + `containerd`）
- `samba4`、`vsftpd`、`mini-diskmanager`、`partexp`
- `lucky`、`ttyd`、`vlmcsd`、`wolplus`（网络唤醒）

**USB 外接磁盘**

- `kmod-usb-storage` / `-extras` / `-uas`：USB 存储栈，含 UASP 硬盘盒
- `kmod-fs-ntfs3`：NTFS 读写（内核驱动）
- `block-mount` + `luci-app-mini-diskmanager`：挂载管理与 LuCI 磁盘页

**外接 modem（QModem）**

modem 管理用 [qmodem](https://github.com/FUjr/modem_feeds) 方案，不用 ModemManager：

- `qmodem` + `ubus-at-daemon`：AT 命令守护与业务脚本
- `luci-app-qmodem` + `luci-app-qmodem-sms`：管理页与短信页
- `kmod-usb-net-rndis` / `cdc-ether` / `cdc-ncm`：手机 USB 共享
- `kmod-usb-net-qmi-wwan` / `cdc-mbim`：4G/5G 模块数据通道
- `kmod-usb-serial-option` / `-wwan`：AT 命令串口

> 仓库自带的 `package/wwan/driver/{quectel_QMI_WWAN,fibocom_QMI_WWAN,simcom_QMI_WWAN,quectel_MHI}`
> 只适配到内核 6.12，`hrtimer_init()` 在 6.15+ 已移除，编译必报错。
> 已删除这四个目录，改由 qmodem feed 提供已适配 6.17+ 的版本
> （`feeds install -f -p qmodem ...`）。

**内网穿透 / 组网 / IPTV**

- `frpc` + `luci-app-frpc`：frp 客户端
- `zerotier` + `luci-app-zerotier`：L2 组网
- `msd_lite` + `luci-app-msd_lite`：组播转单播（udpxy 的维护中替代品）
- `msd_lite-uci`（本地包 `package/custom/msd_lite-uci`）：上游 `msd_lite`
  只读 XML 配置、没有 procd 服务，而 `luci-app-msd_lite` 只认 UCI。
  这个包补上 `/etc/config/msd_lite` 和 `/etc/init.d/msd_lite`，
  启动时把 UCI 渲染成 XML 再交给 `msd_lite -c`。

**监控 / 运维**

- `nlbwmon` 流量统计、`statistics`、`upnp`、`autoreboot`、`commands`、`filetransfer`
- `package-manager`、`oui`

**界面**

- `luci-theme-vantage` + 中文语言包，`luci-i18n-base-zh-cn`

## 硬件加速（PPE，开源实现）

转发硬件加速用的是**上游开源 PPE 驱动**，不是原厂那套闭源 NSS：

| 组件 | 说明 |
|---|---|
| `qcom-ppe` | `drivers/net/ethernet/qualcomm/ppe/`（EDMA + PPE flowtable），SPDX `GPL-2.0-only`，© Qualcomm Innovation Center 2025，随镜像内置 |
| `macremapper` | Dual-Channel Wi-Fi MAC 重映射，Wi-Fi 流量进入 PPE 所需 |
| ath12k Direct Switch | 补丁 `906-00` ~ `906-05`（Kconfig `ATH12K_PPE_DS_SUPPORT`），Wi-Fi ↔ PPE 零拷贝 DMA |
| `nft` flowtable | `flags offload`，把 wan / lan* / wlan* 的流表卸载到 PPE |

自查（均为只读）：

```sh
lsmod | grep -E "qcom_ppe|macremapper"
cat /sys/kernel/debug/ppe/direct_switch   # 期望 running:1 faulted:0
cat /sys/kernel/debug/ppe/flows           # fwd_type 与 hw_fwd_type 一致 = 硬件转发
```

和原厂（闭源 `qca-nss-ppe` + `ecm` + `qca-nss-dp`）相比，覆盖范围基本相当，
区别是这套有源码、可读可改可打补丁。

## 支持程度

**可用**：日常路由 / NAT 加速 / Wi-Fi 7 双频 4×4（2.4G HE20、5G EHT80/EHT160）/
Docker / 上述全部插件。

**已修复的坑**

| 问题 | 原因 | 处理 |
|---|---|---|
| Wi-Fi 出不了信号 | 频段能力位在上游被裁掉，驱动不下发 band caps | 补丁改回 `0x19e7`，2.4G/5G 正常起 BSS |
| 启动卡住 ~60 秒 | `ath12k` 先试 `firmware-2.bin`，IPQ5332 上没有这个文件，`request_firmware()` 干等 60 s 超时 | 补丁 919：改走 `request_firmware_direct()`，缺失立即返回（8.824 s → 8.832 s） |
| 部分设备搜不到 5G | `channel=auto` 时脚本把 `acs_survey` 当 0 算中心频点，得到 `seg0=-6`（`center_freq1=4970MHz`），DFS 判定失败；ACS 还会选到 DFS 信道 | `mac80211.sh`：ACS 不写 seg0，交给 hostapd 选完信道再算；`acs_exclude_dfs` 默认开 |
| 加 modem 后编译失败 | 仓库自带 `package/wwan/driver/` 四个驱动只适配到 6.12，`hrtimer_init()` 在 6.15+ 已移除，报 `implicit declaration of function 'hrtimer_init'` | 删除这四个目录，改用 qmodem feed 的已适配版本（`feeds install -f -p qmodem`）|
| `msd_lite` 装上后 LuCI 无菜单、服务起不来 | 上游 `msd_lite` 只读 XML 配置且无 init.d，`luci-app-msd_lite` 却要求 `/etc/config/msd_lite` 存在才显示菜单 | 新增 `package/custom/msd_lite-uci`：提供 UCI 配置与 procd 脚本，启动时渲染成 XML |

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

> **qmodem feed 已默认启用**（`feeds.conf.default` 里取消注释）。
> `feeds install -a` 会装上 qmodem 系列包，但不会覆盖仓库自带的
> `package/wwan/driver/`；那四个旧驱动已在当前分支删除，如果是自己
> 从上游重建的树，需要手动确认它们不存在，否则 modem 编译会失败。

也可用配套的 GitHub Actions 流水线出包：[Qianzf/LEDE-CI](https://github.com/Qianzf/LEDE-CI)。

## 分支说明

本仓库用多个分支承载不同的硬件加速路线，选错分支会得到完全不同的转发行为。

| 分支 | 内容 | 状态 |
|---|---|---|
| `master` | **v11 基线**。开源 PPE 驱动 + `ppe_bridge` 桥接卸载 + 中断分散 + RPS 延迟服务。无线↔有线吞吐约 150 MB/s，有线↔有线走 QCA8386 芯片直通约 280 MB/s | 可用，推荐 |
| `ppe-athtag-experiment` | 与 `master` 同内容（v11），保留作为实验分支名 | 可用 |
| `ppe-bridge-flow-patch` | 在 v11 之上额外加了两个补丁：`0691`（让 bridged flow 支持无线端点）和 firewall4 `040`（限制 `table inet` 的 flowtable 只匹配 wan）。**本分支的源码树已验证包含这两个补丁**。实测 `fwd_type:4` 能建立、双向 flow 都有、确实转发了数据，但无线 VP 的物理出口是 CPU 端口，帧仍绕道 CPU，吞吐回落到 60 MB/s | 存档，勿用于生产 |
| `qca-nss-ds-stack` | **QSDK NSS/PPE 全栈路线**。引入 `qca-nss-ppe` / `qca-nss-ecm` / `qca-nss-dp` / `qca-nss-phy`，把 ath12k Direct Switch 绑到 QSDK 栈上，替换开源 PPE 驱动 | ⚠️ **当前不可用**，请用 `master` |
| `ppe-multinapi` | 多网卡（multi-NAPI）配置分支，内容等同于 `a428ca290` 之前的基线 | 保留 |

### 为什么 `master` 不做桥接 flow 的无线卸载

`ppe_vp_hw_set()` 给无线 VP 分配的 `physical_port` 是 `PPE_VP_CPU_PORT`（0），
所以即使 flow 表里 `fwd_type:4` 建了起来、`bridge_port` 指向无线 VP，
PPE 最终仍把帧送到 CPU 端口。实测 `VPORT TX(port=0000)` 的增长量是 VP 出口的数十倍。
要真正让无线走硬件，需要走 `qca-nss-ds-stack` 那条路（Direct Switch 绑 QSDK NSS/PPE 栈）。

### 有线↔有线不受 PPE 改动影响

两个 LAN 口之间的流量由 QCA8386 芯片内部直通，**不经过 PPE、不经过 CPU、不经过 Linux 网络栈**。
实测该场景下 `lan1/lan2` 的 netdev 统计、`switch` 接口统计、`/sys/kernel/debug/ppe/*` 全部不动。
因此不论本仓库怎么改 PPE，有线↔有线的速度只取决于芯片本身和两端设备。

## 说明

- 本项目只是上述 LEDE 源码的一个定制分支，遵循其原始许可证（GPL-2.0）。
- 刷机有风险，自担；`factory` 镜像会写 `0:HLOS` 与 `rootfs` 两个分区，务必确认机型相符。
