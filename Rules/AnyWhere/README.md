# AnyWhere 分流规则（订阅版）

适用于 Anywhere（NodePassProject）的 `.arrs` 规则集。仓库：`Star7-Files-Hub/Files`，目录：`Rules/AnyWhere/`。

## 怎么用

用**订阅**方式添加，不要反复导入本地文件：本地导入每次新建一份规则集，订阅刷新则整份替换规则、且保留你在 App 里改的名字和指派。订阅地址就是下面每个文件给出的 raw 链接（路径以 `.arrs` 结尾）。

- 文件头 `routing = 1` 的集：首次订阅即为 **DIRECT**，导入后在 App > Routing 确认一遍。
- 文件头 `routing = 0` 的代理集：`.arrs` 写不了 PROXY，订阅后**必须**在 App > Routing 把它指派为显式 **PROXY** 或指定节点/链，否则它落在 Default / Neutral 层，不会生效、也压不过直连集。
- 所有集都指派了明确动作后同处 User 层，同层内更深的域名后缀优先；完全相同的规则，Routing 列表里排得更高的集优先。

## 分国家 / 地区单独成集的说明

- **哔哩哔哩**拆成三份：中国大陆主站（直连）、东南亚国际版 Bstation（`bilibili.tv`，走东南亚节点）、港澳台限定番剧（走港澳台节点）。港澳台集与大陆集域名**故意重叠**——Anywhere 没法按单个视频分地区，只能二选一：平时关掉港澳台集（或把它放在大陆集下面）走直连；要看港澳台限定番时，把港澳台集指派好并拖到大陆集**上面**，此时哔哩哔哩整体走港澳台代理。
- **TikTok / 抖音**拆成两份：抖音国内直连，TikTok 单独一份走代理。TikTok 按出口 IP 定地区，所以给 TikTok 集指派哪个地区的节点，它就是哪个地区，这就是它不并入境外合集的原因。
- **爱奇艺**拆成两份：大陆 `iqiyi.com` 直连，国际版 `iq.com` 单独走代理。

## 每一份规则的声明

以下逐份列出：文件名、集内名称、走法（指派动作）、用途、订阅地址、全部规则。规则类型：`2` = 域名后缀（匹配该域名及全部子域名），`0` = IPv4 CIDR，`1` = IPv6 CIDR，`3` = 域名关键词。本目录暂无关键词规则。

### direct-personal.arrs

