# Loon 分流规则（订阅版）

与 `../AnyWhere/` 是同一套逻辑规则集的 Loon 格式版本，内容保持同步：改规则时五个软件版本一起改。国内订阅可用加速前缀 `https://dl.motrix.cloud/` + 下面的 raw 地址。

## 怎么用

Loon 的远程规则文件本身**不带策略**，策略在配置的 `[Remote Rule]` 段订阅时指定。把下面这些行加进你的 Loon 配置 `[Remote Rule]` 段（`policy=` 后面换成你自己的策略组名）：

```
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/direct-lan.list, policy=DIRECT, tag=direct-lan, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/direct-personal.list, policy=DIRECT, tag=direct-personal, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/telegram-proxy.list, policy=PROXY, tag=telegram-proxy, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/direct-cn-majors.list, policy=DIRECT, tag=direct-cn-majors, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/proxy-cn-overseas.list, policy=PROXY, tag=proxy-cn-overseas, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/xiaomi.list, policy=DIRECT, tag=xiaomi, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/mijia.list, policy=DIRECT, tag=mijia, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/douyin-cn-direct.list, policy=DIRECT, tag=douyin-cn-direct, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/tiktok-proxy.list, policy=PROXY, tag=tiktok-proxy, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/bilibili.list, policy=哔哩哔哩, tag=bilibili, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/iqiyi-cn-direct.list, policy=DIRECT, tag=iqiyi-cn-direct, enabled=true
https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/iq-intl-proxy.list, policy=PROXY, tag=iq-intl-proxy, enabled=true
```

地区集（tiktok / bilibili / iq-intl）的 `policy=` 不要用通用 PROXY 组，换成对应地区的策略组，这正是它们单独成集的原因。
## 分国家 / 地区单独成集的说明

- **哔哩哔哩**不拆分，合并为一份：同一批域名靠换指派/换策略组换地区——DIRECT 是大陆版，香港/台湾节点看港澳台限定番，东南亚节点用 Bstation（`bilibili.tv`）。与 ClashMeta 里一个 BiliBili 规则集 + 📺 哔哩哔哩选择组（香港/台湾/DIRECT）的做法一致；其他软件里建议同样给它建一个可切换的策略组，订阅时指派到那个组。
- **TikTok / 抖音**拆成两份：抖音国内直连，TikTok 单独走代理。TikTok 按出口 IP 定地区，给 TikTok 集指派哪个地区的节点，它就是哪个地区。
- **爱奇艺**拆成两份：大陆 `iqiyi.com` 直连，国际版 `iq.com` 单独走代理。
- **小米 / 米家**：小米系单独成集；米家（Mi Home）再单独一份，域名更具体，两份都是直连。米家账号绑定地区服务器（默认大陆），地区改境外时把米家集换指派到对应地区节点。

## 每一份规则的声明

规则为 Loon 远程规则格式：`DOMAIN-SUFFIX` / `DOMAIN-KEYWORD` / `IP-CIDR`（`,no-resolve`）/ `IP-CIDR6`，文件内不带策略。

### direct-lan.list

- 走法：直连 DIRECT
- 用途：局域网 / 私有网段
- 规则数：13
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/direct-lan.list`
- 全部规则：
  - `DOMAIN-SUFFIX,localhost`
  - `DOMAIN-SUFFIX,local`
  - `DOMAIN-SUFFIX,home.arpa`
  - `DOMAIN-SUFFIX,lan`
  - `IP-CIDR,10.0.0.0/8,no-resolve`
  - `IP-CIDR,172.16.0.0/12,no-resolve`
  - `IP-CIDR,192.168.0.0/16,no-resolve`
  - `IP-CIDR,100.64.0.0/10,no-resolve`
  - `IP-CIDR,169.254.0.0/16,no-resolve`
  - `IP-CIDR,127.0.0.0/8,no-resolve`
  - `IP-CIDR6,::1/128,no-resolve`
  - `IP-CIDR6,fc00::/7,no-resolve`
  - `IP-CIDR6,fe80::/10,no-resolve`

### direct-personal.list

- 走法：直连 DIRECT
- 用途：Seven 个人直连域名（自有服务 / Emby 线路等，从现有直连集迁移）
- 规则数：16
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/direct-personal.list`
- 全部规则：
  - `DOMAIN-SUFFIX,7star.eu.cc`
  - `DOMAIN-SUFFIX,taoiptv.com`
  - `DOMAIN-SUFFIX,challenges.cloudflare.com`
  - `DOMAIN-SUFFIX,dx1.vemby01.de`
  - `DOMAIN-SUFFIX,emby.bbong9.cn`
  - `DOMAIN-SUFFIX,www.yuntv.de`
  - `DOMAIN-SUFFIX,tg.843003.xyz`
  - `DOMAIN-SUFFIX,apple.com`
  - `DOMAIN-SUFFIX,emos.xzy.qzz.io`
  - `DOMAIN-SUFFIX,emby.930407.xyz`
  - `DOMAIN-SUFFIX,emby.taotu.ink`
  - `DOMAIN-SUFFIX,saodu6.top`
  - `DOMAIN-SUFFIX,ct.emby-rp.ccwu.cc`
  - `DOMAIN-SUFFIX,frp-sea.com`
  - `DOMAIN-SUFFIX,dsh.930407.xyz`
  - `DOMAIN-SUFFIX,fd.808.1.cd`

