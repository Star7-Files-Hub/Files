# Quantumult X 分流规则（订阅版）

与 `../AnyWhere/` 是同一套逻辑规则集的 Quantumult X 格式版本，内容保持同步：改规则时五个软件版本一起改。

## 怎么用

Quantumult X 的规则**自带策略**：直连集每条是 `direct`、代理集每条是 `proxy`（均为内置策略）。在配置 `[filter_remote]` 段订阅：

```
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/direct-lan.list, tag=direct-lan, force-policy=direct, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/direct-personal.list, tag=direct-personal, force-policy=direct, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/telegram-proxy.list, tag=telegram-proxy, force-policy=proxy, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/direct-cn-majors.list, tag=direct-cn-majors, force-policy=direct, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/proxy-cn-overseas.list, tag=proxy-cn-overseas, force-policy=proxy, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/douyin-cn-direct.list, tag=douyin-cn-direct, force-policy=direct, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/tiktok-proxy.list, tag=tiktok-proxy, force-policy=proxy, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/bilibili-cn-direct.list, tag=bilibili-cn-direct, force-policy=direct, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/bilibili-sea-proxy.list, tag=bilibili-sea-proxy, force-policy=proxy, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/bilibili-hmt-proxy.list, tag=bilibili-hmt-proxy, force-policy=proxy, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/iqiyi-cn-direct.list, tag=iqiyi-cn-direct, force-policy=direct, update-interval=86400, opt-parser=false, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/iq-intl-proxy.list, tag=iq-intl-proxy, force-policy=proxy, update-interval=86400, opt-parser=false, enabled=true
```

地区集（tiktok / bilibili-sea / bilibili-hmt / iq-intl）把 `force-policy=` 换成你对应地区的策略组名即可，`force-policy` 会覆盖文件内自带的 `proxy`。
## 分国家 / 地区单独成集的说明

- **哔哩哔哩**拆成三份：中国大陆主站（直连）、东南亚国际版 Bstation（`bilibili.tv`，走东南亚节点）、港澳台限定番剧（走港澳台节点）。港澳台集与大陆集域名**故意重叠**，只能二选一：平时只启用大陆直连集；要看港澳台限定番时，启用港澳台集并保证它在规则顺序里排在大大陆集**前面**（各软件都是先命中者生效 / 靠前优先），此时哔哩哔哩整体走港澳台代理。
- **TikTok / 抖音**拆成两份：抖音国内直连，TikTok 单独走代理。TikTok 按出口 IP 定地区，给 TikTok 集指派哪个地区的节点，它就是哪个地区。
- **爱奇艺**拆成两份：大陆 `iqiyi.com` 直连，国际版 `iq.com` 单独走代理。

## 每一份规则的声明

规则为 Quantumult X filter 格式：`host-suffix` / `host-keyword` / `ip-cidr` / `ip6-cidr`，每条第三段是策略。

### direct-lan.list

- 走法：直连 DIRECT
- 用途：局域网 / 私有网段
- 规则数：13
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/direct-lan.list`
- 全部规则：
  - `host-suffix, localhost, direct`
  - `host-suffix, local, direct`
  - `host-suffix, home.arpa, direct`
  - `host-suffix, lan, direct`
  - `ip-cidr, 10.0.0.0/8, direct`
  - `ip-cidr, 172.16.0.0/12, direct`
  - `ip-cidr, 192.168.0.0/16, direct`
  - `ip-cidr, 100.64.0.0/10, direct`
  - `ip-cidr, 169.254.0.0/16, direct`
  - `ip-cidr, 127.0.0.0/8, direct`
  - `ip6-cidr, ::1/128, direct`
  - `ip6-cidr, fc00::/7, direct`
  - `ip6-cidr, fe80::/10, direct`

### direct-personal.list

- 走法：直连 DIRECT
- 用途：Seven 个人直连域名（自有服务 / Emby 线路等，从现有直连集迁移）
- 规则数：16
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/direct-personal.list`
- 全部规则：
  - `host-suffix, 7star.eu.cc, direct`
  - `host-suffix, taoiptv.com, direct`
  - `host-suffix, challenges.cloudflare.com, direct`
  - `host-suffix, dx1.vemby01.de, direct`
  - `host-suffix, emby.bbong9.cn, direct`
  - `host-suffix, www.yuntv.de, direct`
  - `host-suffix, tg.843003.xyz, direct`
  - `host-suffix, apple.com, direct`
  - `host-suffix, emos.xzy.qzz.io, direct`
  - `host-suffix, emby.930407.xyz, direct`
  - `host-suffix, emby.taotu.ink, direct`
  - `host-suffix, saodu6.top, direct`
  - `host-suffix, ct.emby-rp.ccwu.cc, direct`
  - `host-suffix, frp-sea.com, direct`
  - `host-suffix, dsh.930407.xyz, direct`
  - `host-suffix, fd.808.1.cd, direct`