- 集内名称：Seven Personal Direct
- 走法：直连 DIRECT（routing=1）
- 用途：Seven 个人直连域名，从他现有 AnyWhere 直连集迁移：自有服务 / Emby 线路等
- 规则数：16
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/direct-personal.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/direct-personal.arrs`
- 全部规则：
  - `2, 7star.eu.cc`（域名后缀）
  - `2, taoiptv.com`（域名后缀）
  - `2, challenges.cloudflare.com`（域名后缀）
  - `2, dx1.vemby01.de`（域名后缀）
  - `2, emby.bbong9.cn`（域名后缀）
  - `2, www.yuntv.de`（域名后缀）
  - `2, tg.843003.xyz`（域名后缀）
  - `2, apple.com`（域名后缀）
  - `2, emos.xzy.qzz.io`（域名后缀）
  - `2, emby.930407.xyz`（域名后缀）
  - `2, emby.taotu.ink`（域名后缀）
  - `2, saodu6.top`（域名后缀）
  - `2, ct.emby-rp.ccwu.cc`（域名后缀）
  - `2, frp-sea.com`（域名后缀）
  - `2, dsh.930407.xyz`（域名后缀）
  - `2, fd.808.1.cd`（域名后缀）

### telegram-proxy.arrs

- 集内名称：Telegram Proxy
- 走法：代理 PROXY（routing=0，订阅后必须在 App > Routing 手动指派为 PROXY 或指定节点/策略组）
- 用途：Telegram 单独成集，含 Seven 自加的 ghostpixel.win、glegram.site、194.221.250.0/24
- 规则数：24
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/telegram-proxy.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/telegram-proxy.arrs`
- 全部规则：
  - `2, telegram.org`（域名后缀）
  - `2, telegram.me`（域名后缀）
  - `2, t.me`（域名后缀）
  - `2, telesco.pe`（域名后缀）
  - `2, telegra.ph`（域名后缀）
  - `2, telegram.dog`（域名后缀）
  - `2, graph.org`（域名后缀）
  - `0, 91.105.192.0/23`（IPv4 CIDR）
  - `0, 91.108.4.0/22`（IPv4 CIDR）
  - `0, 91.108.8.0/22`（IPv4 CIDR）
  - `0, 91.108.12.0/22`（IPv4 CIDR）
  - `0, 91.108.16.0/22`（IPv4 CIDR）
  - `0, 91.108.20.0/22`（IPv4 CIDR）
  - `0, 91.108.56.0/22`（IPv4 CIDR）
  - `0, 95.161.64.0/20`（IPv4 CIDR）
  - `0, 149.154.160.0/20`（IPv4 CIDR）
  - `0, 185.76.151.0/24`（IPv4 CIDR）
  - `1, 2001:b28:f23c::/47`（IPv6 CIDR）
  - `1, 2001:b28:f23d::/48`（IPv6 CIDR）
  - `1, 2001:b28:f23f::/48`（IPv6 CIDR）
  - `1, 2001:67c:4e8::/48`（IPv6 CIDR）
  - `2, ghostpixel.win`（域名后缀）
  - `2, glegram.site`（域名后缀）
  - `0, 194.221.250.0/24`（IPv4 CIDR）

### direct-lan.arrs

