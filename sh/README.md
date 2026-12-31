# node-deploy

一个面向 VPS 的一键部署脚本，支持七种协议：

- **VLESS-Reality**（sing-box 或 Xray 核心）
- **Snell**（官方 `snell-server` 或 sing-box Snell 入站）
- **AnyTLS**（sing-box，TLS 或 Reality）
- **Nowhere**（官方 Rust Portal，TCP+UDP 同端口）
- **SOCKS5**（sing-box `socks` 入站，独立服务 `sing-box-socks`）
- **MTProto**（mtg v2，Telegram 代理，FakeTLS）
- **Tsubasa**（官方 `tsubasa-tun` 服务端，`-gateway` 网关模式，TUN 全机 VPN，默认 UDP 15300）

可单独部署，也可同时部署。同时部署时复用同一个出口 IP / 域名，**端口分别设置**。

- 支持交互式菜单和完整 CLI 参数，适合手动部署和自动化脚本。
- 支持 systemd（Debian / Ubuntu / Rocky / Alma 等）和 OpenRC（Alpine）。
- 默认核心为 **sing-box**；VLESS-Reality 可切换 **Xray**。
- 官方 Snell 仅支持 glibc；Alpine/musl 上自动改用 sing-box Snell 引擎。
- Tsubasa 仅支持 Linux **x86_64 / aarch64**，需要 `/dev/net/tun` 和 iptables/nft（gateway 模式会开启 ip_forward + NAT 转发）。
- 部署完成后**默认自动启用 BBR**（`fq` + `bbr`），内核不支持或容器只读时自动跳过，可用 `--no-bbr` 关闭。

---

## 0. 一键命令（推荐，无需上传）

脚本是自包含的，可以直接从 GitHub Raw 拉取运行（Alpine / Debian 等系统一般自带 `wget` 和 `bash`）：

```bash
# wget + 进程替换，交互菜单可用
sudo bash <(wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh)

# 先下载再运行（推荐，退出码和报错更直观）
wget -qO /tmp/node-deploy.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh
sudo bash /tmp/node-deploy.sh

# 只看信息，不会重装节点；读取部署密钥需要 root
sudo bash /tmp/node-deploy.sh --info
sudo bash /tmp/node-deploy.sh --info-full
# 帮助不需要 root
bash /tmp/node-deploy.sh --help
```

如果 GitHub Raw 访问慢或刚推送后有缓存，可以用 jsDelivr 镜像：

```bash
wget -qO /tmp/node-deploy.sh https://cdn.jsdelivr.net/gh/Star7-Files-Hub/Files@latest/sh/deploy.sh
sudo bash /tmp/node-deploy.sh
```

Alpine（OpenRC）一般自带 `bash` 和 `wget`，无需额外安装；只有最小化安装提示 `bash: not found` 时才需要补装：

```sh
apk add --no-cache bash
```

> 不建议用 `wget -qO- ... | sudo bash`：管道会把 stdin 占用，交互菜单的 `read` 会读不到键盘输入。用 `bash <(wget -qO- ...)` 或先下载再运行即可正常交互。

> 机器上没有 `wget` 时，换用等价的 `curl` 即可：下载文件 `curl -fsSL <url> -o <文件>`，输出到标准输出 `curl -fsSL <url>`。

### Alpine 上的兼容性

| 协议 | Alpine musl | 说明 |
| --- | --- | --- |
| VLESS-Reality | ✅ | sing-box / Xray 都有 musl 或静态构建 |
| Snell | ✅（sing-box 引擎） | 官方 `snell-server` 依赖 glibc，Alpine 上会自动改用 `--snell-engine singbox`，仅支持 v5/v6 + HTTP 混淆 |
| AnyTLS | ✅ | sing-box musl 构建 |
| Nowhere | ✅ | 官方提供 `nowhere-<arch>-unknown-linux-musl.tar.gz` |
| SOCKS5 | ✅ | sing-box `socks` 入站，复用同一个 musl 二进制，无额外依赖 |
| MTProto | ✅ | mtg 官方静态二进制（`mtg-<版本>-linux-<arch>.tar.gz`），不依赖 glibc |
| Tsubasa | ✅ | 官方 `tsubasa-<版本>-linux-<arch>.tar.gz`（amd64 / arm64），OpenRC 服务脚本由脚本生成；需 `/dev/net/tun` 与 iptables/nft |

在 Alpine 交互菜单里选择官方 Snell 时会提示错误，**按任意键返回菜单**，不会直接退出；只有命令行 `--mode snell --snell-engine official` 才会报错退出。

---

## 1. 选型结论

### VLESS-Reality：默认 sing-box，Xray 作为可选核心

| 核心 | 说明 |
| --- | --- |
| **sing-box** | 默认核心。统一配置、协议覆盖广、官方支持 Alpine musl；和参考脚本 `install-singbox.sh` 一致，适合只维护一个核心。 |
| **Xray** | REALITY 的原创实现，二进制更小（约 36MB vs sing-box 约 81MB），单协议场景更轻量，客户端兼容性最好。用 `--core xray` 切换。 |

### Snell：两种引擎

| 引擎 | 适用 | 特点 |
| --- | --- | --- |
| **official** | glibc 系统 | 官方 `snell-server`，支持 v4.1.1 / v5.0.1，v4/v5 支持 `obfs=tls`、`obfs=http`，客户端兼容性最好；Alpine musl 无法运行 |
| **singbox** | 所有系统（含 Alpine） | sing-box 内置 Snell 入站，仅支持 v5/v6，v5 只支持 `obfs=http` / `none`，v6 使用 `mode=default`；官方 Snell 的 `obfs=tls` 不可用 |

默认策略：glibc 系统用 `official`，Alpine/musl 用 `singbox`；也可以用 `--snell-engine` 显式指定。

### AnyTLS：sing-box 原生支持

- `--anytls-security tls`（默认）：自签证书，Surge 可直接使用（`skip-cert-verify=true`）。
- `--anytls-security reality`：使用 Reality 伪装，只有 sing-box 等支持的客户端可用；Surge 不支持 AnyTLS Reality。

### Nowhere：官方 Rust Portal

- 项目：`https://github.com/NodePassProject/Nowhere`，安装脚本参考 `chikacya/nowhere-sh` / `NodePassProject/nowhere-sh`。
- Portal 同时监听 **TCP + UDP**（默认同一个端口，2077）。
- 生成 `nowhere://`（Anywhere）和 `vector://`（原生 Vector 客户端）链接。
- 官方提供 glibc / musl、x86_64 / aarch64 四种构建。
- Surge 目前不支持 Nowhere / Vector，请使用官方 Anywhere / Vector 客户端。

### SOCKS5：sing-box socks 入站

- 直接用 sing-box 内置的 `socks` 入站（兼容 socks4 / socks4a / socks5 服务端），复用已安装的 sing-box 二进制，不需要额外依赖。
- 独立进程 / 独立服务 `sing-box-socks`，配置写到 `/etc/sing-box/socks.json`，和 VLESS / Snell / AnyTLS 的服务互不影响，可以单独重启。
- 默认端口 **1080**，默认用户名 `socksuser` + 随机密码，默认**放行 UDP 端口**（`--socks5-udp false` 改为只放行 TCP）。
- `--socks5-no-auth` 可以关掉认证（等于开放代理，需要自行用防火墙限制来源 IP，见 §7）。

### MTProto：mtg v2（Telegram 代理）