### telegram-proxy.list

- 走法：代理 PROXY（指派到 Telegram 策略组/节点）
- 用途：Telegram 单独成集，含自加规则 ghostpixel.win、glegram.site、194.221.250.0/24
- 规则数：24
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/telegram-proxy.list`
- 全部规则：
  - `DOMAIN-SUFFIX,telegram.org`
  - `DOMAIN-SUFFIX,telegram.me`
  - `DOMAIN-SUFFIX,t.me`
  - `DOMAIN-SUFFIX,telesco.pe`
  - `DOMAIN-SUFFIX,telegra.ph`
  - `DOMAIN-SUFFIX,telegram.dog`
  - `DOMAIN-SUFFIX,graph.org`
  - `IP-CIDR,91.105.192.0/23,no-resolve`
  - `IP-CIDR,91.108.4.0/22,no-resolve`
  - `IP-CIDR,91.108.8.0/22,no-resolve`
  - `IP-CIDR,91.108.12.0/22,no-resolve`
  - `IP-CIDR,91.108.16.0/22,no-resolve`
  - `IP-CIDR,91.108.20.0/22,no-resolve`
  - `IP-CIDR,91.108.56.0/22,no-resolve`
  - `IP-CIDR,95.161.64.0/20,no-resolve`
  - `IP-CIDR,149.154.160.0/20,no-resolve`
  - `IP-CIDR,185.76.151.0/24,no-resolve`
  - `IP-CIDR6,2001:b28:f23c::/47,no-resolve`
  - `IP-CIDR6,2001:b28:f23d::/48,no-resolve`
  - `IP-CIDR6,2001:b28:f23f::/48,no-resolve`
  - `IP-CIDR6,2001:67c:4e8::/48,no-resolve`
  - `DOMAIN-SUFFIX,ghostpixel.win`
  - `DOMAIN-SUFFIX,glegram.site`
  - `IP-CIDR,194.221.250.0/24,no-resolve`

### direct-cn-majors.list

- 走法：直连 DIRECT
- 用途：国内大厂国内业务合集（已剔除单独成集的哔哩哔哩、抖音、爱奇艺、小米、米家）
- 规则数：209
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/direct-cn-majors.list`
- 全部规则：
  - `DOMAIN-SUFFIX,qq.com`
  - `DOMAIN-SUFFIX,qq.com.cn`
  - `DOMAIN-SUFFIX,tencent.com`
  - `DOMAIN-SUFFIX,tencent.cn`
  - `DOMAIN-SUFFIX,tencent.com.cn`
  - `DOMAIN-SUFFIX,tencent-cloud.com`
  - `DOMAIN-SUFFIX,gtimg.com`
  - `DOMAIN-SUFFIX,gtimg.cn`
  - `DOMAIN-SUFFIX,gtimg.com.cn`
  - `DOMAIN-SUFFIX,qpic.cn`
  - `DOMAIN-SUFFIX,qlogo.cn`
  - `DOMAIN-SUFFIX,idqqimg.com`
  - `DOMAIN-SUFFIX,myqcloud.com`
  - `DOMAIN-SUFFIX,qcloud.com`
  - `DOMAIN-SUFFIX,qcloudimg.com`
  - `DOMAIN-SUFFIX,qcloudcdn.com`
  - `DOMAIN-SUFFIX,cloudbase.cn`
  - `DOMAIN-SUFFIX,cloudbase.net`
  - `DOMAIN-SUFFIX,tcloudbase.com`
  - `DOMAIN-SUFFIX,tcloudbase.net`
  - `DOMAIN-SUFFIX,dnspod.cn`
  - `DOMAIN-SUFFIX,dnspod.com`
  - `DOMAIN-SUFFIX,dns.pub`
  - `DOMAIN-SUFFIX,foxmail.com`
  - `DOMAIN-SUFFIX,qqmail.com`
  - `DOMAIN-SUFFIX,wechat.com`
  - `DOMAIN-SUFFIX,weixin.com`
  - `DOMAIN-SUFFIX,servicewechat.com`
  - `DOMAIN-SUFFIX,tenpay.com`
  - `DOMAIN-SUFFIX,wechatpay.com`
  - `DOMAIN-SUFFIX,wechatpay.cn`
  - `DOMAIN-SUFFIX,weiyun.com`
  - `DOMAIN-SUFFIX,myapp.com`
  - `DOMAIN-SUFFIX,yingyongbao.com`
  - `DOMAIN-SUFFIX,sogou.com`
  - `DOMAIN-SUFFIX,huya.com`
  - `DOMAIN-SUFFIX,douyu.com`
  - `DOMAIN-SUFFIX,douyu.tv`
  - `DOMAIN-SUFFIX,qidian.com`
  - `DOMAIN-SUFFIX,qidian.cn`
  - `DOMAIN-SUFFIX,yuewen.com`
  - `DOMAIN-SUFFIX,kugou.com`
  - `DOMAIN-SUFFIX,kuwo.cn`
  - `DOMAIN-SUFFIX,taobao.com`
  - `DOMAIN-SUFFIX,tmall.com`
  - `DOMAIN-SUFFIX,tmall.cn`
  - `DOMAIN-SUFFIX,1688.com`
  - `DOMAIN-SUFFIX,aliyun.com`
  - `DOMAIN-SUFFIX,aliyuncs.com`
  - `DOMAIN-SUFFIX,alikunlun.com`
  - `DOMAIN-SUFFIX,alicdn.com`
  - `DOMAIN-SUFFIX,taobaocdn.com`
  - `DOMAIN-SUFFIX,mmstat.com`
  - `DOMAIN-SUFFIX,tanx.com`
  - `DOMAIN-SUFFIX,alimama.com`
  - `DOMAIN-SUFFIX,alipay.com`
  - `DOMAIN-SUFFIX,alipay.cn`
  - `DOMAIN-SUFFIX,antfin.com`
  - `DOMAIN-SUFFIX,zhifubao.com`
  - `DOMAIN-SUFFIX,amap.com`
  - `DOMAIN-SUFFIX,autonavi.com`
  - `DOMAIN-SUFFIX,ele.me`
  - `DOMAIN-SUFFIX,eleme.cn`
  - `DOMAIN-SUFFIX,youku.com`
  - `DOMAIN-SUFFIX,youku.cn`
  - `DOMAIN-SUFFIX,tudou.com`
  - `DOMAIN-SUFFIX,dingtalk.com`
  - `DOMAIN-SUFFIX,cainiao.com`
  - `DOMAIN-SUFFIX,xiami.com`
  - `DOMAIN-SUFFIX,xiami.net`
  - `DOMAIN-SUFFIX,uc.cn`
  - `DOMAIN-SUFFIX,quark.cn`
  - `DOMAIN-SUFFIX,qianwen.com`
  - `DOMAIN-SUFFIX,aliyundrive.com`
  - `DOMAIN-SUFFIX,alipan.com`
  - `DOMAIN-SUFFIX,goofish.com`
  - `DOMAIN-SUFFIX,idlefish.com`
  - `DOMAIN-SUFFIX,damai.cn`
  - `DOMAIN-SUFFIX,taopiaopiao.com`
  - `DOMAIN-SUFFIX,fliggy.com`
  - `DOMAIN-SUFFIX,umeng.com`
  - `DOMAIN-SUFFIX,umengcloud.com`
  - `DOMAIN-SUFFIX,toutiao.com`
  - `DOMAIN-SUFFIX,toutiaocdn.com`
  - `DOMAIN-SUFFIX,jinritoutiao.com`
  - `DOMAIN-SUFFIX,snssdk.com`
  - `DOMAIN-SUFFIX,pstatp.com`
  - `DOMAIN-SUFFIX,byteimg.com`
  - `DOMAIN-SUFFIX,bytecdn.cn`
  - `DOMAIN-SUFFIX,feishu.cn`
  - `DOMAIN-SUFFIX,volcengine.com`
  - `DOMAIN-SUFFIX,volcengine.cn`
  - `DOMAIN-SUFFIX,volces.com`
  - `DOMAIN-SUFFIX,jianying.com`
  - `DOMAIN-SUFFIX,jianying.cn`
  - `DOMAIN-SUFFIX,coze.cn`
  - `DOMAIN-SUFFIX,doubao.com`
  - `DOMAIN-SUFFIX,ixigua.com`
  - `DOMAIN-SUFFIX,xigua.com`
  - `DOMAIN-SUFFIX,fanqienovel.com`
  - `DOMAIN-SUFFIX,dongchedi.com`
  - `DOMAIN-SUFFIX,huoshan.com`
  - `DOMAIN-SUFFIX,baidu.com`
  - `DOMAIN-SUFFIX,baidu.cn`
  - `DOMAIN-SUFFIX,bdstatic.com`
  - `DOMAIN-SUFFIX,bdimg.com`
  - `DOMAIN-SUFFIX,bcebos.com`
  - `DOMAIN-SUFFIX,baidubce.com`
  - `DOMAIN-SUFFIX,baidupcs.com`
  - `DOMAIN-SUFFIX,baiducontent.com`
  - `DOMAIN-SUFFIX,duxiaoman.com`
  - `DOMAIN-SUFFIX,baifubao.com`
  - `DOMAIN-SUFFIX,haokan.com`
  - `DOMAIN-SUFFIX,163.com`
  - `DOMAIN-SUFFIX,126.com`
  - `DOMAIN-SUFFIX,126.net`
  - `DOMAIN-SUFFIX,127.net`
  - `DOMAIN-SUFFIX,netease.com`
  - `DOMAIN-SUFFIX,netease.cn`
  - `DOMAIN-SUFFIX,163yun.com`
  - `DOMAIN-SUFFIX,youdao.com`
  - `DOMAIN-SUFFIX,youdao.cn`
  - `DOMAIN-SUFFIX,ydstatic.com`
  - `DOMAIN-SUFFIX,lofter.com`
  - `DOMAIN-SUFFIX,kaola.com`
  - `DOMAIN-SUFFIX,yanxuan.com`
  - `DOMAIN-SUFFIX,jd.com`
  - `DOMAIN-SUFFIX,jd.cn`
  - `DOMAIN-SUFFIX,jingdong.com`
  - `DOMAIN-SUFFIX,jdcloud.com`
  - `DOMAIN-SUFFIX,360buy.com`
  - `DOMAIN-SUFFIX,360buyimg.com`
  - `DOMAIN-SUFFIX,jdcdn.com`
  - `DOMAIN-SUFFIX,jdpay.com`
  - `DOMAIN-SUFFIX,jdh.com`
  - `DOMAIN-SUFFIX,daojia.com`
  - `DOMAIN-SUFFIX,meituan.com`
  - `DOMAIN-SUFFIX,meituan.net`
  - `DOMAIN-SUFFIX,dianping.com`
  - `DOMAIN-SUFFIX,maoyan.com`
  - `DOMAIN-SUFFIX,sankuai.com`
  - `DOMAIN-SUFFIX,dpfile.com`
  - `DOMAIN-SUFFIX,pinduoduo.com`
  - `DOMAIN-SUFFIX,pinduoduo.cn`
  - `DOMAIN-SUFFIX,yangkeduo.com`
  - `DOMAIN-SUFFIX,pddpic.com`
  - `DOMAIN-SUFFIX,xunmeng.com`
  - `DOMAIN-SUFFIX,kuaishou.com`
  - `DOMAIN-SUFFIX,kuaishou.cn`
  - `DOMAIN-SUFFIX,gifshow.com`
  - `DOMAIN-SUFFIX,kwai.cn`
  - `DOMAIN-SUFFIX,yximgs.com`
  - `DOMAIN-SUFFIX,ksapisrv.com`
  - `DOMAIN-SUFFIX,acfun.cn`
  - `DOMAIN-SUFFIX,xiaohongshu.com`
  - `DOMAIN-SUFFIX,xiaohongshu.cn`
  - `DOMAIN-SUFFIX,xhscdn.com`
  - `DOMAIN-SUFFIX,xhslink.com`
  - `DOMAIN-SUFFIX,zhihu.com`
  - `DOMAIN-SUFFIX,zhimg.com`
  - `DOMAIN-SUFFIX,douban.com`
  - `DOMAIN-SUFFIX,doubanio.com`
  - `DOMAIN-SUFFIX,weibo.com`
  - `DOMAIN-SUFFIX,weibo.cn`
  - `DOMAIN-SUFFIX,weibocdn.com`
  - `DOMAIN-SUFFIX,sina.com.cn`
  - `DOMAIN-SUFFIX,sina.cn`
  - `DOMAIN-SUFFIX,sinaimg.cn`
  - `DOMAIN-SUFFIX,sinapic.cn`
  - `DOMAIN-SUFFIX,didichuxing.com`
  - `DOMAIN-SUFFIX,xiaojukeji.com`
  - `DOMAIN-SUFFIX,diditaxi.com.cn`
  - `DOMAIN-SUFFIX,ctrip.com`
  - `DOMAIN-SUFFIX,ctrip.cn`
  - `DOMAIN-SUFFIX,qunar.com`
  - `DOMAIN-SUFFIX,qunar.cn`
  - `DOMAIN-SUFFIX,c-ctrip.com`
  - `DOMAIN-SUFFIX,360.cn`
  - `DOMAIN-SUFFIX,360.com`
  - `DOMAIN-SUFFIX,qihoo.com`
  - `DOMAIN-SUFFIX,qhimg.com`
  - `DOMAIN-SUFFIX,qhres.com`
  - `DOMAIN-SUFFIX,so.com`
  - `DOMAIN-SUFFIX,sohu.com`
  - `DOMAIN-SUFFIX,17173.com`
  - `DOMAIN-SUFFIX,xunlei.com`
  - `DOMAIN-SUFFIX,sandai.net`
  - `DOMAIN-SUFFIX,wps.cn`
  - `DOMAIN-SUFFIX,kdocs.cn`
  - `DOMAIN-SUFFIX,kingsoft.com`
  - `DOMAIN-SUFFIX,mihoyo.com`
  - `DOMAIN-SUFFIX,yuanshen.com`
  - `DOMAIN-SUFFIX,bh3.com`
  - `DOMAIN-SUFFIX,huawei.com`
  - `DOMAIN-SUFFIX,huaweicloud.com`
  - `DOMAIN-SUFFIX,myhuaweicloud.com`
  - `DOMAIN-SUFFIX,vmall.com`
  - `DOMAIN-SUFFIX,honor.com`
  - `DOMAIN-SUFFIX,honor.cn`
  - `DOMAIN-SUFFIX,oppo.com`
  - `DOMAIN-SUFFIX,oppo.cn`
  - `DOMAIN-SUFFIX,vivo.com`
  - `DOMAIN-SUFFIX,vivo.com.cn`
  - `DOMAIN-SUFFIX,sf-express.com`
  - `DOMAIN-SUFFIX,sf-express.cn`
  - `DOMAIN-SUFFIX,zto.cn`
  - `DOMAIN-SUFFIX,sto.cn`
  - `DOMAIN-SUFFIX,deppon.com`
  - `DOMAIN-SUFFIX,jtexpress.cn`