### telegram-proxy.list

- 走法：代理 PROXY（指派到 Telegram 策略组/节点）
- 用途：Telegram 单独成集，含自加规则 ghostpixel.win、glegram.site、194.221.250.0/24
- 规则数：24
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/telegram-proxy.list`
- 全部规则：
  - `host-suffix, telegram.org, proxy`
  - `host-suffix, telegram.me, proxy`
  - `host-suffix, t.me, proxy`
  - `host-suffix, telesco.pe, proxy`
  - `host-suffix, telegra.ph, proxy`
  - `host-suffix, telegram.dog, proxy`
  - `host-suffix, graph.org, proxy`
  - `ip-cidr, 91.105.192.0/23, proxy`
  - `ip-cidr, 91.108.4.0/22, proxy`
  - `ip-cidr, 91.108.8.0/22, proxy`
  - `ip-cidr, 91.108.12.0/22, proxy`
  - `ip-cidr, 91.108.16.0/22, proxy`
  - `ip-cidr, 91.108.20.0/22, proxy`
  - `ip-cidr, 91.108.56.0/22, proxy`
  - `ip-cidr, 95.161.64.0/20, proxy`
  - `ip-cidr, 149.154.160.0/20, proxy`
  - `ip-cidr, 185.76.151.0/24, proxy`
  - `ip6-cidr, 2001:b28:f23c::/47, proxy`
  - `ip6-cidr, 2001:b28:f23d::/48, proxy`
  - `ip6-cidr, 2001:b28:f23f::/48, proxy`
  - `ip6-cidr, 2001:67c:4e8::/48, proxy`
  - `host-suffix, ghostpixel.win, proxy`
  - `host-suffix, glegram.site, proxy`
  - `ip-cidr, 194.221.250.0/24, proxy`

### direct-cn-majors.list

- 走法：直连 DIRECT
- 用途：国内大厂国内业务合集（已剔除单独成集的哔哩哔哩、抖音、爱奇艺）
- 规则数：217
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/direct-cn-majors.list`
- 全部规则：
  - `host-suffix, qq.com, direct`
  - `host-suffix, qq.com.cn, direct`
  - `host-suffix, tencent.com, direct`
  - `host-suffix, tencent.cn, direct`
  - `host-suffix, tencent.com.cn, direct`
  - `host-suffix, tencent-cloud.com, direct`
  - `host-suffix, gtimg.com, direct`
  - `host-suffix, gtimg.cn, direct`
  - `host-suffix, gtimg.com.cn, direct`
  - `host-suffix, qpic.cn, direct`
  - `host-suffix, qlogo.cn, direct`
  - `host-suffix, idqqimg.com, direct`
  - `host-suffix, myqcloud.com, direct`
  - `host-suffix, qcloud.com, direct`
  - `host-suffix, qcloudimg.com, direct`
  - `host-suffix, qcloudcdn.com, direct`
  - `host-suffix, cloudbase.cn, direct`
  - `host-suffix, cloudbase.net, direct`
  - `host-suffix, tcloudbase.com, direct`
  - `host-suffix, tcloudbase.net, direct`
  - `host-suffix, dnspod.cn, direct`
  - `host-suffix, dnspod.com, direct`
  - `host-suffix, dns.pub, direct`
  - `host-suffix, foxmail.com, direct`
  - `host-suffix, qqmail.com, direct`
  - `host-suffix, wechat.com, direct`
  - `host-suffix, weixin.com, direct`
  - `host-suffix, servicewechat.com, direct`
  - `host-suffix, tenpay.com, direct`
  - `host-suffix, wechatpay.com, direct`
  - `host-suffix, wechatpay.cn, direct`
  - `host-suffix, weiyun.com, direct`
  - `host-suffix, myapp.com, direct`
  - `host-suffix, yingyongbao.com, direct`
  - `host-suffix, sogou.com, direct`
  - `host-suffix, huya.com, direct`
  - `host-suffix, douyu.com, direct`
  - `host-suffix, douyu.tv, direct`
  - `host-suffix, qidian.com, direct`
  - `host-suffix, qidian.cn, direct`
  - `host-suffix, yuewen.com, direct`
  - `host-suffix, kugou.com, direct`
  - `host-suffix, kuwo.cn, direct`
  - `host-suffix, taobao.com, direct`
  - `host-suffix, tmall.com, direct`
  - `host-suffix, tmall.cn, direct`
  - `host-suffix, 1688.com, direct`
  - `host-suffix, aliyun.com, direct`
  - `host-suffix, aliyuncs.com, direct`
  - `host-suffix, alikunlun.com, direct`
  - `host-suffix, alicdn.com, direct`
  - `host-suffix, taobaocdn.com, direct`
  - `host-suffix, mmstat.com, direct`
  - `host-suffix, tanx.com, direct`
  - `host-suffix, alimama.com, direct`
  - `host-suffix, alipay.com, direct`
  - `host-suffix, alipay.cn, direct`
  - `host-suffix, antfin.com, direct`
  - `host-suffix, zhifubao.com, direct`
  - `host-suffix, amap.com, direct`
  - `host-suffix, autonavi.com, direct`
  - `host-suffix, ele.me, direct`
  - `host-suffix, eleme.cn, direct`
  - `host-suffix, youku.com, direct`
  - `host-suffix, youku.cn, direct`
  - `host-suffix, tudou.com, direct`
  - `host-suffix, dingtalk.com, direct`
  - `host-suffix, cainiao.com, direct`
  - `host-suffix, xiami.com, direct`
  - `host-suffix, xiami.net, direct`
  - `host-suffix, uc.cn, direct`
  - `host-suffix, quark.cn, direct`
  - `host-suffix, qianwen.com, direct`
  - `host-suffix, aliyundrive.com, direct`
  - `host-suffix, alipan.com, direct`
  - `host-suffix, goofish.com, direct`
  - `host-suffix, idlefish.com, direct`
  - `host-suffix, damai.cn, direct`
  - `host-suffix, taopiaopiao.com, direct`
  - `host-suffix, fliggy.com, direct`
  - `host-suffix, umeng.com, direct`
  - `host-suffix, umengcloud.com, direct`
  - `host-suffix, toutiao.com, direct`
  - `host-suffix, toutiaocdn.com, direct`
  - `host-suffix, jinritoutiao.com, direct`
  - `host-suffix, snssdk.com, direct`
  - `host-suffix, pstatp.com, direct`
  - `host-suffix, byteimg.com, direct`
  - `host-suffix, bytecdn.cn, direct`
  - `host-suffix, feishu.cn, direct`
  - `host-suffix, volcengine.com, direct`
  - `host-suffix, volcengine.cn, direct`
  - `host-suffix, volces.com, direct`
  - `host-suffix, jianying.com, direct`
  - `host-suffix, jianying.cn, direct`
  - `host-suffix, coze.cn, direct`
  - `host-suffix, doubao.com, direct`
  - `host-suffix, ixigua.com, direct`
  - `host-suffix, xigua.com, direct`
  - `host-suffix, fanqienovel.com, direct`
  - `host-suffix, dongchedi.com, direct`
  - `host-suffix, huoshan.com, direct`
  - `host-suffix, baidu.com, direct`
  - `host-suffix, baidu.cn, direct`
  - `host-suffix, bdstatic.com, direct`
  - `host-suffix, bdimg.com, direct`
  - `host-suffix, bcebos.com, direct`
  - `host-suffix, baidubce.com, direct`
  - `host-suffix, baidupcs.com, direct`
  - `host-suffix, baiducontent.com, direct`
  - `host-suffix, duxiaoman.com, direct`
  - `host-suffix, baifubao.com, direct`
  - `host-suffix, haokan.com, direct`
  - `host-suffix, 163.com, direct`
  - `host-suffix, 126.com, direct`
  - `host-suffix, 126.net, direct`
  - `host-suffix, 127.net, direct`
  - `host-suffix, netease.com, direct`
  - `host-suffix, netease.cn, direct`
  - `host-suffix, 163yun.com, direct`
  - `host-suffix, youdao.com, direct`
  - `host-suffix, youdao.cn, direct`
  - `host-suffix, ydstatic.com, direct`
  - `host-suffix, lofter.com, direct`
  - `host-suffix, kaola.com, direct`
  - `host-suffix, yanxuan.com, direct`
  - `host-suffix, jd.com, direct`
  - `host-suffix, jd.cn, direct`
  - `host-suffix, jingdong.com, direct`
  - `host-suffix, jdcloud.com, direct`
  - `host-suffix, 360buy.com, direct`
  - `host-suffix, 360buyimg.com, direct`
  - `host-suffix, jdcdn.com, direct`
  - `host-suffix, jdpay.com, direct`
  - `host-suffix, jdh.com, direct`
  - `host-suffix, daojia.com, direct`
  - `host-suffix, meituan.com, direct`
  - `host-suffix, meituan.net, direct`
  - `host-suffix, dianping.com, direct`
  - `host-suffix, maoyan.com, direct`
  - `host-suffix, sankuai.com, direct`
  - `host-suffix, dpfile.com, direct`
  - `host-suffix, pinduoduo.com, direct`
  - `host-suffix, pinduoduo.cn, direct`
  - `host-suffix, yangkeduo.com, direct`
  - `host-suffix, pddpic.com, direct`
  - `host-suffix, xunmeng.com, direct`
  - `host-suffix, xiaomi.com, direct`
  - `host-suffix, xiaomi.cn, direct`
  - `host-suffix, mi.com, direct`
  - `host-suffix, mi.cn, direct`
  - `host-suffix, miui.com, direct`
  - `host-suffix, xiaomi.net, direct`
  - `host-suffix, xiaomiyoupin.com, direct`
  - `host-suffix, duokan.com, direct`
  - `host-suffix, kuaishou.com, direct`
  - `host-suffix, kuaishou.cn, direct`
  - `host-suffix, gifshow.com, direct`
  - `host-suffix, kwai.cn, direct`
  - `host-suffix, yximgs.com, direct`
  - `host-suffix, ksapisrv.com, direct`
  - `host-suffix, acfun.cn, direct`
  - `host-suffix, xiaohongshu.com, direct`
  - `host-suffix, xiaohongshu.cn, direct`
  - `host-suffix, xhscdn.com, direct`
  - `host-suffix, xhslink.com, direct`
  - `host-suffix, zhihu.com, direct`
  - `host-suffix, zhimg.com, direct`
  - `host-suffix, douban.com, direct`
  - `host-suffix, doubanio.com, direct`
  - `host-suffix, weibo.com, direct`
  - `host-suffix, weibo.cn, direct`
  - `host-suffix, weibocdn.com, direct`
  - `host-suffix, sina.com.cn, direct`
  - `host-suffix, sina.cn, direct`
  - `host-suffix, sinaimg.cn, direct`
  - `host-suffix, sinapic.cn, direct`
  - `host-suffix, didichuxing.com, direct`
  - `host-suffix, xiaojukeji.com, direct`
  - `host-suffix, diditaxi.com.cn, direct`
  - `host-suffix, ctrip.com, direct`
  - `host-suffix, ctrip.cn, direct`
  - `host-suffix, qunar.com, direct`
  - `host-suffix, qunar.cn, direct`
  - `host-suffix, c-ctrip.com, direct`
  - `host-suffix, 360.cn, direct`
  - `host-suffix, 360.com, direct`
  - `host-suffix, qihoo.com, direct`
  - `host-suffix, qhimg.com, direct`
  - `host-suffix, qhres.com, direct`
  - `host-suffix, so.com, direct`
  - `host-suffix, sohu.com, direct`
  - `host-suffix, 17173.com, direct`
  - `host-suffix, xunlei.com, direct`
  - `host-suffix, sandai.net, direct`
  - `host-suffix, wps.cn, direct`
  - `host-suffix, kdocs.cn, direct`
  - `host-suffix, kingsoft.com, direct`
  - `host-suffix, mihoyo.com, direct`
  - `host-suffix, yuanshen.com, direct`
  - `host-suffix, bh3.com, direct`
  - `host-suffix, huawei.com, direct`
  - `host-suffix, huaweicloud.com, direct`
  - `host-suffix, myhuaweicloud.com, direct`
  - `host-suffix, vmall.com, direct`
  - `host-suffix, honor.com, direct`
  - `host-suffix, honor.cn, direct`
  - `host-suffix, oppo.com, direct`
  - `host-suffix, oppo.cn, direct`
  - `host-suffix, vivo.com, direct`
  - `host-suffix, vivo.com.cn, direct`
  - `host-suffix, sf-express.com, direct`
  - `host-suffix, sf-express.cn, direct`
  - `host-suffix, zto.cn, direct`
  - `host-suffix, sto.cn, direct`
  - `host-suffix, deppon.com, direct`
  - `host-suffix, jtexpress.cn, direct`

