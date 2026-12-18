# Aria2 Next 完美脚本

一套基于 [aria2-next](https://github.com/AnInsomniacy/aria2-next) 的 Aria2 配置与管理方案，包含一键安装管理脚本、配置文件、附加功能脚本、反吸血脚本等。本仓库移植自 [Niter8263/aria2](https://github.com/Niter8263/aria2)（原版 aria2 1.36 增强脚本），原仓库保持不变。

> aria2-next 用 libtorrent 2.1 替换了原版 BT 引擎，并新增 ED2K/Kad、HLS/DASH、Metalink v4 等协议支持，进度数据改存 SQLite（`--state-dir`），不再生成 `.aria2` 控制文件。

## 功能特性

* 基于 aria2-next 3.x（libtorrent 2.1 BT 引擎、SQLite 状态存储）
* BT 下载率高、速度快
* 重启后不丢失任务进度、不重复下载（进度保存在 `/root/.aria2c/state`）
* 删除正在下载的任务自动删除未完成的文件
* 下载错误自动删除未完成的文件
* 下载完成自动删除种子文件(`.torrent`后缀名文件)和空目录
* 下载完成自动移动文件到指定目录
* 下载完成自动上传到 Google Drive 和 OneDrive 等网盘(RCLONE 联动功能)
* BT 下载完成自动清除垃圾文件(文件类型过滤功能)
* BT 下载完成自动清除小文件(文件大小过滤功能)
* 一键自动更新 BT tracker，进一步加速 BT 下载
* 反吸血（peerId 前缀 + 只下不上比例判定，ipset 临时封禁）
* 更好的 PT 下载支持

## 系统要求

* Linux x86_64 或 aarch64
* glibc 2.35 及以上（Ubuntu 22.04+、Debian 12+ 等；Ubuntu 20.04、CentOS 7 的 glibc 太旧，无法运行 aria2-next 官方构建）
* systemd 或 SysV（systemd 下支持反吸血、日志轮转等完整功能）

## 部署方法

```bash
# 直连（可用时优先）
wget -O aria2.sh https://raw.githubusercontent.com/Niter8263/aria2-next/main/aria2.sh

# 若直连不通，任选一个可用的加速地址
wget -O aria2.sh https://gh-proxy.com/https://raw.githubusercontent.com/Niter8263/aria2-next/main/aria2.sh
wget -O aria2.sh https://ghfast.top/https://raw.githubusercontent.com/Niter8263/aria2-next/main/aria2.sh
wget -O aria2.sh https://ghproxy.net/https://raw.githubusercontent.com/Niter8263/aria2-next/main/aria2.sh

# 或者一步到位：直连失败自动改用加速地址
wget -qO aria2.sh https://raw.githubusercontent.com/Niter8263/aria2-next/main/aria2.sh ||
  wget -qO aria2.sh https://gh-proxy.com/https://raw.githubusercontent.com/Niter8263/aria2-next/main/aria2.sh
```

* 运行脚本

```bash
chmod +x aria2.sh && ./aria2.sh
```

主程序由脚本从上游 [AnInsomniacy/aria2-next](https://github.com/AnInsomniacy/aria2-next/releases) 的 releases 下载，安装到 `/usr/local/bin/aria2-next`；脚本、配置、服务文件则从本仓库获取。

> 从原 Niter8263/aria2 迁移：原来的 `/root/.aria2c` 里已有旧版 `aria2.conf` 和钩子脚本时，安装脚本默认**不会覆盖**已存在的功能脚本，而 `aria2-next` 遇到旧配置里的废弃选项会直接启动失败。先备份，然后用菜单 `7 → 0` 重置配置（或手动替换 `aria2.conf`），并把 `core`、`clean.sh`、`delete.sh` 换成新仓库版本；脚本检测到旧版 `delete.sh` 时也会给出提示。

## 其他操作

启动：`/etc/init.d/aria2 start` `|` `service aria2 start`

停止：`/etc/init.d/aria2 stop` `|` `service aria2 stop`

重启：`/etc/init.d/aria2 restart` `|` `service aria2 restart`

查看状态：`/etc/init.d/aria2 status` `|` `service aria2 status`

配置文件路径：`/root/.aria2c/aria2.conf`（配置文件有中文注释，若语言设置有问题会导致中文乱码）

默认下载目录：`/root/downloads`

状态/断点目录：`/root/.aria2c/state`（断点数据、种子恢复数据都在这里，迁移或备份进度时要保留）

RPC 密钥：随机生成，可使用选项 `7. 修改 配置文件` 自定义

## 文件说明

> **TIPS:** 附加功能脚本需配合配置文件使用，仅适用于 GNU/Linux 。依赖：`bash`、`curl`、`findutils`、`jq`

| 文件                    | 说明                                                                                                                                                                                                                                                                                      |
| ----------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `aria2.conf`            | aria2-next 配置文件（由原 P3TERX 模板适配）。不认识的选项会导致 aria2-next 启动失败，修改前请先用 `aria2-next --help=#all` 确认选项名。                                                                                                                                                    |
| `script.conf`           | Aria2 附加功能脚本配置文件。                                                                                                                                                                                                                                                              |
| `core`                  | Aria2 附加功能脚本核心文件。所有脚本都依赖于此文件运行（已适配 aria2-next 不生成 `.aria2` 文件的特点）。                                                                                                                                                                                   |
| `clean.sh`              | 文件清理脚本。在下载完成后执行，自动清理种子文件(`*.torrent`)和空目录。（默认启用）                                                                                                                                                                                                     |
| `delete.sh`             | 文件删除脚本。在下载停止后执行，当下载错误或删除正在下载的任务后自动删除相关文件，并清理种子文件(`*.torrent`)和空目录。（默认启用）                                                                                                                                                       |
| `upload.sh`             | 文件上传脚本。在下载完成后执行，自动调用 RCLONE 上传(move)下载完成的文件到网盘，并自动清理种子文件(`*.torrent`)和空目录。（默认不启用）                                                                                                                                                   |
| `rclone.env`            | [RCLONE 环境变量](https://rclone.org/docs/#environment-variables)文件。配合 `upload.sh` 使用，用于配置 RCLONE 的选项参数。                                                                                                                                                                |
| `move.sh`               | 文件移动脚本。在下载完成后执行，自动将下载完成的文件移动到指定目录，并自动清理种子文件(`*.torrent`)和空目录。（默认不启用）                                                                                                                                                               |
| `tracker.sh`            | BT tracker 列表更新脚本。在 Aria2 配置文件(`aria2.conf`)所在目录执行即可获取[最新 tracker 列表](https://raw.githubusercontent.com/XIU2/TrackersListCollection/master/all.txt)并添加到配置文件中。其它使用方法详见 [tracker.md](./tracker.md)                                              |
| `antileech.sh`          | 反吸血脚本，由 `aria2.sh` 菜单 16 安装并管理。                                                                                                                                                                                                                                            |

### 与 aria2 原版的差异

aria2-next 对选项的兼容策略是：**已废弃的选项映射到替代项或跳过，不认识的选项直接报错退出**。本仓库的 `aria2.conf` 已经按 aria2-next 3.x 适配，和原版的差异如下：

**已删除（aria2-next 不支持）**

`disk-cache`、`no-file-allocation-limit`、`always-resume`、`max-resume-failure-tries`、`piece-length`、`allow-piece-length-change`、`reuse-uri`、`content-disposition-default-utf8`、`dht-listen-port`、`enable-dht6`、`dht-file-path`、`dht-file-path6`、`dht-entry-point`、`dht-entry-point6`、`bt-request-peer-speed-limit`、`bt-hash-check-seed`、`bt-tracker-connect-timeout`、`bt-tracker-timeout`、`bt-save-metadata`、`bt-load-saved-metadata`、`bt-remove-unselected-file`、`peer-agent`、`retry-on-400/403/406/unknown`

**已映射**

| 原版选项 | aria2-next 选项 |
| --- | --- |
| `auto-save-interval=20` | `state-save-interval=20` |
| `bt-prioritize-piece=head=32M,tail=32M` | `bt-first-last-piece-first=true` |
| `bt-force-encryption=true` | `bt-encryption=required` |
| `bt-detach-seed-only=true` | `detach-share-only=true` |
| `peer-id-prefix=-DE13F0-` | `bt-peer-id-prefix=-DE13F0-` |

**新增 / 行为变化**

* 新增 `state-dir=/root/.aria2c/state`：断点数据与引擎状态（SQLite）保存在这里，不再在文件旁边生成 `*.aria2` 控制文件。
* `listen-port` 同时供 TCP/uTP 与 DHT 使用，没有单独的 `dht-listen-port`。
* `bt-dht-bootstrap-nodes` 替代 `dht-entry-point` / `dht-entry-point6`，默认已包含公共节点，一般无需修改。
* `bt-encryption` 一个选项替代 `bt-force-encryption` / `bt-require-crypto` / `bt-min-crypto-level`。
* 任务完成时 aria2-next 会同时触发 `on-download-complete` 和 `on-download-stop`，`delete.sh` 已对 `complete` 状态静默跳过，避免日志里出现误导性的 “Skip delete” 警告。
* aria2-next 会把钩子脚本的 stdout 重定向到 `/dev/null`，`clean.sh` / `delete.sh` 里已自行把非终端输出追加到 `/root/.aria2c/aria2.log`。
* aria2-next 不支持 RPC 内置 SSL/TLS，需要 HTTPS 请在前面套 Nginx / Caddy 反向代理。
* 磁力任务不再生成 `followedBy` 元数据子任务，前端（如 Cloudreve）继续使用原 gid 查询状态。
* 没有 `bt-remove-unselected-file`：未选中的 BT 文件可能以稀疏占位文件形式存在，由上层程序按选中文件列表处理。

### 反吸血（antileech）

`antileech.sh` 轮询 `aria2.getPeers`，按 peerId 前缀识别迅雷等客户端，再从系统层封禁（aria2-next 同样没有 ban peer 的 RPC）。

封禁粒度由 `antileech.conf` 的 `BLOCK_MODE` 控制：

* `ip`（默认）：把来源 IP 加入 ipset，整段拦截。只有能看到真实对端 IP 时才有意义。
* `ipport`：按来源 IP + 源端口封，只断掉那一条 peer 连接。**当端口转发或网关做了源地址改写、所有 peer 都显示成同一个地址（例如路由器地址）时，必须用这个模式**，否则按 IP 封会把正常 peer 一起打死，可能连网关一起封掉导致自己失联。

`ipport` 只能止损：封的是 NAT 会话的映射端口，对方重连换端口就绕过。想根治需要让端口转发保留真实源 IP（只做 DNAT，不要叠加 SNAT / MASQUERADE）。

`EXCLUDE_IPS` 是永不封禁的地址列表（逗号分隔），用于 `ip` 模式的兜底。注意 `ipport` 模式下若把网关填进去，等于完全不封。

`MIN_DOWNLOAD_SPEED` 是活跃放行阈值（字节/秒，默认 1024）。peer 正在给我方传数据时（`downloadSpeed` 达到该值）不会被封禁——迅雷等客户端经常一边大量下载一边回传，只按 peerId 前缀一刀切会把有用的源一起封掉。设为 `0` 关闭该保护，退化为只看前缀的行为。

`PREFIX_WINDOW` 是命中吸血前缀后的观察窗口（秒，默认 600）。命中前缀不会立刻封禁，而是先观察这段时间：窗口内对方完全没有回传才封，期间有任何回传就重新计时。设为 `0` 恢复旧行为——命中前缀且当前没有回传就立即封。这条规则与 `RATIO_GUARD` 独立，互不影响计时。

`RATIO_GUARD` 是"只下不上"判定，默认关闭。开启后不看客户端名，按"我方上传给它 / 它下载给我"的累计比例识别纯吸血：观察满 `RATIO_MIN_WINDOW`（默认 120 秒）后，一旦我方累计上传达到 `RATIO_MIN_UPLOAD`（默认 100 MB），而它回传不足 `RATIO_MIN_IN_PERCENT`（默认 5%），立即封禁。判定按累计上传量触发，不固定等满窗口——快速吸血者上传量很快达标，不必白等，也减少了封禁前被拿走的流量。评估只在我们自己还没下载完成的任务上进行——任务已完成（自己在做种）时所有 peer 都不需要回传，照样判定会把整个 swarm 封掉。`getPeers` 只有瞬时速度没有累计字节，脚本按轮询间隔把速度积分成流量，因此 `POLL_INTERVAL` 越长估算越粗。多个 peer 共用同一出口 IP 时状态会合并，与按 IP 封禁的粒度一致。

### 运维相关

安装脚本会自动写入 `/etc/logrotate.d/aria2`，对 `aria2.log`、`antileech.log`、`tracker.log`、`upload.log`、`move.log` 做每周轮转、保留 4 份。用 `copytruncate` 是因为服务通过 shell 重定向持有日志文件，改名方式会让它继续写旧 inode。

反吸血日志写在 `/root/.aria2c/antileech.log`，菜单 16 → 6 可以实时查看（`tail -f`），完整内容直接 `cat`；菜单 16 → 4 用来查看当前配置和封禁列表。日志同样参与每周轮转。

`aria2.session` 保存的是错误/未完成任务的列表（任务完成后自动移出），重启后靠它恢复任务队列；断点与引擎状态保存在 `/root/.aria2c/state`。它们位于 `/root/.aria2c` 下，而 `/root` 默认是 `0700`，非 root 无法读取，不需要额外处理权限。

配置目录支持一键备份，会排除日志、会话文件、`*.aria2` 和运行状态目录 `state`，默认保留最近 7 份：

```bash
bash aria2.sh --backup-config              # 备份到 /root/aria2-backup
bash aria2.sh --backup-config /data/bak    # 指定目录
```

需要定期自动备份可以加一条 cron：

```
0 3 * * 0 /bin/bash /root/aria2.sh --backup-config >/dev/null 2>&1
```

备份包含明文 `rpc-secret`，文件权限是 `600`，别随手拷到共享目录。如果连任务进度一起迁移，请手动把 `/root/.aria2c/state` 也拷走。

IPv6 默认开启（`disable-ipv6=false`）。主机有 IPv6 出口时会使用 v6 连接对端；没有 v6 也不影响 v4 下载。确认环境没有 IPv6 想彻底关掉，把 `disable-ipv6` 改为 `true`。aria2-next 没有单独的 `enable-dht6` / DHT 数据文件选项。

## 遇到问题如何处理

aria2-next 相关问题请先查看 [aria2-next 仓库](https://github.com/AnInsomniacy/aria2-next) 的文档和 [Issues](https://github.com/AnInsomniacy/aria2-next/issues)；本仓库的脚本修改可以到 [Niter8263/aria2-next](https://github.com/Niter8263/aria2-next) 提 Issue。提问前建议先看 [FAQ](https://p3terx.com/archives/aria2_perfect_config-faq.html)（原版 aria2 的配置说明大多仍适用）并学习《[提问的智慧](https://github.com/ryanhanwu/How-To-Ask-Questions-The-Smart-Way/blob/master/README-zh_CN.md)》。

## 更新日志

### 2026-12-18

- 移植为 aria2-next 专用版本：`aria2.sh` 改为从上游 `AnInsomniacy/aria2-next` releases 下载 Linux x86_64 / aarch64 二进制，安装到 `/usr/local/bin/aria2-next`
- `aria2.conf` 适配 aria2-next 3.x：移除不支持选项、映射重命名选项、新增 `state-dir`
- `clean.sh` / `delete.sh` 适配 aria2-next：不依赖 `.aria2` 控制文件、处理钩子 stdout 被重定向、完成任务同时触发 stop 钩子时静默跳过
- 服务文件、防火墙端口读取（`listen-port` 兼作 DHT 端口）、配置备份、README 同步更新

### 2021-07-04

- 新增 正则表达式文件过滤功能。感谢 @hereisderek
- 新增 支持自定义多个 tracker 列表 URL ([Aria2 Pro](https://github.com/P3TERX/Aria2-Pro-Docker))。感谢 @hereisderek
- 修复 目录名有特殊符号时导致的路径处理错误。感谢 @zzjjbb

### 2020-12-24

- 调整一些过于激进的配置选项值，提升稳定性。
  - 单个 BT 下载任务最大连接数(`bt-max-peers`)从`0`(不限制)调整为`128`，减少不必要的 CPU 和网络占用。
  - 下载进度自动保存间隔时间(`auto-save-interval`)从`1`秒调整为`20`秒，减少磁盘 I/O 。
- 补充一些说明和设置建议。

### 2020-12-09

- 优化 RCLONE 环境变量文件加载方法
- 更换 User Agent（因部分用户的滥用行为导致被某知名开源镜像站屏蔽）
- 增加一些高级选项及说明

### 2020-07-12 | V3

- 全新 附加功能脚本
- 新增 种子文件删除功能
- 新增 全局文件过滤功能
- 新增 前端自定义临时下载目录功能。免手动设定脚本中的路径。
- 新增 附加功能脚本核心文件(`core`)。强大的功能源自于强大的核心。
- 新增 附加功能脚本配置文件(`script.conf`)。独立文件持久化配置，方便更新。
- 新增 RCLONE 环境变量文件(`rclone.env`)
- 优化 文件删除机制。防止极限环境和极端使用习惯情况下误删文件。
- 更多改进请自行体验

<details>
<summary>历史记录</summary>

早期版本和其它记录已归档至 [v2 分支](https://github.com/P3TERX/aria2.conf/tree/v2)

</details>

## 声明

本项目使用 [MIT](https://github.com/P3TERX/aria2.conf/blob/master/LICENSE) 开源协议，对于本项复制、修改、发布等行为请遵守相关协议保留所有文件中的版权信息，谢谢合作！