### proxy-cn-overseas.list

- 走法：代理 PROXY
- 用途：国内大厂境外业务合集（已剔除单独成集的 TikTok、爱奇艺国际版）
- 规则数：64
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/proxy-cn-overseas.list`
- 全部规则：
  - `DOMAIN-SUFFIX,larksuite.com`
  - `DOMAIN-SUFFIX,capcut.com`
  - `DOMAIN-SUFFIX,dreamina.com`
  - `DOMAIN-SUFFIX,coze.com`
  - `DOMAIN-SUFFIX,lemon8.com`
  - `DOMAIN-SUFFIX,picoxr.com`
  - `DOMAIN-SUFFIX,pico-interactive.com`
  - `DOMAIN-SUFFIX,moonton.com`
  - `DOMAIN-SUFFIX,mobilelegends.com`
  - `DOMAIN-SUFFIX,aliexpress.com`
  - `DOMAIN-SUFFIX,aliexpress.ru`
  - `DOMAIN-SUFFIX,alibaba.com`
  - `DOMAIN-SUFFIX,alibabacloud.com`
  - `DOMAIN-SUFFIX,lazada.com`
  - `DOMAIN-SUFFIX,lazada.sg`
  - `DOMAIN-SUFFIX,lazada.vn`
  - `DOMAIN-SUFFIX,lazada.co.th`
  - `DOMAIN-SUFFIX,lazada.com.my`
  - `DOMAIN-SUFFIX,lazada.co.id`
  - `DOMAIN-SUFFIX,lazada.com.ph`
  - `DOMAIN-SUFFIX,daraz.com`
  - `DOMAIN-SUFFIX,daraz.pk`
  - `DOMAIN-SUFFIX,daraz.com.bd`
  - `DOMAIN-SUFFIX,daraz.lk`
  - `DOMAIN-SUFFIX,daraz.com.np`
  - `DOMAIN-SUFFIX,trendyol.com`
  - `DOMAIN-SUFFIX,alipayplus.com`
  - `DOMAIN-SUFFIX,worldfirst.com`
  - `DOMAIN-SUFFIX,antom.com`
  - `DOMAIN-SUFFIX,ucweb.com`
  - `DOMAIN-SUFFIX,tencentcloud.com`
  - `DOMAIN-SUFFIX,levelinfinite.com`
  - `DOMAIN-SUFFIX,riotgames.com`
  - `DOMAIN-SUFFIX,leagueoflegends.com`
  - `DOMAIN-SUFFIX,valorant.com`
  - `DOMAIN-SUFFIX,playvalorant.com`
  - `DOMAIN-SUFFIX,supercell.com`
  - `DOMAIN-SUFFIX,miniclip.com`
  - `DOMAIN-SUFFIX,wetv.vip`
  - `DOMAIN-SUFFIX,iflix.com`
  - `DOMAIN-SUFFIX,joox.com`
  - `DOMAIN-SUFFIX,pubgmobile.com`
  - `DOMAIN-SUFFIX,english.ctrip.com`
  - `DOMAIN-SUFFIX,temu.com`
  - `DOMAIN-SUFFIX,joybuy.com`
  - `DOMAIN-SUFFIX,joybuy.de`
  - `DOMAIN-SUFFIX,joybuy.es`
  - `DOMAIN-SUFFIX,joybuy.co.uk`
  - `DOMAIN-SUFFIX,jd.ru`
  - `DOMAIN-SUFFIX,keeta.com`
  - `DOMAIN-SUFFIX,kwai.com`
  - `DOMAIN-SUFFIX,snackvideo.com`
  - `DOMAIN-SUFFIX,didiglobal.com`
  - `DOMAIN-SUFFIX,99app.com`
  - `DOMAIN-SUFFIX,trip.com`
  - `DOMAIN-SUFFIX,skyscanner.com`
  - `DOMAIN-SUFFIX,skyscanner.net`
  - `DOMAIN-SUFFIX,hao123.com`
  - `DOMAIN-SUFFIX,neteasegames.com`
  - `DOMAIN-SUFFIX,hoyoverse.com`
  - `DOMAIN-SUFFIX,hoyolab.com`
  - `DOMAIN-SUFFIX,po.co`
  - `DOMAIN-SUFFIX,shein.com`
  - `DOMAIN-SUFFIX,sheingroup.com`

### xiaomi.list

- 走法：直连 DIRECT
- 用途：小米系：手机/MIUI/小米支付/有品（mi.com、xiaomi.com 国内外共用，整体直连）
- 规则数：12
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/xiaomi.list`
- 全部规则：
  - `DOMAIN-SUFFIX,xiaomi.com`
  - `DOMAIN-SUFFIX,xiaomi.cn`
  - `DOMAIN-SUFFIX,mi.com`
  - `DOMAIN-SUFFIX,mi.cn`
  - `DOMAIN-SUFFIX,miui.com`
  - `DOMAIN-SUFFIX,xiaomi.net`
  - `DOMAIN-SUFFIX,xiaomiyoupin.com`
  - `DOMAIN-SUFFIX,duokan.com`
  - `DOMAIN-SUFFIX,mi-img.com`
  - `DOMAIN-SUFFIX,mi-idc.com`
  - `DOMAIN-SUFFIX,appmifile.com`
  - `DOMAIN-SUFFIX,mipay.com`