### proxy-cn-overseas.list

- 走法：代理 PROXY
- 用途：国内大厂境外业务合集（已剔除单独成集的 TikTok、爱奇艺国际版）
- 规则数：64
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/proxy-cn-overseas.list`
- 全部规则：
  - `host-suffix, larksuite.com, proxy`
  - `host-suffix, capcut.com, proxy`
  - `host-suffix, dreamina.com, proxy`
  - `host-suffix, coze.com, proxy`
  - `host-suffix, lemon8.com, proxy`
  - `host-suffix, picoxr.com, proxy`
  - `host-suffix, pico-interactive.com, proxy`
  - `host-suffix, moonton.com, proxy`
  - `host-suffix, mobilelegends.com, proxy`
  - `host-suffix, aliexpress.com, proxy`
  - `host-suffix, aliexpress.ru, proxy`
  - `host-suffix, alibaba.com, proxy`
  - `host-suffix, alibabacloud.com, proxy`
  - `host-suffix, lazada.com, proxy`
  - `host-suffix, lazada.sg, proxy`
  - `host-suffix, lazada.vn, proxy`
  - `host-suffix, lazada.co.th, proxy`
  - `host-suffix, lazada.com.my, proxy`
  - `host-suffix, lazada.co.id, proxy`
  - `host-suffix, lazada.com.ph, proxy`
  - `host-suffix, daraz.com, proxy`
  - `host-suffix, daraz.pk, proxy`
  - `host-suffix, daraz.com.bd, proxy`
  - `host-suffix, daraz.lk, proxy`
  - `host-suffix, daraz.com.np, proxy`
  - `host-suffix, trendyol.com, proxy`
  - `host-suffix, alipayplus.com, proxy`
  - `host-suffix, worldfirst.com, proxy`
  - `host-suffix, antom.com, proxy`
  - `host-suffix, ucweb.com, proxy`
  - `host-suffix, tencentcloud.com, proxy`
  - `host-suffix, levelinfinite.com, proxy`
  - `host-suffix, riotgames.com, proxy`
  - `host-suffix, leagueoflegends.com, proxy`
  - `host-suffix, valorant.com, proxy`
  - `host-suffix, playvalorant.com, proxy`
  - `host-suffix, supercell.com, proxy`
  - `host-suffix, miniclip.com, proxy`
  - `host-suffix, wetv.vip, proxy`
  - `host-suffix, iflix.com, proxy`
  - `host-suffix, joox.com, proxy`
  - `host-suffix, pubgmobile.com, proxy`
  - `host-suffix, english.ctrip.com, proxy`
  - `host-suffix, temu.com, proxy`
  - `host-suffix, joybuy.com, proxy`
  - `host-suffix, joybuy.de, proxy`
  - `host-suffix, joybuy.es, proxy`
  - `host-suffix, joybuy.co.uk, proxy`
  - `host-suffix, jd.ru, proxy`
  - `host-suffix, keeta.com, proxy`
  - `host-suffix, kwai.com, proxy`
  - `host-suffix, snackvideo.com, proxy`
  - `host-suffix, didiglobal.com, proxy`
  - `host-suffix, 99app.com, proxy`
  - `host-suffix, trip.com, proxy`
  - `host-suffix, skyscanner.com, proxy`
  - `host-suffix, skyscanner.net, proxy`
  - `host-suffix, hao123.com, proxy`
  - `host-suffix, neteasegames.com, proxy`
  - `host-suffix, hoyoverse.com, proxy`
  - `host-suffix, hoyolab.com, proxy`
  - `host-suffix, po.co, proxy`
  - `host-suffix, shein.com, proxy`
  - `host-suffix, sheingroup.com, proxy`

### douyin-cn-direct.list

- 走法：直连 DIRECT
- 用途：抖音国内版
- 规则数：6
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/douyin-cn-direct.list`
- 全部规则：
  - `host-suffix, douyin.com, direct`
  - `host-suffix, douyincdn.com, direct`
  - `host-suffix, douyinpic.com, direct`
  - `host-suffix, douyinstatic.com, direct`
  - `host-suffix, amemv.com, direct`
  - `host-suffix, iesdouyin.com, direct`