- 项目：`https://github.com/9seconds/mtg`（mtg v2，官方静态二进制，当前最新 **v2.2.8**）。
- 配置 `/etc/mtg/mtg.toml`，服务名 `mtg`，默认端口 **443**。
- 默认 FakeTLS：secret 是 `ee` 开头的 hex 形式，由 `mtg generate-secret --hex <伪装域名>` 生成，默认伪装域名 `www.cloudflare.com`。
- 默认并发 8192；`--mtproto-version latest` 表示安装时自动取最新版本。
- 客户端链接由 `mtg access` 输出，形如 `https://t.me/proxy?server=1.2.3.4&port=443&secret=ee...`，手机点开即可添加。

### Tsubasa：官方 tsubasa-tun 服务端（gateway 网关模式）

- 项目：`https://github.com/AFK-in-RL/tsubasa`，二进制 `/usr/local/bin/tsubasa-tun`，服务名 `tsubasa-tun`，配置 `/etc/tsubasa/tun.env`（权限 600）。
- 服务端参数：`-mode server -listen :<端口> -tun-addr <网段> -gateway -fec -streams -multi -transport auto`。
  - `-gateway`：TUN 全机 VPN，进程启动时写 `/proc/sys/net/ipv4/ip_forward` 并设置 iptables NAT，退出时自动回滚。
  - `-fec`：前向纠错；`-streams`：TCP 走流模式（yamabiko 桌面客户端需要）；`-multi`：支持多设备同时连接。
  - `-transport auto`：服务端**同时监听 UDP 与 fake-TCP（同号 TCP）**，客户端 UDP 不通时可自动回退 fake-TCP。上游 `-transport` 默认是 `udp`（只监听 UDP），所以脚本显式加 `-transport auto`（auto 隐含 multi）；systemd 单元已带 `CAP_NET_RAW`。
- 认证密码通过环境变量 `TSUBASA_PASSWORD` 传给 `tsubasa-tun`，不出现在命令行 `ps` 里；脚本随机生成（`gen_psk`），写入 `/etc/tsubasa/tun.env`。
- 默认端口 **15300**：服务端以 `-transport auto` 同时监听 **UDP 与 fake-TCP（同号 TCP）**，脚本也同时放行该端口的 UDP 和 TCP；部署前会同时检查 TCP 与 UDP 占用。
- 默认隧道网段 `10.9.0.1/24`（服务端 tun 地址），客户端示例自动使用 `10.9.0.2/24`。
- 安装时自动取最新 release（tag 形如 `v314.03`，压缩包内文件名不带 `v`：`tsubasa-314.03-linux-amd64.tar.gz`）；GitHub API 不可达时回退到 `v314.03`；可用 `--tsubasa-version` 指定。未指定版本且二进制已存在时跳过下载；显式指定 `--tsubasa-version` 时即使已安装也会重新下载覆盖。
- 仅支持 Linux x86_64 / aarch64；需要 `/dev/net/tun` 和 iptables/nft。

---

## 2. 文件

- `deploy.sh`：主脚本
- `README.md`：本说明

脚本运行后会生成 / 管理：

| 路径 | 内容 |
| --- | --- |
| `/etc/node-deploy/config.env` | 部署参数与密钥，权限 600 |
| `/usr/local/bin/xray` | Xray 可执行文件（`--core xray`） |
| `/usr/local/etc/xray/config.json` | Xray 配置 |
| `/etc/systemd/system/xray.service` 或 `/etc/init.d/xray` | Xray 服务 |
| `/usr/local/bin/sing-box` | sing-box 可执行文件 |
| `/etc/sing-box/config.json` | sing-box VLESS 配置 |
| `/etc/sing-box/snell.json` | sing-box Snell 配置（singbox 引擎） |
| `/etc/sing-box/anytls.json` | AnyTLS 配置 |
| `/etc/sing-box/anytls.crt` / `anytls.key` | AnyTLS 自签证书（tls 模式） |
| `/etc/systemd/system/sing-box.service` 或 `/etc/init.d/sing-box` | sing-box VLESS 服务 |
| `/etc/systemd/system/sing-box-snell.service` 或 `/etc/init.d/sing-box-snell` | sing-box Snell 服务 |
| `/etc/systemd/system/sing-box-anytls.service` 或 `/etc/init.d/sing-box-anytls` | AnyTLS 服务 |
| `/usr/local/bin/snell-server` | Snell 官方服务端（official 引擎） |
| `/etc/snell/snell-server.conf` | Snell 官方配置 |
| `/etc/systemd/system/snell.service` 或 `/etc/init.d/snell` | Snell 官方服务 |
| `/usr/local/bin/nowhere` | Nowhere 官方 Portal |
| `/etc/nowhere/nowhere.env` | Nowhere 配置 |
| `/etc/nowhere/run.sh` | Nowhere 启动包装脚本 |
| `/etc/systemd/system/nowhere.service` 或 `/etc/init.d/nowhere` | Nowhere 服务 |
| `/etc/sing-box/socks.json` | SOCKS5 配置（sing-box `socks` 入站） |
| `/etc/systemd/system/sing-box-socks.service` 或 `/etc/init.d/sing-box-socks` | SOCKS5 服务 |
| `/usr/local/bin/mtg` | mtg 可执行文件（MTProto，官方静态二进制） |
| `/etc/mtg/mtg.toml` | mtg 配置（FakeTLS secret、端口、并发） |
| `/etc/systemd/system/mtg.service` 或 `/etc/init.d/mtg` | MTProto 服务 |
| `/usr/local/bin/tsubasa-tun` | tsubasa-tun 可执行文件（Tsubasa 服务端） |
| `/etc/tsubasa/tun.env` | Tsubasa 配置（`TSUBASA_PASSWORD` 密码 + `TSUBASA_FLAGS`），权限 600 |
| `/etc/systemd/system/tsubasa-tun.service` 或 `/etc/init.d/tsubasa-tun` | Tsubasa 服务（服务名 `tsubasa-tun`） |

---

## 3. 交互菜单

无参数运行会进入菜单：

```text
1. 部署/重装 VLESS-Reality
2. 部署/重装 Snell
3. 部署/重装 AnyTLS
4. 部署/重装 Nowhere
5. 部署/重装 SOCKS5
6. 部署/重装 MTProto（Telegram 代理）
7. 同时部署 VLESS-Reality + Snell
8. 同时部署 VLESS-Reality + AnyTLS
9. 全部部署（VLESS+Snell+AnyTLS+Nowhere+SOCKS5+MTProto+Tsubasa）
10. 查看节点信息
11. 启用 BBR（部署后默认已开启）
12. 卸载所有组件
13. 部署/重装 Tsubasa（tsubasa-tun 网关）
0. 退出
```

交互模式下会依次询问节点地址、各协议端口、伪装域名/SNI、Snell 引擎与混淆、AnyTLS 安全类型、Nowhere 客户端类型、SOCKS5 用户名密码与 UDP 开关、MTProto 的 FakeTLS 伪装域名与并发数、Tsubasa 的 UDP 端口 / 密码 / 隧道网段与版本等。

菜单 **10** 和 `--info` 展示所有已保存完整配置的协议，**不再受最后一次部署模式限制**。例如先装 VLESS、再装 MTProto，两个节点都会显示。这里展示的是保存的连接配置，不表示服务一定正在运行，也不扫描其它脚本安装的节点。

默认仅保留连接参数和导入链接（Snell 保留 Surge / Stash 配置行）；省略部署模式、配置路径、MTProto 并发上限和重复客户端配置。需要完整配置或二维码时使用 `--info-full`；未安装 `qrencode` 时安静跳过二维码。交互终端查看完信息后按任意键返回菜单。