- 集内名称：Seven Direct LAN
- 走法：直连 DIRECT（文件头 routing=1，首次订阅即生效）
- 用途：局域网 / 私有网段
- 规则数：13
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/direct-lan.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/direct-lan.arrs`
- 全部规则：
  - `2, localhost`（域名后缀）
  - `2, local`（域名后缀）
  - `2, home.arpa`（域名后缀）
  - `2, lan`（域名后缀）
  - `0, 10.0.0.0/8`（IPv4 CIDR）
  - `0, 172.16.0.0/12`（IPv4 CIDR）
  - `0, 192.168.0.0/16`（IPv4 CIDR）
  - `0, 100.64.0.0/10`（IPv4 CIDR）
  - `0, 169.254.0.0/16`（IPv4 CIDR）
  - `0, 127.0.0.0/8`（IPv4 CIDR）
  - `1, ::1/128`（IPv6 CIDR）
  - `1, fc00::/7`（IPv6 CIDR）
  - `1, fe80::/10`（IPv6 CIDR）

### direct-cn-majors.arrs

- 集内名称：Seven CN Majors Direct
- 走法：直连 DIRECT（routing=1）
- 用途：国内大厂国内业务合集，已剔除单独成集的哔哩哔哩、抖音、爱奇艺
- 规则数：217
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/direct-cn-majors.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/direct-cn-majors.arrs`
- 全部规则：
  - `2, qq.com`（域名后缀）
  - `2, qq.com.cn`（域名后缀）
  - `2, tencent.com`（域名后缀）
  - `2, tencent.cn`（域名后缀）
  - `2, tencent.com.cn`（域名后缀）
  - `2, tencent-cloud.com`（域名后缀）
  - `2, gtimg.com`（域名后缀）
  - `2, gtimg.cn`（域名后缀）
  - `2, gtimg.com.cn`（域名后缀）
  - `2, qpic.cn`（域名后缀）
  - `2, qlogo.cn`（域名后缀）
  - `2, idqqimg.com`（域名后缀）
  - `2, myqcloud.com`（域名后缀）
  - `2, qcloud.com`（域名后缀）
  - `2, qcloudimg.com`（域名后缀）
  - `2, qcloudcdn.com`（域名后缀）
  - `2, cloudbase.cn`（域名后缀）
  - `2, cloudbase.net`（域名后缀）
  - `2, tcloudbase.com`（域名后缀）
  - `2, tcloudbase.net`（域名后缀）
  - `2, dnspod.cn`（域名后缀）
  - `2, dnspod.com`（域名后缀）
  - `2, dns.pub`（域名后缀）
  - `2, foxmail.com`（域名后缀）
  - `2, qqmail.com`（域名后缀）
  - `2, wechat.com`（域名后缀）
  - `2, weixin.com`（域名后缀）
  - `2, servicewechat.com`（域名后缀）
  - `2, tenpay.com`（域名后缀）
  - `2, wechatpay.com`（域名后缀）
  - `2, wechatpay.cn`（域名后缀）
  - `2, weiyun.com`（域名后缀）
  - `2, myapp.com`（域名后缀）
  - `2, yingyongbao.com`（域名后缀）
  - `2, sogou.com`（域名后缀）
  - `2, huya.com`（域名后缀）
  - `2, douyu.com`（域名后缀）
  - `2, douyu.tv`（域名后缀）
  - `2, qidian.com`（域名后缀）
  - `2, qidian.cn`（域名后缀）
  - `2, yuewen.com`（域名后缀）
  - `2, kugou.com`（域名后缀）
  - `2, kuwo.cn`（域名后缀）
  - `2, taobao.com`（域名后缀）
  - `2, tmall.com`（域名后缀）
  - `2, tmall.cn`（域名后缀）
  - `2, 1688.com`（域名后缀）
  - `2, aliyun.com`（域名后缀）
  - `2, aliyuncs.com`（域名后缀）
  - `2, alikunlun.com`（域名后缀）
  - `2, alicdn.com`（域名后缀）
  - `2, taobaocdn.com`（域名后缀）
  - `2, mmstat.com`（域名后缀）
  - `2, tanx.com`（域名后缀）
  - `2, alimama.com`（域名后缀）
  - `2, alipay.com`（域名后缀）
  - `2, alipay.cn`（域名后缀）
  - `2, antfin.com`（域名后缀）
  - `2, zhifubao.com`（域名后缀）
  - `2, amap.com`（域名后缀）
  - `2, autonavi.com`（域名后缀）
  - `2, ele.me`（域名后缀）
  - `2, eleme.cn`（域名后缀）
  - `2, youku.com`（域名后缀）
  - `2, youku.cn`（域名后缀）
  - `2, tudou.com`（域名后缀）
  - `2, dingtalk.com`（域名后缀）
  - `2, cainiao.com`（域名后缀）
  - `2, xiami.com`（域名后缀）
  - `2, xiami.net`（域名后缀）
  - `2, uc.cn`（域名后缀）
  - `2, quark.cn`（域名后缀）
  - `2, qianwen.com`（域名后缀）
  - `2, aliyundrive.com`（域名后缀）
  - `2, alipan.com`（域名后缀）
  - `2, goofish.com`（域名后缀）
  - `2, idlefish.com`（域名后缀）
  - `2, damai.cn`（域名后缀）
  - `2, taopiaopiao.com`（域名后缀）
  - `2, fliggy.com`（域名后缀）
  - `2, umeng.com`（域名后缀）
  - `2, umengcloud.com`（域名后缀）
  - `2, toutiao.com`（域名后缀）
  - `2, toutiaocdn.com`（域名后缀）
  - `2, jinritoutiao.com`（域名后缀）
  - `2, snssdk.com`（域名后缀）
  - `2, pstatp.com`（域名后缀）
  - `2, byteimg.com`（域名后缀）
  - `2, bytecdn.cn`（域名后缀）
  - `2, feishu.cn`（域名后缀）
  - `2, volcengine.com`（域名后缀）
  - `2, volcengine.cn`（域名后缀）
  - `2, volces.com`（域名后缀）
  - `2, jianying.com`（域名后缀）
  - `2, jianying.cn`（域名后缀）
  - `2, coze.cn`（域名后缀）
  - `2, doubao.com`（域名后缀）
  - `2, ixigua.com`（域名后缀）
  - `2, xigua.com`（域名后缀）
  - `2, fanqienovel.com`（域名后缀）
  - `2, dongchedi.com`（域名后缀）
  - `2, huoshan.com`（域名后缀）
  - `2, baidu.com`（域名后缀）
  - `2, baidu.cn`（域名后缀）
  - `2, bdstatic.com`（域名后缀）
  - `2, bdimg.com`（域名后缀）
  - `2, bcebos.com`（域名后缀）
  - `2, baidubce.com`（域名后缀）
  - `2, baidupcs.com`（域名后缀）
  - `2, baiducontent.com`（域名后缀）
  - `2, duxiaoman.com`（域名后缀）
  - `2, baifubao.com`（域名后缀）
  - `2, haokan.com`（域名后缀）
  - `2, 163.com`（域名后缀）
  - `2, 126.com`（域名后缀）
  - `2, 126.net`（域名后缀）
  - `2, 127.net`（域名后缀）
  - `2, netease.com`（域名后缀）
  - `2, netease.cn`（域名后缀）
  - `2, 163yun.com`（域名后缀）
  - `2, youdao.com`（域名后缀）
  - `2, youdao.cn`（域名后缀）
  - `2, ydstatic.com`（域名后缀）
  - `2, lofter.com`（域名后缀）
  - `2, kaola.com`（域名后缀）
  - `2, yanxuan.com`（域名后缀）
  - `2, jd.com`（域名后缀）
  - `2, jd.cn`（域名后缀）
  - `2, jingdong.com`（域名后缀）
  - `2, jdcloud.com`（域名后缀）
  - `2, 360buy.com`（域名后缀）
  - `2, 360buyimg.com`（域名后缀）
  - `2, jdcdn.com`（域名后缀）
  - `2, jdpay.com`（域名后缀）
  - `2, jdh.com`（域名后缀）
  - `2, daojia.com`（域名后缀）
  - `2, meituan.com`（域名后缀）
  - `2, meituan.net`（域名后缀）
  - `2, dianping.com`（域名后缀）
  - `2, maoyan.com`（域名后缀）
  - `2, sankuai.com`（域名后缀）
  - `2, dpfile.com`（域名后缀）
  - `2, pinduoduo.com`（域名后缀）
  - `2, pinduoduo.cn`（域名后缀）
  - `2, yangkeduo.com`（域名后缀）
  - `2, pddpic.com`（域名后缀）
  - `2, xunmeng.com`（域名后缀）
  - `2, xiaomi.com`（域名后缀）
  - `2, xiaomi.cn`（域名后缀）
  - `2, mi.com`（域名后缀）
  - `2, mi.cn`（域名后缀）
  - `2, miui.com`（域名后缀）
  - `2, xiaomi.net`（域名后缀）
  - `2, xiaomiyoupin.com`（域名后缀）
  - `2, duokan.com`（域名后缀）
  - `2, kuaishou.com`（域名后缀）
  - `2, kuaishou.cn`（域名后缀）
  - `2, gifshow.com`（域名后缀）
  - `2, kwai.cn`（域名后缀）
  - `2, yximgs.com`（域名后缀）
  - `2, ksapisrv.com`（域名后缀）
  - `2, acfun.cn`（域名后缀）
  - `2, xiaohongshu.com`（域名后缀）
  - `2, xiaohongshu.cn`（域名后缀）
  - `2, xhscdn.com`（域名后缀）
  - `2, xhslink.com`（域名后缀）
  - `2, zhihu.com`（域名后缀）
  - `2, zhimg.com`（域名后缀）
  - `2, douban.com`（域名后缀）
  - `2, doubanio.com`（域名后缀）
  - `2, weibo.com`（域名后缀）
  - `2, weibo.cn`（域名后缀）
  - `2, weibocdn.com`（域名后缀）
  - `2, sina.com.cn`（域名后缀）
  - `2, sina.cn`（域名后缀）
  - `2, sinaimg.cn`（域名后缀）
  - `2, sinapic.cn`（域名后缀）
  - `2, didichuxing.com`（域名后缀）
  - `2, xiaojukeji.com`（域名后缀）
  - `2, diditaxi.com.cn`（域名后缀）
  - `2, ctrip.com`（域名后缀）
  - `2, ctrip.cn`（域名后缀）
  - `2, qunar.com`（域名后缀）
  - `2, qunar.cn`（域名后缀）
  - `2, c-ctrip.com`（域名后缀）
  - `2, 360.cn`（域名后缀）
  - `2, 360.com`（域名后缀）
  - `2, qihoo.com`（域名后缀）
  - `2, qhimg.com`（域名后缀）
  - `2, qhres.com`（域名后缀）
  - `2, so.com`（域名后缀）
  - `2, sohu.com`（域名后缀）
  - `2, 17173.com`（域名后缀）
  - `2, xunlei.com`（域名后缀）
  - `2, sandai.net`（域名后缀）
  - `2, wps.cn`（域名后缀）
  - `2, kdocs.cn`（域名后缀）
  - `2, kingsoft.com`（域名后缀）
  - `2, mihoyo.com`（域名后缀）
  - `2, yuanshen.com`（域名后缀）
  - `2, bh3.com`（域名后缀）
  - `2, huawei.com`（域名后缀）
  - `2, huaweicloud.com`（域名后缀）
  - `2, myhuaweicloud.com`（域名后缀）
  - `2, vmall.com`（域名后缀）
  - `2, honor.com`（域名后缀）
  - `2, honor.cn`（域名后缀）
  - `2, oppo.com`（域名后缀）
  - `2, oppo.cn`（域名后缀）
  - `2, vivo.com`（域名后缀）
  - `2, vivo.com.cn`（域名后缀）
  - `2, sf-express.com`（域名后缀）
  - `2, sf-express.cn`（域名后缀）
  - `2, zto.cn`（域名后缀）
  - `2, sto.cn`（域名后缀）
  - `2, deppon.com`（域名后缀）
  - `2, jtexpress.cn`（域名后缀）