### tiktok-proxy.list

- 走法：代理 PROXY（指派到目标地区节点）
- 用途：TikTok 全部地区，节点即地区
- 规则数：16
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/tiktok-proxy.list`
- 全部规则：
  - `host-suffix, tiktok.com, proxy`
  - `host-suffix, tiktokv.com, proxy`
  - `host-suffix, tiktokv.us, proxy`
  - `host-suffix, tiktokv.eu, proxy`
  - `host-suffix, tiktokw.eu, proxy`
  - `host-suffix, tiktokcdn.com, proxy`
  - `host-suffix, tiktokcdn-us.com, proxy`
  - `host-suffix, tiktokapis.com, proxy`
  - `host-suffix, musical.ly, proxy`
  - `host-suffix, byteoversea.com, proxy`
  - `host-suffix, ibytedtos.com, proxy`
  - `host-suffix, bytedance.com, proxy`
  - `host-suffix, tiktokbusiness.com, proxy`
  - `host-suffix, tiktokforbusiness.com, proxy`
  - `host-suffix, tiktokshop.com, proxy`
  - `host-suffix, tiktokglobalshop.com, proxy`

### bilibili-cn-direct.list

- 走法：直连 DIRECT
- 用途：哔哩哔哩中国大陆主站
- 规则数：11
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/bilibili-cn-direct.list`
- 全部规则：
  - `host-suffix, bilibili.com, direct`
  - `host-suffix, bilibili.cn, direct`
  - `host-suffix, biliapi.com, direct`
  - `host-suffix, biliapi.net, direct`
  - `host-suffix, bilivideo.com, direct`
  - `host-suffix, bilivideo.cn, direct`
  - `host-suffix, hdslb.com, direct`
  - `host-suffix, b23.tv, direct`
  - `host-suffix, acgvideo.com, direct`
  - `host-suffix, biliimg.com, direct`
  - `host-suffix, biligame.com, direct`