---

## 4. 非交互示例

### 4.1 同时部署 VLESS + Snell，复用同一个地址，端口独立

```bash
sudo bash deploy.sh \
  --mode both \
  --address node.example.com \
  --core sing-box \
  --vless-port 443 \
  --vless-sni www.microsoft.com \
  --snell-port 8443 \
  --snell-domain www.bing.com \
  --snell-obfs tls
```

- `--address` 是客户端连接地址，所有协议共用。
- 各协议端口必须不同。
- VLESS 的 `--vless-sni` 是 Reality 伪装目标域名。
- Snell 的 `--snell-domain` 是 `obfs-host`。

### 4.2 同时部署 VLESS + AnyTLS，复用同一个地址，端口独立

```bash
sudo bash deploy.sh \
  --mode vless-anytls \
  --address node.example.com \
  --core sing-box \
  --vless-port 443 \
  --vless-sni www.microsoft.com \
  --anytls-port 9443 \
  --anytls-sni www.microsoft.com \
  --anytls-security tls
```

- `--mode vless-anytls` 一次装好 VLESS-Reality 和 AnyTLS，两者共用 `--address`，端口各自独立。
- `--anytls-security tls` 使用自签证书，Surge 可直接用（`skip-cert-verify=true`）；改成 `reality` 则只有 sing-box 等客户端可用。
- 只想装单个协议时分别用 `--mode vless` / `--mode anytls`。

### 4.3 只部署 VLESS-Reality

```bash
sudo bash deploy.sh \
  --mode vless \
  --address 1.2.3.4 \
  --core sing-box \
  --vless-port 443 \
  --vless-sni www.cloudflare.com
```

### 4.4 只部署 Snell

```bash
# glibc：官方 Snell v5
sudo bash deploy.sh --mode snell --address 1.2.3.4 \
  --snell-port 8443 --snell-domain www.bing.com --snell-obfs tls --snell-version 5.0.1

# Alpine：sing-box Snell 引擎
sudo bash deploy.sh --mode snell --address 1.2.3.4 \
  --snell-engine singbox --snell-port 8443 --snell-obfs http
```

### 4.5 只部署 AnyTLS

```bash
# Surge 兼容的 TLS 模式
sudo bash deploy.sh --mode anytls --address 1.2.3.4 \
  --anytls-port 9443 --anytls-sni www.microsoft.com --anytls-security tls

# sing-box 客户端的 Reality 模式
sudo bash deploy.sh --mode anytls --address 1.2.3.4 \
  --anytls-port 9443 --anytls-sni www.microsoft.com --anytls-security reality
```

### 4.6 只部署 Nowhere

```bash
sudo bash deploy.sh --mode nowhere --address 1.2.3.4 \
  --nowhere-port 2077 --nowhere-client both
```

### 4.7 只部署 SOCKS5

```bash
# 一行跑完（默认 1080 端口，用户名 socksuser + 随机密码，UDP 默认开启）
wget -qO /tmp/node-deploy.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh && sudo bash /tmp/node-deploy.sh --mode socks5 --address 1.2.3.4 --socks5-port 1080 -y

# 本地已有脚本时等价写法
sudo bash deploy.sh --mode socks5 --address 1.2.3.4 \
  --socks5-port 1080 --socks5-user socksuser --socks5-udp true

# 只跑 TCP，不要 UDP
sudo bash deploy.sh --mode socks5 --address 1.2.3.4 \
  --socks5-port 1080 --socks5-udp false

# 不要认证（开放代理，务必配合防火墙限制来源 IP）
sudo bash deploy.sh --mode socks5 --address 1.2.3.4 \
  --socks5-port 1080 --socks5-no-auth -y
```

- SOCKS5 复用 sing-box 二进制，服务名 `sing-box-socks`，配置在 `/etc/sing-box/socks.json`。
- 密码不传时会自动生成并写入 `/etc/node-deploy/config.env`，重跑不会无故更换。

### 4.8 只部署 MTProto

```bash
# 一行跑完（默认 443 端口，FakeTLS 伪装域名 www.cloudflare.com，并发 8192）
wget -qO /tmp/node-deploy.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh && sudo bash /tmp/node-deploy.sh --mode mtproto --address 1.2.3.4 --mtproto-port 443 -y

# 本地已有脚本时等价写法（显式指定伪装域名与并发数）
sudo bash deploy.sh --mode mtproto --address 1.2.3.4 \
  --mtproto-port 443 --mtproto-domain www.cloudflare.com --mtproto-concurrency 8192

# 装 mtg 时自动取最新版本
sudo bash deploy.sh --mode mtproto --address 1.2.3.4 \
  --mtproto-port 443 --mtproto-domain www.cloudflare.com --mtproto-version latest
```

- `--mtproto-domain` 是 FakeTLS 伪装域名，会编码进 secret；建议用大站域名。
- 部署完成后及 `--info` 默认输出 `t.me` 一键导入链接；`--info-full` 额外输出 `tg://` 链接和二维码（需 `qrencode`）。

### 4.9 只部署 Tsubasa

```bash
# 一行跑完（默认 15300 端口：UDP + fake-TCP 同号 TCP，密码随机生成，隧道网段 10.9.0.1/24）
wget -qO /tmp/node-deploy.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh && sudo bash /tmp/node-deploy.sh --mode tsubasa --address 1.2.3.4 --tsubasa-port 15300 -y

# 本地已有脚本时等价写法（显式指定密码、网段与版本）
sudo bash deploy.sh --mode tsubasa --address 1.2.3.4 \
  --tsubasa-port 15300 --tsubasa-password 'YOUR_PASSWORD' \
  --tsubasa-tun-addr 10.9.0.1/24 --tsubasa-version 314.03

# 版本留空 = 自动取最新 release
sudo bash deploy.sh --mode tsubasa --address 1.2.3.4 --tsubasa-port 15300
```

- 服务端以 `-mode server -listen :<端口> -tun-addr <网段> -gateway -fec -streams -multi -transport auto` 运行，`-transport auto` 让服务端同时监听 UDP 与 fake-TCP（同号 TCP），`-gateway` 会接管整机流量（TUN 全机 VPN）。
- 密码走 `TSUBASA_PASSWORD` 环境变量，写在 `/etc/tsubasa/tun.env`（600），不会出现在 `ps` 命令行里。
- 需要机器上有 `/dev/net/tun` 和 iptables/nft，否则部署直接报错退出（容器请在服务商后台开启 TUN/TAP）。

### 4.10 自由组合：VLESS + SOCKS5 + MTProto

```bash
# 一行跑完：VLESS 占 443，SOCKS5 用 1080，MTProto 用 8448
wget -qO /tmp/node-deploy.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh && sudo bash /tmp/node-deploy.sh --mode vless,socks5,mtproto --address node.example.com --vless-port 443 --vless-sni www.microsoft.com --socks5-port 1080 --mtproto-port 8448 -y

# 本地已有脚本时等价写法
sudo bash deploy.sh \
  --mode vless,socks5,mtproto \
  --address node.example.com \
  --core sing-box \
  --vless-port 443 \
  --vless-sni www.microsoft.com \
  --socks5-port 1080 \
  --mtproto-port 8448
```

- `--mode` 支持逗号组合，想要哪几种就写哪几种，顺序无关（`vless,socks5,mtproto` / `mtproto,socks5` 都行）。
- 同一批部署里 MTProto 的端口和其它协议撞了（例如都想要 443），脚本会自动改用 **8448** 并打印 `WARN`；想固定用别的端口就显式传 `--mtproto-port`。