### proxy-cn-overseas.arrs

- 集内名称：Seven CN Overseas Proxy
- 走法：代理 PROXY（routing=0，订阅后必须在 App > Routing 手动指派为 PROXY 或指定节点）
- 用途：国内大厂境外业务合集，已剔除单独成集的 TikTok、爱奇艺国际版
- 规则数：64
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/proxy-cn-overseas.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/proxy-cn-overseas.arrs`
- 全部规则：
  - `2, larksuite.com`（域名后缀）
  - `2, capcut.com`（域名后缀）
  - `2, dreamina.com`（域名后缀）
  - `2, coze.com`（域名后缀）
  - `2, lemon8.com`（域名后缀）
  - `2, picoxr.com`（域名后缀）
  - `2, pico-interactive.com`（域名后缀）
  - `2, moonton.com`（域名后缀）
  - `2, mobilelegends.com`（域名后缀）
  - `2, aliexpress.com`（域名后缀）
  - `2, aliexpress.ru`（域名后缀）
  - `2, alibaba.com`（域名后缀）
  - `2, alibabacloud.com`（域名后缀）
  - `2, lazada.com`（域名后缀）
  - `2, lazada.sg`（域名后缀）
  - `2, lazada.vn`（域名后缀）
  - `2, lazada.co.th`（域名后缀）
  - `2, lazada.com.my`（域名后缀）
  - `2, lazada.co.id`（域名后缀）
  - `2, lazada.com.ph`（域名后缀）
  - `2, daraz.com`（域名后缀）
  - `2, daraz.pk`（域名后缀）
  - `2, daraz.com.bd`（域名后缀）
  - `2, daraz.lk`（域名后缀）
  - `2, daraz.com.np`（域名后缀）
  - `2, trendyol.com`（域名后缀）
  - `2, alipayplus.com`（域名后缀）
  - `2, worldfirst.com`（域名后缀）
  - `2, antom.com`（域名后缀）
  - `2, ucweb.com`（域名后缀）
  - `2, tencentcloud.com`（域名后缀）
  - `2, levelinfinite.com`（域名后缀）
  - `2, riotgames.com`（域名后缀）
  - `2, leagueoflegends.com`（域名后缀）
  - `2, valorant.com`（域名后缀）
  - `2, playvalorant.com`（域名后缀）
  - `2, supercell.com`（域名后缀）
  - `2, miniclip.com`（域名后缀）
  - `2, wetv.vip`（域名后缀）
  - `2, iflix.com`（域名后缀）
  - `2, joox.com`（域名后缀）
  - `2, pubgmobile.com`（域名后缀）
  - `2, english.ctrip.com`（域名后缀）
  - `2, temu.com`（域名后缀）
  - `2, joybuy.com`（域名后缀）
  - `2, joybuy.de`（域名后缀）
  - `2, joybuy.es`（域名后缀）
  - `2, joybuy.co.uk`（域名后缀）
  - `2, jd.ru`（域名后缀）
  - `2, keeta.com`（域名后缀）
  - `2, kwai.com`（域名后缀）
  - `2, snackvideo.com`（域名后缀）
  - `2, didiglobal.com`（域名后缀）
  - `2, 99app.com`（域名后缀）
  - `2, trip.com`（域名后缀）
  - `2, skyscanner.com`（域名后缀）
  - `2, skyscanner.net`（域名后缀）
  - `2, hao123.com`（域名后缀）
  - `2, neteasegames.com`（域名后缀）
  - `2, hoyoverse.com`（域名后缀）
  - `2, hoyolab.com`（域名后缀）
  - `2, po.co`（域名后缀）
  - `2, shein.com`（域名后缀）
  - `2, sheingroup.com`（域名后缀）

### douyin-cn-direct.arrs

- 集内名称：Douyin CN Direct
- 走法：直连 DIRECT（routing=1）
- 用途：抖音国内版，与 TikTok 同属字节、走法相反
- 规则数：6
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/douyin-cn-direct.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/douyin-cn-direct.arrs`
- 全部规则：
  - `2, douyin.com`（域名后缀）
  - `2, douyincdn.com`（域名后缀）
  - `2, douyinpic.com`（域名后缀）
  - `2, douyinstatic.com`（域名后缀）
  - `2, amemv.com`（域名后缀）
  - `2, iesdouyin.com`（域名后缀）

