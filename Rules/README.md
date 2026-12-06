# Rules 分流规则总览

仓库 `Star7-Files-Hub/Files` 的分流规则目录。同一套逻辑规则集按软件分别存放，**改任何一条规则时，五个软件版本一次性同步改**，不要只改一份。国内订阅可用加速前缀 `https://dl.motrix.cloud/` + raw 地址。

## 目录

| 文件夹 | 软件 | 格式 | 策略写在哪 |
| --- | --- | --- | --- |
| `AnyWhere/` | Anywhere | `.arrs`（类型码 0/1/2/3） | 集级指派：直连集文件头 `routing=1`；代理集订阅后在 App 内手动指派 PROXY/节点 |
| `Loon/` | Loon | `.list` 远程规则 | 配置 `[Remote Rule]` 的 `policy=` |
| `Surge/` | Surge | `.list` RULE-SET | 配置 `[Rule]` 的 `RULE-SET,...,策略` |
| `QuantumultX/` | Quantumult X | `.list` filter | 文件内每条自带 `direct`/`proxy`，可用 `force-policy=` 覆盖 |
| `Shadowrocket/` | Shadowrocket（小火箭） | `.list` RULE-SET | 配置/规则集订阅时指定策略 |

目前在用的软件就这五个，后续新增软件再按同样方式加文件夹。每个文件夹的 `README.md` 里逐份声明了该软件下每一份规则的走法、用途、订阅地址和全部规则；AnyWhere 的细则见 `AnyWhere/README.md`。

## 规则集清单（五份格式内容一致）

| 文件名（各文件夹内同名，扩展名按格式） | 走法 | 用途 | 规则数 |
| --- | --- | --- | --- |
| `direct-lan` | 直连 DIRECT | 局域网 / 私有网段 | 13 |
| `direct-personal` | 直连 DIRECT | Seven 个人直连域名（自有服务 / Emby 线路等，从现有直连集迁移） | 16 |
| `telegram-proxy` | 代理 PROXY（指派到 Telegram 策略组/节点） | Telegram 单独成集，含自加规则 ghostpixel.win、glegram.site、194.221.250.0/24 | 24 |
| `direct-cn-majors` | 直连 DIRECT | 国内大厂国内业务合集（已剔除单独成集的哔哩哔哩、抖音、爱奇艺、小米、米家） | 209 |
| `proxy-cn-overseas` | 代理 PROXY | 国内大厂境外业务合集（已剔除单独成集的 TikTok、爱奇艺国际版） | 64 |
| `xiaomi` | 直连 DIRECT | 小米系：手机/MIUI/小米支付/有品（mi.com、xiaomi.com 国内外共用，整体直连） | 12 |
| `mijia` | 直连 DIRECT | 米家 / Mi Home 智能家居（账号地区改境外时换指派到对应地区节点） | 5 |
| `douyin-cn-direct` | 直连 DIRECT | 抖音国内版 | 6 |
| `tiktok-proxy` | 代理 PROXY（指派到目标地区节点） | TikTok 全部地区，节点即地区 | 16 |
| `bilibili` | 可切换（指派 DIRECT 或地区节点） | 哔哩哔哩全域合并集，换指派即换地区：DIRECT=大陆，港/台节点=港澳台番，东南亚节点=Bstation | 72 |
| `iqiyi-cn-direct` | 直连 DIRECT | 爱奇艺中国大陆 | 7 |
| `iq-intl-proxy` | 代理 PROXY（指派到 iQ 服务地区节点） | 爱奇艺国际版 iQ.com | 1 |

## 分国家 / 地区单独成集的说明

- **哔哩哔哩**不拆分，合并为一份：同一批域名靠换指派/换策略组换地区——DIRECT 是大陆版，香港/台湾节点看港澳台限定番，东南亚节点用 Bstation（`bilibili.tv`）。与 ClashMeta 里一个 BiliBili 规则集 + 📺 哔哩哔哩选择组（香港/台湾/DIRECT）的做法一致；其他软件里建议同样给它建一个可切换的策略组，订阅时指派到那个组。
- **TikTok / 抖音**拆成两份：抖音国内直连，TikTok 单独走代理。TikTok 按出口 IP 定地区，给 TikTok 集指派哪个地区的节点，它就是哪个地区。
- **爱奇艺**拆成两份：大陆 `iqiyi.com` 直连，国际版 `iq.com` 单独走代理。
- **小米 / 米家**：小米系单独成集；米家（Mi Home）再单独一份，域名更具体，两份都是直连。米家账号绑定地区服务器（默认大陆），地区改境外时把米家集换指派到对应地区节点。

## 没法拆分的情况

国内外共用同一域名的服务（mi.com / xiaomi.com、huawei.com、dingtalk.com、xiaohongshu.com 等）无法按地区或路径拆分，目前整体直连。