### 4.11 全部部署，使用默认值

```bash
sudo bash deploy.sh --mode all --address 1.2.3.4 -y --force
```

未指定的端口 / 域名 / 密钥会使用脚本默认值或自动生成。

- `--mode all` 现在是**七种全部**（VLESS + Snell + AnyTLS + Nowhere + SOCKS5 + MTProto + Tsubasa）。
- 只想装回原来的四种（不含 SOCKS5 / MTProto / Tsubasa）用 `--mode all4`。

### 4.12 查看信息 / 卸载 / 启用 BBR

```bash
sudo bash deploy.sh --info        # 所有已配置节点，精简输出
sudo bash deploy.sh --info-full   # 完整客户端配置和二维码
sudo bash deploy.sh --uninstall

# 部署后已自动启用 BBR；这里可以单独再执行一次（幂等）
sudo bash deploy.sh --bbr

# 不想要 BBR，部署时跳过
sudo bash deploy.sh --mode all --address 1.2.3.4 -y --no-bbr
```

---

## 5. 完整参数

```text
-m, --mode <协议[,协议...]>      部署模式，支持逗号组合；协议：vless / snell / anytls /
                                 nowhere / socks5 / mtproto / tsubasa
                                 别名：both=VLESS+Snell，vless-anytls=VLESS+AnyTLS，
                                 all4=原来的四种（VLESS+Snell+AnyTLS+Nowhere），
                                 all=七种全部（含 SOCKS5、MTProto 与 Tsubasa）
                                 不指定则进入交互菜单
-a, --address <域名|IP>          客户端连接地址；同时部署时复用
    --core <xray|sing-box>       VLESS-Reality 核心，默认 sing-box

VLESS-Reality：
    --vless-port <端口>          监听端口，默认 443
    --vless-sni <域名>           伪装域名/SNI，默认 www.microsoft.com
    --vless-dest-port <端口>     伪装目标端口，默认 443
    --vless-uuid <UUID>          自定义 UUID，默认随机生成
    --vless-flow <flow>          默认 xtls-rprx-vision
    --vless-short-id <hex>       自定义 shortId，默认随机生成
    --vless-private-key <key>    自定义 Reality 私钥
    --vless-public-key <key>     自定义 Reality 公钥

Snell：
    --snell-engine <official|singbox>
                                 服务端引擎；glibc 默认 official，Alpine/musl 默认 singbox
    --snell-port <端口>          监听端口，默认 8443
    --snell-domain <域名>        obfs-host/伪装域名，默认 www.bing.com
    --snell-psk <密钥>           PSK，默认随机生成
    --snell-obfs <tls|http|none> 官方默认 tls；sing-box 只支持 http/none
    --snell-version <版本>       官方默认 4.1.1（可选 5.0.1）；sing-box 支持 5/6
    --snell-ipv6 <true|false>    是否启用 IPv6，默认 false

AnyTLS：
    --anytls-port <端口>         监听端口，默认 9443
    --anytls-sni <域名>          伪装域名/SNI，默认 www.microsoft.com
    --anytls-security <tls|reality>
                                 tls=自签证书（Surge 可用，默认）；reality=仅 sing-box 客户端
    --anytls-dest-port <端口>    Reality 目标端口，默认 443
    --anytls-password <密码>     客户端密码，默认随机生成
    --anytls-user <用户名>       用户名，默认 node-deploy
    --anytls-private-key <key>   自定义 Reality 私钥
    --anytls-public-key <key>    自定义 Reality 公钥
    --anytls-short-id <hex>      自定义 shortId，默认随机生成

Nowhere：
    --nowhere-port <端口>        监听端口（同时占用 TCP+UDP），默认 2077
    --nowhere-key <密钥>         共享密钥，默认随机生成
    --nowhere-tls <1|2>          1=自签证书（默认），2=使用 PEM 证书
    --nowhere-crt <路径>         TLS=2 时的证书链路径
    --nowhere-tls-key <路径>     TLS=2 时的私钥路径
    --nowhere-morph <0|1>        Morph 变换，默认 0
    --nowhere-client <anywhere|vector|both>
                                 生成的客户端链接类型，默认 both
    --nowhere-version <版本>     Nowhere 版本，默认 v2.1.1
    --nowhere-listen-host <地址> 监听地址，留空=全部
    --nowhere-rate <Mbps>        限速，0=不限速
    --nowhere-etar <Mbps>        Etar 限速，0=不限速
    --nowhere-log <级别>         日志级别，默认 info

SOCKS5（sing-box socks 入站，独立服务 sing-box-socks）：
    --socks5-port <端口>         监听端口，默认 1080
    --socks5-user <用户名>       用户名，默认 socksuser
    --socks5-pass <密码>         密码，默认随机生成
    --socks5-udp <true|false>    是否放行 UDP 端口，默认 true（false=仅 TCP）
    --socks5-no-auth             不启用认证（等同开放代理，务必用防火墙限制来源 IP）

MTProto（mtg v2，Telegram 代理）：
    --mtproto-port <端口>        监听端口，默认 443（同批部署撞端口时自动改用 8448）
    --mtproto-domain <域名>      FakeTLS 伪装域名，默认 www.cloudflare.com
    --mtproto-secret <secret>    自定义 secret（ee 开头 hex 或 base64），默认随机生成
    --mtproto-concurrency <N>    最大并发连接数，默认 8192
    --mtproto-version <版本>     mtg 版本，默认 2.2.8，可写 latest

Tsubasa（tsubasa-tun 服务端，-gateway 网关模式，TUN 全机 VPN）：
    --tsubasa-port <端口>        监听端口（-transport auto：UDP + 同号 TCP/fake-TCP），默认 15300
    --tsubasa-password <密码>     认证密码（TSUBASA_PASSWORD 环境变量），默认随机生成
    --tsubasa-tun-addr <IP/前缀> 服务端隧道网段，默认 10.9.0.1/24
    --tsubasa-version <版本>     tsubasa-tun 版本（不带 v），默认自动取最新 release（fallback v314.03）；显式指定时即使已安装也会重新下载覆盖

其他：
    --singbox-version <版本>     指定 sing-box 版本；默认自动获取最新
    --bbr                        立即启用 BBR（默认部署后已自动启用）
    --no-bbr                     不自动启用 BBR
    --no-firewall                不自动放行防火墙端口
    --info                       查看所有已配置节点（精简）
    --info-full                  查看完整客户端配置和二维码
    --uninstall                  卸载所有组件
-f, --force                      端口占用/重装时不再询问
-y, --yes, --non-interactive     非交互模式
    --dry-run                    仅生成配置到 ./dry-run，不修改系统
-h, --help                       显示帮助
    --version                    显示版本
```

---

## 6. 客户端配置

### 6.1 VLESS-Reality

`--info` 会输出分享链接：

```text
vless://UUID@node.example.com:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.microsoft.com&fp=chrome&pbk=PUBLIC_KEY&sid=SHORT_ID&type=tcp&headerType=none#VLESS-Reality
```

支持 v2rayN、v2rayNG、NekoBox、Shadowrocket、Stash、Clash.Meta 等。Surge 不支持 VLESS/Reality。

### 6.2 Snell（官方引擎，Surge / Stash）

```text
Snell = snell, node.example.com, 8443, psk=YOUR_PSK, obfs=tls, obfs-host=www.bing.com, version=5
```

- Surge 的 Snell `obfs` 只支持 `http`（v4/v5），不支持 `tls`；官方服务端的 `obfs=tls` 适合 Stash / Clash.Meta。
- sing-box 引擎只支持 `obfs=http` / `none`。

