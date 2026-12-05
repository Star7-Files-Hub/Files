# Rules 分流规则总览

仓库 `Star7-Files-Hub/Files` 的分流规则目录。同一套逻辑规则集按软件分别存放，**改任何一条规则时，五个软件版本一次性同步改**，不要只改一份。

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
| `direct-cn-majors` | 直连 DIRECT | 国内大厂国内业务合集（已剔除单独成集的哔哩哔哩、抖音、爱奇艺） | 217 |
| `proxy-cn-overseas` | 代理 PROXY | 国内大厂境外业务合集（已剔除单独成集的 TikTok、爱奇艺国际版） | 64 |
| `douyin-cn-direct` | 直连 DIRECT | 抖音国内版 | 6 |
| `tiktok-proxy` | 代理 PROXY（指派到目标地区节点） | TikTok 全部地区，节点即地区 | 16 |
| `bilibili-cn-direct` | 直连 DIRECT | 哔哩哔哩中国大陆主站 | 11 |
| `bilibili-sea-proxy` | 代理 PROXY（指派到东南亚节点） | 哔哩哔哩国际版 / Bstation（东南亚） | 4 |
| `bilibili-hmt-proxy` | 代理 PROXY（指派到港澳台节点，与大陆集二选一） | 哔哩哔哩港澳台限定番剧 | 2 |
| `iqiyi-cn-direct` | 直连 DIRECT | 爱奇艺中国大陆 | 7 |
| `iq-intl-proxy` | 代理 PROXY（指派到 iQ 服务地区节点） | 爱奇艺国际版 iQ.com | 1 |

## 分国家 / 地区单独成集的说明

- **哔哩哔哩**拆成三份：中国大陆主站（直连）、东南亚国际版 Bstation（`bilibili.tv`，走东南亚节点）、港澳台限定番剧（走港澳台节点）。港澳台集与大陆集域名**故意重叠**，只能二选一：平时只启用大陆直连集；要看港澳台限定番时，启用港澳台集并保证它在规则顺序里排在大大陆集**前面**（各软件都是先命中者生效 / 靠前优先），此时哔哩哔哩整体走港澳台代理。
- **TikTok / 抖音**拆成两份：抖音国内直连，TikTok 单独走代理。TikTok 按出口 IP 定地区，给 TikTok 集指派哪个地区的节点，它就是哪个地区。
- **爱奇艺**拆成两份：大陆 `iqiyi.com` 直连，国际版 `iq.com` 单独走代理。

## 没法拆分的情况

国内外共用同一域名的服务（mi.com / xiaomi.com、huawei.com、dingtalk.com、xiaohongshu.com 等）无法按地区或路径拆分，目前在国内大厂直连合集里整体直连。