### bilibili-sea-proxy.list

- 走法：代理 PROXY（指派到东南亚节点）
- 用途：哔哩哔哩国际版 / Bstation（东南亚）
- 规则数：4
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/bilibili-sea-proxy.list`
- 全部规则：
  - `host-suffix, bilibili.tv, proxy`
  - `host-suffix, bstarstatic.com, proxy`
  - `host-suffix, bilibilicomics.com, proxy`
  - `host-suffix, intl.bilibili.com, proxy`

### bilibili-hmt-proxy.list

- 走法：代理 PROXY（指派到港澳台节点，与大陆集二选一）
- 用途：哔哩哔哩港澳台限定番剧
- 规则数：2
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/bilibili-hmt-proxy.list`
- 全部规则：
  - `host-suffix, bilibili.com, proxy`
  - `host-suffix, acgvideo.com, proxy`

### iqiyi-cn-direct.list

- 走法：直连 DIRECT
- 用途：爱奇艺中国大陆
- 规则数：7
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/iqiyi-cn-direct.list`
- 全部规则：
  - `host-suffix, iqiyi.com, direct`
  - `host-suffix, iqiyi.cn, direct`
  - `host-suffix, qiyi.com, direct`
  - `host-suffix, qiyi.cn, direct`
  - `host-suffix, iqiyipic.com, direct`
  - `host-suffix, ppstream.com, direct`
  - `host-suffix, pps.tv, direct`

### iq-intl-proxy.list

- 走法：代理 PROXY（指派到 iQ 服务地区节点）
- 用途：爱奇艺国际版 iQ.com
- 规则数：1
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/QuantumultX/iq-intl-proxy.list`
- 全部规则：
  - `host-suffix, iq.com, proxy`