### 6.3 Snell（Clash.Meta）

```yaml
- name: Snell
  type: snell
  server: node.example.com
  port: 8443
  psk: YOUR_PSK
  version: 5
  obfs-opts:
    mode: http
    host: www.bing.com
```

### 6.4 AnyTLS

`--info` 默认输出连接参数和分享链接；`--info-full` 还会输出 Surge 配置和 sing-box 客户端配置：

```text
# Surge（tls 模式）
AnyTLS = anytls, node.example.com, 9443, password=YOUR_PASSWORD, sni=www.microsoft.com, skip-cert-verify=true
```

```json
// sing-box（reality 模式）
{
  "type": "anytls",
  "tag": "anytls-out",
  "server": "node.example.com",
  "server_port": 9443,
  "password": "YOUR_PASSWORD",
  "tls": {
    "enabled": true,
    "server_name": "www.microsoft.com",
    "reality": {
      "enabled": true,
      "public_key": "PUBLIC_KEY",
      "short_id": "SHORT_ID"
    }
  }
}
```

Surge 只支持 AnyTLS 标准 TLS，不支持 AnyTLS Reality。

### 6.5 Nowhere

`--info` 按部署时选择的客户端输出 Anywhere / Vector 链接；`--info-full` 还会输出服务端 Portal URL：

```text
Portal URL : portal://KEY@*:2077?tls=1&morph=0

Anywhere:
nowhere://KEY@node.example.com:2077?up=tcp&down=tcp&morph=0&mux=0#Nowhere

Native Vector:
vector://KEY@node.example.com:2077?up=tcp&down=tcp&mux=0&sni=none&pin=none&morph=0&socks=127.0.0.1:1080#Nowhere
```

- Anywhere：用 Anywhere 客户端导入 `nowhere://` 链接。
- Native Vector：本地运行 `nowhere` 二进制并传入 vector 链接：

```bash
nowhere 'vector://KEY@node.example.com:2077?up=tcp&down=tcp&mux=0&sni=none&pin=none&morph=0&socks=127.0.0.1:1080#Nowhere'
```

Surge 目前不支持 Nowhere / Vector。

### 6.6 SOCKS5

`--info` 默认输出连接参数和两条链接：通用 `socks5://` 链接，以及 Telegram 一键导入链接（`https://t.me/socks?...`）。`--info-full` 还会输出 Clash.Meta 配置和 sing-box 出站配置。