### tiktok-proxy.arrs

- 集内名称：TikTok Proxy
- 走法：代理 PROXY（routing=0，手动指派到目标地区节点，指派哪个节点就是哪个地区）
- 用途：TikTok 全部地区
- 规则数：16
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/tiktok-proxy.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/tiktok-proxy.arrs`
- 全部规则：
  - `2, tiktok.com`（域名后缀）
  - `2, tiktokv.com`（域名后缀）
  - `2, tiktokv.us`（域名后缀）
  - `2, tiktokv.eu`（域名后缀）
  - `2, tiktokw.eu`（域名后缀）
  - `2, tiktokcdn.com`（域名后缀）
  - `2, tiktokcdn-us.com`（域名后缀）
  - `2, tiktokapis.com`（域名后缀）
  - `2, musical.ly`（域名后缀）
  - `2, byteoversea.com`（域名后缀）
  - `2, ibytedtos.com`（域名后缀）
  - `2, bytedance.com`（域名后缀）
  - `2, tiktokbusiness.com`（域名后缀）
  - `2, tiktokforbusiness.com`（域名后缀）
  - `2, tiktokshop.com`（域名后缀）
  - `2, tiktokglobalshop.com`（域名后缀）

### bilibili-cn-direct.arrs

- 集内名称：Bilibili CN Direct
- 走法：直连 DIRECT（routing=1）
- 用途：哔哩哔哩中国大陆主站
- 规则数：11
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/bilibili-cn-direct.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/bilibili-cn-direct.arrs`
- 全部规则：
  - `2, bilibili.com`（域名后缀）
  - `2, bilibili.cn`（域名后缀）
  - `2, biliapi.com`（域名后缀）
  - `2, biliapi.net`（域名后缀）
  - `2, bilivideo.com`（域名后缀）
  - `2, bilivideo.cn`（域名后缀）
  - `2, hdslb.com`（域名后缀）
  - `2, b23.tv`（域名后缀）
  - `2, acgvideo.com`（域名后缀）
  - `2, biliimg.com`（域名后缀）
  - `2, biligame.com`（域名后缀）