### mijia.list

- 走法：直连 DIRECT
- 用途：米家 / Mi Home 智能家居（账号地区改境外时换指派到对应地区节点）
- 规则数：5
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/mijia.list`
- 全部规则：
  - `DOMAIN-SUFFIX,mijia.com`
  - `DOMAIN-SUFFIX,mijia.tech`
  - `DOMAIN-SUFFIX,iot.mi.com`
  - `DOMAIN-SUFFIX,home.mi.com`
  - `DOMAIN-SUFFIX,api.io.mi.com`

### douyin-cn-direct.list

- 走法：直连 DIRECT
- 用途：抖音国内版
- 规则数：6
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/douyin-cn-direct.list`
- 全部规则：
  - `DOMAIN-SUFFIX,douyin.com`
  - `DOMAIN-SUFFIX,douyincdn.com`
  - `DOMAIN-SUFFIX,douyinpic.com`
  - `DOMAIN-SUFFIX,douyinstatic.com`
  - `DOMAIN-SUFFIX,amemv.com`
  - `DOMAIN-SUFFIX,iesdouyin.com`

### tiktok-proxy.list

- 走法：代理 PROXY（指派到目标地区节点）
- 用途：TikTok 全部地区，节点即地区
- 规则数：16
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/tiktok-proxy.list`
- 全部规则：
  - `DOMAIN-SUFFIX,tiktok.com`
  - `DOMAIN-SUFFIX,tiktokv.com`
  - `DOMAIN-SUFFIX,tiktokv.us`
  - `DOMAIN-SUFFIX,tiktokv.eu`
  - `DOMAIN-SUFFIX,tiktokw.eu`
  - `DOMAIN-SUFFIX,tiktokcdn.com`
  - `DOMAIN-SUFFIX,tiktokcdn-us.com`
  - `DOMAIN-SUFFIX,tiktokapis.com`
  - `DOMAIN-SUFFIX,musical.ly`
  - `DOMAIN-SUFFIX,byteoversea.com`
  - `DOMAIN-SUFFIX,ibytedtos.com`
  - `DOMAIN-SUFFIX,bytedance.com`
  - `DOMAIN-SUFFIX,tiktokbusiness.com`
  - `DOMAIN-SUFFIX,tiktokforbusiness.com`
  - `DOMAIN-SUFFIX,tiktokshop.com`
  - `DOMAIN-SUFFIX,tiktokglobalshop.com`

### bilibili.list

- 走法：可切换（指派 DIRECT 或地区节点）
- 用途：哔哩哔哩全域合并集，换指派即换地区：DIRECT=大陆，港/台节点=港澳台番，东南亚节点=Bstation
- 规则数：72
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/bilibili.list`
- 全部规则：
  - `DOMAIN-SUFFIX,bilibili.com`
  - `DOMAIN-SUFFIX,bilibili.cn`
  - `DOMAIN-SUFFIX,bilibili.cc`
  - `DOMAIN-SUFFIX,bilibili.co`
  - `DOMAIN-SUFFIX,bilibili.net`
  - `DOMAIN-SUFFIX,bilibili.tv`
  - `DOMAIN-SUFFIX,biliapi.com`
  - `DOMAIN-SUFFIX,biliapi.net`
  - `DOMAIN-SUFFIX,bilivideo.com`
  - `DOMAIN-SUFFIX,bilivideo.cn`
  - `DOMAIN-SUFFIX,bilivideo.net`
  - `DOMAIN-SUFFIX,hdslb.com`
  - `DOMAIN-SUFFIX,hdslb.net`
  - `DOMAIN-SUFFIX,hdslb.org`
  - `DOMAIN-SUFFIX,b23.tv`
  - `DOMAIN-SUFFIX,acgvideo.com`
  - `DOMAIN-SUFFIX,acg.tv`
  - `DOMAIN-SUFFIX,biliimg.com`
  - `DOMAIN-SUFFIX,biligame.com`
  - `DOMAIN-SUFFIX,biligame.cn`
  - `DOMAIN-SUFFIX,biligame.co`
  - `DOMAIN-SUFFIX,biligame.net`
  - `DOMAIN-SUFFIX,bilibiligame.cn`
  - `DOMAIN-SUFFIX,bilibiligame.co`
  - `DOMAIN-SUFFIX,bilibiligame.net`
  - `DOMAIN-SUFFIX,bilibilipay.cn`
  - `DOMAIN-SUFFIX,bilibilipay.com`
  - `DOMAIN-SUFFIX,bilicdn1.com`
  - `DOMAIN-SUFFIX,bilicdn2.com`
  - `DOMAIN-SUFFIX,bilicdn3.com`
  - `DOMAIN-SUFFIX,bilicdn4.com`
  - `DOMAIN-SUFFIX,bilicdn5.com`
  - `DOMAIN-SUFFIX,bilicomics.com`
  - `DOMAIN-SUFFIX,bilibilicomics.com`
  - `DOMAIN-SUFFIX,biligo.com`
  - `DOMAIN-SUFFIX,biliintl.co`
  - `DOMAIN-SUFFIX,biliintl.com`
  - `DOMAIN-SUFFIX,biliplus.com`
  - `DOMAIN-SUFFIX,bili22.cn`
  - `DOMAIN-SUFFIX,bili2233.cn`
  - `DOMAIN-SUFFIX,bili23.cn`
  - `DOMAIN-SUFFIX,bili33.cn`
  - `DOMAIN-SUFFIX,bstarstatic.com`
  - `DOMAIN-SUFFIX,p-bstarstatic.akamaized.net`
  - `DOMAIN-SUFFIX,upos-bstar-mirrorakam.akamaized.net`
  - `DOMAIN-SUFFIX,upos-bstar1-mirrorakam.akamaized.net`
  - `DOMAIN-SUFFIX,upos-hz-mirrorakam.akamaized.net`
  - `DOMAIN-SUFFIX,animetamashi.cn`
  - `DOMAIN-SUFFIX,animetamashi.com`
  - `DOMAIN-SUFFIX,anitama.cn`
  - `DOMAIN-SUFFIX,anitama.net`
  - `DOMAIN-SUFFIX,baka.im`
  - `DOMAIN-SUFFIX,bigfun.cn`
  - `DOMAIN-SUFFIX,bigfunapp.cn`
  - `DOMAIN-SUFFIX,corari.com`
  - `DOMAIN-SUFFIX,dreamcast.hk`
  - `DOMAIN-SUFFIX,dyhgames.com`
  - `DOMAIN-SUFFIX,im9.com`
  - `DOMAIN-SUFFIX,maoercdn.com`
  - `DOMAIN-SUFFIX,mcbbs.net`
  - `DOMAIN-SUFFIX,mincdn.com`
  - `DOMAIN-SUFFIX,sharejoytech.com`
  - `DOMAIN-SUFFIX,smtcdns.net`
  - `DOMAIN-SUFFIX,yo9.com`
  - `IP-CIDR,106.75.74.76/32,no-resolve`
  - `IP-CIDR,111.206.25.147/32,no-resolve`
  - `IP-CIDR,119.3.238.64/32,no-resolve`
  - `IP-CIDR,120.92.108.182/32,no-resolve`
  - `IP-CIDR,120.92.113.99/32,no-resolve`
  - `IP-CIDR,120.92.153.217/32,no-resolve`
  - `IP-CIDR,134.175.207.130/32,no-resolve`
  - `IP-CIDR,203.107.1.0/24,no-resolve`

### iqiyi-cn-direct.list

- 走法：直连 DIRECT
- 用途：爱奇艺中国大陆
- 规则数：7
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/iqiyi-cn-direct.list`
- 全部规则：
  - `DOMAIN-SUFFIX,iqiyi.com`
  - `DOMAIN-SUFFIX,iqiyi.cn`
  - `DOMAIN-SUFFIX,qiyi.com`
  - `DOMAIN-SUFFIX,qiyi.cn`
  - `DOMAIN-SUFFIX,iqiyipic.com`
  - `DOMAIN-SUFFIX,ppstream.com`
  - `DOMAIN-SUFFIX,pps.tv`

### iq-intl-proxy.list

- 走法：代理 PROXY（指派到 iQ 服务地区节点）
- 用途：爱奇艺国际版 iQ.com
- 规则数：1
- 订阅地址：`https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/Rules/Loon/iq-intl-proxy.list`
- 全部规则：
  - `DOMAIN-SUFFIX,iq.com`