Telegram 链接遵循[官方 SOCKS5 导入格式](https://core.telegram.org/api/links#socks5-proxy-links)，自动包含已保存的地址、端口和 URL 编码后的账号密码；无认证节点不携带 `user` / `pass` 参数。两条链接都含连接凭据时，请勿公开分享。

Telegram 链接示例：

```text
https://t.me/socks?server=node.example.com&port=1080&user=YOUR_USER&pass=YOUR_PASSWORD
```

通用链接：

```text
socks5://socksuser:PASSWORD@node.example.com:1080#node-deploy-socks5
```

```yaml
# Clash.Meta / mihomo
proxies:
  - name: "node-deploy-socks5"
    type: socks5
    server: node.example.com
    port: 1080
    udp: true
    username: "socksuser"
    password: "PASSWORD"
```

```json
// sing-box 出站
{
  "type": "socks",
  "tag": "socks-out",
  "server": "node.example.com",
  "server_port": 1080,
  "version": "5",
  "username": "socksuser",
  "password": "PASSWORD"
}
```

- 用 `--socks5-no-auth` 部署时，上面三份配置里的用户名密码都不会出现（URI 变成 `socks5://node.example.com:1080#node-deploy-socks5`）。
- `udp:` 和防火墙放行联动：`true` 时脚本会同时放行该端口的 TCP 与 UDP；`--socks5-udp false` 时只放行 TCP，这里也会输出 `udp: false`（sing-box 的 socks 入站本身没有关 UDP 的开关，关闭的是端口放行）。
- 任何支持 SOCKS5 的客户端（Surge、Clash.Meta、sing-box、浏览器插件、系统的「代理服务器」设置）都能直接填地址 + 端口 + 用户名密码使用。

### 6.7 MTProto（mtg）

`--info` 默认只输出端口、FakeTLS 域名和 `t.me` 一键导入链接；`--info-full` 还会输出 Secret、并发上限、`tg://` 链接和二维码（需 `qrencode`）。链接中的 `server` / `port` 始终使用保存的节点地址和端口，不依赖 `mtg access` 是否识别到公网地址：

```text
https://t.me/proxy?server=node.example.com&port=443&secret=ee0123456789abcdef0123456789abcdef7777772e636c6f7564666c6172652e636f6d

tg://proxy?server=node.example.com&port=443&secret=ee0123456789abcdef0123456789abcdef7777772e636c6f7564666c6172652e636f6d
```

- 手机上点开 `https://t.me/proxy?...` 链接，Telegram 会弹出「启用代理」确认框，确认即添加完成。
- 也可以把 `tg://` 链接发到 Telegram 的「Saved Messages」，点开同样能添加代理。
- 已安装 `qrencode` 时，可以扫 `--info-full` 输出的二维码。
- `secret` 以 `ee` 开头表示 FakeTLS 模式，伪装域名已经编码在 secret 里，端口和 secret 必须完全照抄。

### 6.8 Tsubasa（tsubasa-tun / yamabiko）

`--info` 默认输出服务、端口、密码、网段和一条 `tsubasa-tun -mode client` 客户端命令示例；`--info-full` 还会输出版本和配置文件路径：

```text
--- Tsubasa (tsubasa-tun 网关模式) ---
服务       : tsubasa-tun（systemd: tsubasa-tun.service / OpenRC: tsubasa-tun）
端口       : 15300/udp + 15300/tcp（-transport auto：同时监听 UDP 与 fake-TCP）
密码       : YOUR_PASSWORD
网段       : 10.9.0.1/24
客户端（tsubasa-tun -mode client）命令示例：
  TSUBASA_PASSWORD='YOUR_PASSWORD' tsubasa-tun -mode client -server node.example.com:15300 -tun-addr 10.9.0.2/24 -routes 0.0.0.0/0 -fec -obfs
yamabiko 客户端：服务器填 node.example.com，端口 15300，密码同上（服务端已带 -streams）
```

- 官方命令行客户端：在客户端机器（Linux，需 root 与 `/dev/net/tun`）准备同版本的 `tsubasa-tun`，执行上面的 `-mode client` 命令即可建立 TUN 全局代理（`-routes 0.0.0.0/0`）；`-tun-addr` 与服务端网段同段且不能与其它设备冲突（默认 `10.9.0.2/24`，多设备依次 `10.9.0.3/24`…）。
- 桌面客户端 [yamabiko](https://github.com/AFK-in-RL/yamabiko)：服务器填节点地址，端口填 Tsubasa 端口，密码填 `TSUBASA_PASSWORD`；服务端已带 `-streams`，yamabiko 会以流模式传输 TCP。
- 传输层由服务端 `-transport auto` 决定：**同时监听 UDP 与 fake-TCP（同号 TCP）**，客户端 UDP 不通时会自动回退 fake-TCP；云安全组同样需要放行该端口的 UDP 与 TCP。
- 节点地址是 IPv6 时，`--info` 里的客户端示例会自动写成 `-server [2001:db8::1]:15300`；`--info-full` 的版本行优先显示已安装 `tsubasa-tun -version` 的实际版本。
- 密码通过 `TSUBASA_PASSWORD` 环境变量传递（不是命令行参数），客户端命令里也请用同样的写法，避免密码出现在 `ps` 中。

---

## 7. 注意事项

1. **云厂商安全组**：脚本只会处理系统内的 ufw / firewalld / iptables。阿里云、腾讯云、AWS、Oracle 等还需要在控制台安全组放行对应端口。Snell v5 官方引擎和 **Nowhere 需要同时放行 TCP + UDP**。
2. **Reality 伪装域名**：建议选择支持 TLS 1.3、HTTP/2、非 Cloudflare CDN 的常见站点，例如 `www.microsoft.com`、`www.cloudflare.com`、`dl.google.com` 等。不要使用自己的主域名作为伪装目标，除非你清楚风险。
3. **端口选择**：同时部署时各协议端口必须不同。443 通常给 VLESS-Reality，Snell 用 8443，AnyTLS 用 9443，Nowhere 用 2077。
4. **密钥复用**：脚本第二次运行时会复用 `/etc/node-deploy/config.env` 里的 UUID、Reality 密钥、shortId、PSK、AnyTLS 密码、Nowhere KEY，不会无故更换。需要重置时删除 `/etc/node-deploy/config.env`，或通过对应 `--*-key` / `--*-password` / `--*-psk` 显式传入新值；`--force` 只影响端口占用和重装询问，不会主动更换密钥。
5. **Snell 版本**：官方引擎默认 `4.1.1` 兼容性最好；`5.0.1` 支持 QUIC，但部分旧客户端可能只支持 v4。sing-box 引擎只支持 v5/v6。
6. **防火墙规则持久化**：iptables 规则可能重启后丢失，建议使用 ufw / firewalld 或自行 `iptables-save`。
7. **init 系统**：支持 systemd 和 OpenRC（Alpine）。Alpine 上需要先安装 `bash`；sing-box / Nowhere 会自动选择 musl 构建。
8. **安全**：`/etc/node-deploy/config.env`、`/etc/sing-box/anytls.key`、`/etc/nowhere/nowhere.env`、`/etc/tsubasa/tun.env` 包含私钥和密钥，权限为 600，请勿泄露。
9. **端口占用检测**：部署前会检查端口，并显示占用进程与所属服务，例如 `sing-box(sing-box.service, pid 1234)`。如果占用者正是本次部署要重写并重启的同名服务（重装本脚本，或 incudal 等面板预装的 `sing-box`），脚本会自动接管该端口，不再提示；被其它进程占用时仍会提示，并给出 `systemctl stop <服务>` / `rc-service <服务> stop` 的释放建议，`--force` 可跳过询问。
10. **BBR 默认开启**：部署完成后会自动写入 `/etc/sysctl.d/99-bbr.conf`（`net.core.default_qdisc = fq`、`net.ipv4.tcp_congestion_control = bbr`）并立即生效；Alpine/OpenRC 不读取 `/etc/sysctl.d`，脚本会额外写入 `/etc/sysctl.conf`，否则重启后可能失效。内核不支持 BBR、或容器内 `/proc/sys` 只读时会自动跳过并提示，不会导致部署失败。不需要时加 `--no-bbr`；`--dry-run` 不修改内核参数。`--uninstall` 不会回滚 BBR 配置，需要手动清理上述文件里的相关行。
11. **SOCKS5 认证与开放代理风险**：默认是 `socksuser` + 随机密码的用户名密码认证；`--socks5-no-auth` 会关掉认证，等于把服务器变成**开放代理**，任何人都能借你的 IP 上网，很快会被扫描器收录并滥用，进而导致 IP 被封或收到投诉。确实需要免认证时，务必用云厂商安全组 / iptables 只放行你自己的来源 IP。
12. **SOCKS5 是明文协议**：它没有 VLESS-Reality / AnyTLS 那样的抗封锁伪装，链路特征明显，建议只给自己或小范围使用；端口也别指望「藏起来」，被扫描到只是时间问题。
13. **SOCKS5 的 UDP 与防火墙**：默认开启 UDP，此时安全组和系统防火墙都要放行同一个端口的 **TCP + UDP**，否则 UDP ASSOCIATE（DNS、QUIC 等）会超时、表现为「能连但很慢」。完全不需要 UDP 时加 `--socks5-udp false`，只放行 TCP 即可。
14. **MTProto 的滥用与被封风险**：`t.me` 一键导入链接本身就是凭据，转发出去任何人都能用你的服务器做 Telegram 代理；被大量陌生人使用容易触发 Telegram 侧风控或机房滥用投诉。链接只发给自己。发现异常流量需要换 secret 时：重跑部署并显式传 `--mtproto-secret <新值>`（不加这个参数时脚本会**复用**已有 secret，避免让已分发的链接失效），或直接改 `/etc/mtg/mtg.toml` 里的 `secret` 后重启 `mtg`。
15. **MTProto 伪装域名选择**：`--mtproto-domain` 会被编码进 secret，客户端握手时看到的 TLS SNI 就是它。建议用大站域名（默认 `www.cloudflare.com`），并且**和 VLESS 的 `--vless-sni` 用不同域名**，避免两条链路的 TLS 特征完全一致、被一起识别。
16. **MTProto 的 443 端口与 VLESS 共用问题**：两者默认都想要 443，同一条 IP 上不能共存。同一批部署时脚本检测到端口冲突会自动把 MTProto 改用 **8448** 并打印 `WARN`；分开部署时请显式传 `--mtproto-port 8448`（或其它空闲端口），否则会因端口被 VLESS 占用而停下询问（`-y` 非交互模式下直接报错退出）。
17. **Tsubasa 的端口（UDP + fake-TCP）**：服务端以 `-transport auto` 同时监听 **UDP 与 fake-TCP（同号 TCP）**（上游 `-transport` 默认是 `udp`，所以脚本显式加 `-transport auto`），脚本会同时放行该端口的 UDP 和 TCP，部署前也会同时检查 TCP 与 UDP 占用；云厂商安全组也要放行该端口的 UDP 与 TCP。端口被占用时和其它协议一样会停下询问，`--force` 可跳过；`-y` 下直接报错退出。
18. **Tsubasa 的 TUN 设备要求**：`tsubasa-tun` 需要 `/dev/net/tun`（`CAP_NET_ADMIN`），脚本部署前会检查并实际打开一次；容器（LXC / Docker 等）里默认可能没有，需要在服务商后台开启 TUN/TAP 或给容器加 `--device /dev/net/tun`，否则直接报错退出。仅支持 Linux **x86_64 / aarch64**。
19. **Tsubasa 的 gateway 模式会开 ip_forward + NAT**：`-gateway` 启动时会把 `/proc/sys/net/ipv4/ip_forward` 置 1 并写入 iptables NAT 规则，退出时自动回滚；因此机器上必须有 `iptables` 或 `nft`（脚本缺 `iptables` 时会尝试安装，两者都没有则报错退出）。systemd 单元里 **`ProtectKernelTunables` 必须保持关闭**（模板已显式写 `ProtectKernelTunables=no`），否则 gateway 无法写 `/proc/sys`。另外 `-streams` 已开启（yamabiko 流模式需要），`-transport auto` 同时监听 UDP 与 fake-TCP（auto 隐含 multi，允许同一密码多设备同时连接），请妥善保管密码。

---

## 8. 卸载

```bash
sudo bash deploy.sh --uninstall
```

会停止并删除 Xray / sing-box / Snell / AnyTLS / Nowhere / **SOCKS5（`sing-box-socks`）** / **MTProto（`mtg`）** / **Tsubasa（`tsubasa-tun`）** 的服务、二进制、配置，以及 `/etc/node-deploy`、`/etc/mtg`、`/etc/tsubasa`、`/usr/local/bin/tsubasa-tun`。防火墙规则不会自动删除。

---

## 9. 本地调试

`--dry-run` 只会在当前目录生成 `dry-run/`，不修改系统：

```bash
# 全部七种协议
bash deploy.sh --dry-run --mode all --address node.example.com \
  --vless-port 443 --vless-sni www.microsoft.com \
  --snell-engine singbox --snell-port 8443 --snell-obfs http \
  --anytls-port 9443 --anytls-sni www.microsoft.com --anytls-security tls \
  --nowhere-port 2077 --nowhere-client both \
  --socks5-port 1080 \
  --mtproto-port 8448 \
  --tsubasa-port 15300 \
  --non-interactive
```

可以用它检查生成的 JSON / conf / systemd / OpenRC 文件是否符合预期。Tsubasa 在 dry-run 下同样会把配置和服务文件写到 `dry-run/` 目录（`dry-run/etc/tsubasa/tun.env`、`dry-run/etc/systemd/system/tsubasa-tun.service` 或 `dry-run/etc/init.d/tsubasa-tun`），跳过二进制下载、TUN/iptables 检查和 systemctl 调用：

```bash
bash deploy.sh --dry-run --mode tsubasa --address node.example.com \
  --tsubasa-port 15300 --tsubasa-tun-addr 10.9.0.1/24 --non-interactive
```

---

## 10. 附：Lite / Lite-Plus 探针（Alpine / OpenRC 脚本）

同目录下的三个脚本用于 [Lite-Plus](https://github.com/nuomiiiii/Lite-Plus) 探针在 **Alpine + OpenRC** 上的安装、升级与迁移，和上面的节点部署脚本互不相关。官方 `install-lite.sh` 只支持 systemd 和 OpenWrt/procd：在 Alpine 上服务管理器判定为 `none`，会打印「未检测到 systemd 或 OpenWrt procd，已跳过服务创建」——二进制装好了，但没有服务、没有开机自启。这些脚本补上这一段：写 OpenRC 服务脚本 + `rc-update add`，并带备份、二进制校验、启动后健康检查与失败自动回滚。

| 脚本 | 用途 |
| --- | --- |
| `lite-plus-openrc.sh` | **Lite-Plus**（新项目，推荐）在 Alpine / OpenRC 上的安装 / 升级 / 状态 / 回滚；服务名 `lite-plus`，新装默认端口 `28777` |
| `lite-migrate-to-plus.sh` | 从旧项目 **Lite** 一键迁移到 **Lite-Plus**；保留端口与数据目录，服务名 `lite` → `lite-plus`，失败自动回滚 |
| `lite-openrc.sh` | 旧版 **Lite** 的安装 / 升级脚本，已由 Lite-Plus 取代，仅用于仍在跑 Lite 的旧机器 |

### 10.1 Lite-Plus 一键安装 / 升级（`lite-plus-openrc.sh`）

```bash
# 最省事：没装就安装，已装就升级（新装默认端口 28777）
wget -O lite-plus-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-plus-openrc.sh && sh lite-plus-openrc.sh

# 指定端口安装 / 升级 / 查看状态（不需要 root）/ 回滚 / 只演练
wget -O lite-plus-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-plus-openrc.sh && sh lite-plus-openrc.sh install --port 8080
wget -O lite-plus-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-plus-openrc.sh && sh lite-plus-openrc.sh upgrade
wget -O lite-plus-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-plus-openrc.sh && sh lite-plus-openrc.sh status
wget -O lite-plus-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-plus-openrc.sh && sh lite-plus-openrc.sh rollback
wget -O lite-plus-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-plus-openrc.sh && sh lite-plus-openrc.sh upgrade --dry-run
```

参数与旧版 `lite-openrc.sh` 基本一致（`--port` / `--version` / `--channel` / `--force` / `--dry-run` / `--no-backup`，详见下文旧版表格），主要区别：

- 新装默认端口 **28777**（Lite-Plus 默认；旧 Lite 是 27777）
- 上游 tag 形如 **`0.2.0`**（旧 Lite 是 `2.3.6`）
- 服务名 / 服务脚本为 **`lite-plus`** / `/etc/init.d/lite-plus`，日志 `/var/log/lite-plus.log`
- 额外注入 `GODEBUG=disablethp=1`（与官方 systemd / procd 单元一致）
- 检测到旧服务脚本 `/etc/init.d/lite` 时会拒绝 `install` / `upgrade`，提示改用迁移脚本
- **支持同版本更新**：版本号相同但 GitHub 发布最近更新时间（`updated_at`，同 tag 重新上传产物时会变化）比上次安装的更新时，`upgrade` 会自动更新；`--force` 无条件执行
- 二进制仍是 `/opt/lite/Lite`、数据目录 `/opt/lite/data`

### 10.2 从 Lite 迁移到 Lite-Plus（`lite-migrate-to-plus.sh`）

官方要求从 Lite 迁移时保留监听端口、沿用 `data` 目录，且首次启动会做数据库迁移。本脚本自动完成迁移前的完整备份与失败回滚：

```bash
# 先演练（只打印计划，不做改动）
wget -O lite-migrate-to-plus.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-migrate-to-plus.sh && sh lite-migrate-to-plus.sh --dry-run

# 正式迁移：备份 → 下载校验 Lite-Plus → 停机替换 → 服务名 lite→lite-plus → 启动并等待数据库迁移
wget -O lite-migrate-to-plus.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-migrate-to-plus.sh && sh lite-migrate-to-plus.sh

# 迁移到指定版本 / 显式指定保留端口
sh lite-migrate-to-plus.sh --version 0.2.0
sh lite-migrate-to-plus.sh --port 27777

# 需要回退到迁移前的 Lite
sh lite-migrate-to-plus.sh rollback
```

要点：

- 迁移前完整备份二进制、`/opt/lite/data` 与旧服务脚本到 `/root/lite-backups`（回滚记录 `.last_migrate`）
- 监听端口按旧服务脚本原值保留（检测不到时默认 27777，可用 `--port` 覆盖）
- 首次启动等待健康检查通过，最长约 3 分钟，**期间请勿中断**
- `rollback` 会还原二进制 + 数据目录 + 旧服务（Lite-Plus 迁移会改写数据库，所以必须连数据一起还原）
- 已存在 `/etc/init.d/lite-plus` 时默认拒绝重跑（确认要强跑加 `--force`）；迁移后的日常升级用 `lite-plus-openrc.sh upgrade`

### 10.3 旧版 Lite 一键安装 / 升级（`lite-openrc.sh`）

同目录下的 `lite-openrc.sh` 是 [Lite（komari-lite）](https://github.com/nuomiiiii/Lite) 探针在 **Alpine + OpenRC** 上的安装 / 升级脚本。Lite 已由 [Lite-Plus](https://github.com/nuomiiiii/Lite-Plus) 取代：新装请优先用 `lite-plus-openrc.sh`，仍在跑 Lite 的旧机器用 `lite-migrate-to-plus.sh` 迁移。

官方 `install-lite.sh` 只支持 systemd 和 OpenWrt/procd：在 Alpine 上服务管理器判定为 `none`，会打印「未检测到 systemd 或 OpenWrt procd，已跳过服务创建」——二进制装好了，但没有服务、没有开机自启。本脚本补上这一段：写 `/etc/init.d/lite` + `rc-update add lite default`，并带备份、二进制校验、启动后健康检查与失败自动回滚。

官方原命令（供对照，只支持 systemd 和 OpenWrt/procd）：

```bash
# Linux（systemd 主机）
curl -fsSL https://raw.githubusercontent.com/nuomiiiii/lite/main/install-lite.sh -o install-lite.sh && sudo sh install-lite.sh

# OpenWrt / iStoreOS（root 登录，通常没有 bash、sudo、curl）
wget -O install-lite.sh https://raw.githubusercontent.com/nuomiiiii/lite/main/install-lite.sh && sh install-lite.sh
```

Alpine / OpenRC 用本脚本，同样是「复制一行即可下载并执行」（Alpine 一般自带 `wget`，不需要 `curl`）：

```bash
# 最省事：没装就安装，已装就升级（默认端口 27777）
wget -O lite-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh && sh lite-openrc.sh

# 指定端口安装 / 升级 / 查看状态（不需要 root）/ 回滚 / 只演练
wget -O lite-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh && sh lite-openrc.sh install --port 8080
wget -O lite-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh && sh lite-openrc.sh upgrade
wget -O lite-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh && sh lite-openrc.sh status
wget -O lite-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh && sh lite-openrc.sh rollback
wget -O lite-openrc.sh https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh && sh lite-openrc.sh upgrade --dry-run
```

不落地文件也可以（管道执行，动作写在 `--` 之后）：

```bash
wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh | sh -s -- install --port 8080
wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh | sh -s -- upgrade
wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh | sh -s -- status
wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh | sh -s -- rollback
wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/lite-openrc.sh | sh -s -- upgrade --dry-run
```

需要 root 的动作（`install` / `upgrade` / `rollback`）请用 root 执行；Alpine 默认没有 `sudo`，直接 root 登录或 `su -` 即可，`status` 不需要 root。

GitHub Raw 慢或刚推送还在缓存时，可换 jsDelivr 镜像（路径相同）：`https://cdn.jsdelivr.net/gh/Star7-Files-Hub/Files@latest/sh/lite-openrc.sh`。

说明：`sh -s --` 里的 `--` 用于结束 `sh` 自身的参数解析，**action 要写在 `--` 后面**（`sh -s -- upgrade --port 8080`）。脚本只用 POSIX sh，不需要 bash / jq / curl（busybox 的 `sh` + `wget` 即可）；`--help` 直接运行和管道执行都可用（要准确判断退出码时建议先 `wget -O` 落地再跑）。

### 10.4 动作、参数与路径（旧版 `lite-openrc.sh`）

| 动作 | 说明 |
| --- | --- |
| （不带 action） | 自动判断：`/opt/lite/Lite` 存在就按 `upgrade` 执行，不存在就按 `install` 执行（想明确指定就直接写 action） |
| （不带 action） | 自动判断：`/opt/lite/Lite` 是**可执行的普通文件**就按 `upgrade`；完全没装过就按 `install`。若发现安装痕迹（`/etc/init.d/lite` 或 `/opt/lite/data`）但二进制不可用，会停下来提示显式指定 action，不会擅自重写服务脚本 |
| `install` | 全新安装：探测架构 → 建目录 → 下载并校验 → 写 OpenRC 服务脚本 → 加入开机自启 → 启动 → 健康检查。二进制和服务脚本都已存在时报错退出；**只有二进制、没有服务脚本时会继续安装并补建服务**；已有服务脚本时会**沿用其端口**、并先备份旧服务脚本 |
| `upgrade` | 升级 / 降级 / 重装。版本与当前相同时跳过（`--force` 可强制）；**缺少服务脚本时会自动补建**（只补服务，不重新下载） |
| `rollback` | 用 `/root/lite-backups/.last_binary` 记录的备份还原二进制并重启 |
| `status` | 版本、服务状态、开机自启、监听端口、HTTP 探测、内存占用、磁盘、备份列表（未安装时退出码 1） |

| 参数 | 默认 | 说明 |
| --- | --- | --- |
| `--port N` | `27777` | 端口；`install` 时写入服务脚本并用于健康检查（已有服务脚本时默认沿用其端口）。`upgrade` / `status` / `rollback` 未显式指定时会自动从 `/etc/init.d/lite` 反解已有端口（显式传入则以传入值为准） |
| `--version X.Y.Z` | 取最新 | 指定版本（当前上游 tag 形如 `2.3.6`，无 `v` 前缀） |
| `--channel NAME` | `stable` | `snapshot` 走快照通道，其它取值按 `stable` 处理；**只对 `upgrade` 生效**（`install` 装的是稳定版，传了会提示） |
| `--force` | 关 | 目标版本与当前相同时仍执行（重装 / 降级） |
| `--dry-run` | 关 | `upgrade`：下载并校验后退出，不替换、不重启、不写备份；`install`：只打印将要做的事，不做任何改动。两种都要先通过 root 与 OpenRC 检查 |
| `--no-backup` | 关 | 升级时不备份（之后无法 `rollback`，不推荐） |

| 路径 | 内容 |
| --- | --- |
| `/opt/lite/Lite` | 二进制（安装目录 `/opt/lite`） |
| `/opt/lite/data` | 数据目录（脚本创建并纳入备份，实际数据位置请以探针自身为准） |
| `/etc/init.d/lite` | OpenRC 服务脚本（服务名 `lite`，日志 `/var/log/lite.log`） |
| `/root/lite-backups/` | 备份目录：二进制、`data.<时间戳>.tar.gz`、`initd.<时间戳>`、`.last_binary` |

安装时若检测到 cgroup 内存上限，会按上限的一半（下限 32MiB）写入 `GOMEMLIMIT`、`GOGC=50`，避免 Go 探针在小容器里被 OOM。

### 10.5 注意事项（旧版 `lite-openrc.sh`）

1. **跑过官方脚本的机器可以直接 `install`**：官方 `install-lite.sh` 会把二进制放到同一个 `/opt/lite/Lite`，但在 Alpine 上判定服务管理器为 `none`、不建 OpenRC 服务。现在遇到「只有二进制、没有服务脚本」会自动补建服务：`install` 会继续安装（覆盖前先把旧二进制备份到 `/root/lite-backups`），`upgrade` 也会补建，**不需要先删二进制**。
2. **端口不用重复传**：`--port` 只在 `install` 时写进服务脚本；`upgrade` / `status` / `rollback` 不带 `--port` 时会自动从 `/etc/init.d/lite` 读出实际端口，避免用默认 27777 探测不到、误判健康检查失败而回滚。
3. **升级不会主动重写服务脚本**：`GOMEMLIMIT` / `GOGC` / 日志等只在 `install` 和补建服务时生成。想按当前 cgroup 上限重新生成，执行 `rm -f /etc/init.d/lite` 后跑一次 `upgrade`（会自动补建）即可。
4. **回滚只回滚二进制，且只能回退一个版本**：数据目录和服务脚本的备份只是留在磁盘上，需要人工处理。
5. **`--channel` 只识别 `snapshot`**，其它取值按 `stable` 处理且不报错；上游目前没有 `Snapshot-` 前缀的 release，所以传 `--channel snapshot` 会静默退回稳定版。
6. **脚本没有卸载动作**，也没有 sha256 / 签名校验，只校验文件大小、ELF 魔数和能否执行 `version`（校验时会以 root 执行刚下载的二进制，安全性依赖 GitHub release 通道）。

### 10.6 卸载（旧版 `lite-openrc.sh`，手动）

```bash
rc-service lite stop
rc-update del lite default
rm -f /etc/init.d/lite
rm -rf /opt/lite /root/lite-backups /var/log/lite.log
```