### bilibili-sea-proxy.arrs

- 集内名称：Bilibili SEA Bstation Proxy
- 走法：代理 PROXY（routing=0，手动指派到东南亚节点，如 SG/VN/ID/TH）
- 用途：哔哩哔哩国际版 / Bstation（东南亚）
- 规则数：4
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/bilibili-sea-proxy.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/bilibili-sea-proxy.arrs`
- 全部规则：
  - `2, bilibili.tv`（域名后缀）
  - `2, bstarstatic.com`（域名后缀）
  - `2, bilibilicomics.com`（域名后缀）
  - `2, intl.bilibili.com`（域名后缀）

### bilibili-hmt-proxy.arrs

- 集内名称：Bilibili HMT Proxy
- 走法：代理 PROXY（routing=0，手动指派到港澳台节点；与 bilibili-cn-direct 域名重叠，二选一，见下方说明）
- 用途：哔哩哔哩港澳台限定番剧
- 规则数：2
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/bilibili-hmt-proxy.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/bilibili-hmt-proxy.arrs`
- 全部规则：
  - `2, bilibili.com`（域名后缀）
  - `2, acgvideo.com`（域名后缀）

### iqiyi-cn-direct.arrs

- 集内名称：iQiyi CN Direct
- 走法：直连 DIRECT（routing=1）
- 用途：爱奇艺中国大陆
- 规则数：7
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/iqiyi-cn-direct.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/iqiyi-cn-direct.arrs`
- 全部规则：
  - `2, iqiyi.com`（域名后缀）
  - `2, iqiyi.cn`（域名后缀）
  - `2, qiyi.com`（域名后缀）
  - `2, qiyi.cn`（域名后缀）
  - `2, iqiyipic.com`（域名后缀）
  - `2, ppstream.com`（域名后缀）
  - `2, pps.tv`（域名后缀）

### iq-intl-proxy.arrs

- 集内名称：iQ Intl Proxy
- 走法：代理 PROXY（routing=0，手动指派到 iQ 服务地区节点）
- 用途：爱奇艺国际版 iQ.com
- 规则数：1
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/iq-intl-proxy.arrs`
- 一键订阅（在装有 Anywhere 的设备上打开）：`anywhere://add-rule-set?link=https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/AnyWhere/iq-intl-proxy.arrs`
- 全部规则：
  - `2, iq.com`（域名后缀）

## 没法拆分的情况

国内外共用同一域名的服务（mi.com / xiaomi.com、huawei.com、dingtalk.com、xiaohongshu.com 等）无法按地区或路径拆分，目前收在国内大厂直连集里整体直连，详见各集文件内注释。
