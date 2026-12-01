# 证件集邮册

<img src="assets/branding/app-icon.png" alt="证件集邮册应用图标" width="112">

证件集邮册是一个 Flutter 离线图鉴和私人票夹。可以查证件用途、申请材料和办理流程，把想办理的证件加入准备清单，取得后手动点亮。身份证、银行卡和票券可手动收纳到票夹，并为有期限的证件设置提醒。

[需求文档](需求文档.md) · [反馈问题或补充证件](https://github.com/duyingg/document_Album/issues)

## 已实现

- 底部导航依次为「票夹」「准备中」「点亮」，启动默认打开「准备中」。顶部标题依次为「票夹」「准备清单」「成就图鉴」。
- 内置 58 项证件、证书和考试。学籍在线验证报告、学历备案表、学位在线验证报告、国内学历认证报告及国（境）外学历学位认证书分别收录，详情说明各自的用途、材料和办理入口。
- 点亮页支持分类、点亮状态筛选和自建证书。搜索支持常见简称、全角字母数字和用空格或常见标点分隔的关键词。名称和简称命中优先，无结果时可一键清除筛选。
- 57 张公开图片覆盖全部 58 项内置条目。一级建造师职业资格证和注册证各自使用对应照面，养老护理员展示三级／高级工样例。详情可离线全屏放大、切换多张样图，图注标明样张、封面、证书局部及共用版式。
- 「点亮」以邮票网格展示成就，未点亮为灰色，手动点亮后显示分类配色。准备清单平铺显示证件及证书名称。
- 票夹以带票根的卡片展示手动添加的证件和票券。选定类型后，可分别筛选 30 天内到期（含当天）或已过期的证件。圆形加号默认固定在票夹右下角。
- 已点亮的证件和证书可从详情进入票夹添加页。表单预填名称和类型，用户保存后才会添加到票夹。
- 编辑证件或自建证书时，返回前会提示处理尚未保存的更改。
- 票夹详情和编辑页点开照片后，可在大图中切换前后照片、双指缩放或还原缩放。
- Android 从相册导入时按照片方向显示，在后台处理大图，最长边保留至 1800 像素。
- 到期提醒在证件保存后安排，并提示安排成功、所选时间已过或需要开启系统通知。
- 设置提供夜间模式、三套皮肤、左手模式和四档字体。左手模式将票夹加号和主页面设置按钮移至左侧。
- 私有记录使用 AES-256-GCM 加密保存，本机密钥由 Android Keystore 或 iOS Keychain 保护。
- 应用页面支持系统截屏。iOS 切到后台时遮挡窗口预览。Android 禁止系统备份，iOS 私有数据文件排除在备份之外。

点亮由用户手动完成。办理条件和材料以当期当地规定为准。

## 本地开发

- Flutter 3.47.0 / Dart 3.13.0
- Android 需要 Android SDK 和 JDK 21。项目使用 Android Gradle Plugin 9.0.1、Gradle 9.1.0、Kotlin 2.3.20。
- iOS 需要 macOS 和 Xcode，当前项目的最低部署版本为 iOS 15。

安装 Flutter 及目标平台的开发工具后，在项目根目录获取依赖并运行应用。

```sh
flutter pub get
flutter run
```

开发 Android 时可运行 `flutter build apk --debug` 生成调试 APK。打包 iOS 时，在 Xcode 中打开 `ios/Runner.xcworkspace`，为 `Runner` 配置自己的开发团队和签名，再在 macOS 上运行 `flutter build ipa`。签名材料和安装包在本地管理。

## 反馈与许可

欢迎通过 Issue 补充遗漏的证件或指出办事信息的错误。请提供证件名称、适用地区和公开的办事指南链接，避免附上个人证件照片、号码或其他隐私信息。

项目代码采用 [MIT 许可证](LICENSE)。图鉴中的第三方示例图片保留各自的来源和权利标注。

## 样图出处

- 学籍在线验证报告和学位在线验证报告从公开资格审核指南第 4、3 页分别截取。国内学历认证报告取自深圳市公开附件第 25 页。[验证报告样例](https://ygteachercom.oss-cn-hangzhou.aliyuncs.com/www/files/2025/04/29/ytjIhrLOk4kd2zade6EagguuKuKi1eIPdxHZcZpL.pdf) · [国内学历认证报告样例](https://www.sz.gov.cn/attachment/1/1765/1765668/13051010.pdf) · [学信网验证报告申请](https://www.chsi.com.cn/xlcx/rhsq.jsp) · [国内学历认证申请材料](https://www.chsi.com.cn/wssq/sqcl/gd.jsp)
- 一级建造师职业资格证书截取云浮市公共资源交易公开附件第 182 页的已隐去身份信息的内页。养老护理员使用公开的三级证书图，遮盖个人识别和查验信息。[一建资格证内页](https://jyzx.yunfu.gov.cn/api/stamperAddress/uploadedFiles/2024/09/20/86019b3d257a434883d0f53bfed035ed.pdf) · [养老护理员样例](https://www.cnjkw.net/index.php?a=show&c=index&catid=37&id=2801&m=content)
- 低压电工与焊接操作证补充了持其他主管部门有效证书时，可适用的免培训和考试安排。[职业技能证书互通互认通知](https://policy.mofcom.gov.cn/claw/clawContent.shtml?id=104536)
- 一级建造师注册证书采用住建部通知附件 2。执业药师注册证采用北京政务服务网的办事样本，已遮盖身份字段、执业单位及二维码。[住建部通知](https://source.nra.gov.cn/jglz/gcjg/fggz/202204/t20220405_292232.shtml) · [建造师电子证书式样](https://www.nra.gov.cn/jglz/gcjg/fggz/202204/P020220405826932878026.pdf) · [执业药师办事样本](https://banshi.beijing.gov.cn/pubtask/download/cb7455e8-0760-480c-a0ab-2e933ec559c4.jpg) · [执业药师注册管理办法](https://www.beijing.gov.cn/zhengce/zhengcefagui/202110/t20211014_2512335.html)
- 食品经营许可证采用北京政务服务网公开的副本样式。国（境）外学历学位认证书采用教育部留学服务中心公布的样本。[食品经营许可证样本](https://banshi.beijing.gov.cn/pubtask/download/c398b0c8-a895-46cf-bf79-bf56860987f0.jpg) · [食品经营许可和备案管理办法](https://www.samr.gov.cn/zw/zfxxgk/fdzdgknr/fgs/art/2023/art_91a91c26ae464a2f898952d5b84f62c6.html) · [留服认证指南和样本](https://zwfw.cscse.edu.cn/zwfw/lxfwzxwsfwdt2020/xlxwrz32/qtxx/2026042823585825550/index.html)
- 信用卡、助理社会工作师与保育师使用各自的卡面或证书样本，身份字段及校验码已按图遮盖。[中国银行](https://www.bankofchina.com/bcservice/bc1/201011/t20101118_1207841.html) · [维基共享资源](https://commons.wikimedia.org/wiki/File:%E7%A4%BE%E4%BC%9A%E5%B7%A5%E4%BD%9C%E8%80%85%E8%81%8C%E4%B8%9A%E8%B5%84%E6%A0%BC%E8%AF%81%EF%BC%88%E5%8A%A9%E7%90%86%EF%BC%89.png) · [广东科技学院职业技能鉴定所](https://www.gdust.edu.cn/jds/bmgk/zsyb/)
- 低压电工与焊接操作证的考试材料、有效期及换证信息按 2026 年 6 月 1 日施行的规定整理。[应急管理部令第 19 号](https://www.beijing.gov.cn/zhengce/zhengcefagui/qtwj/202606/t20260603_4683923.html)

- 居民身份证人像面为标有 SAMPLE 的公开样张，维基共享资源标注 CC0。[原图说明](https://commons.wikimedia.org/wiki/File:The_People%27s_Republic_of_China_resident_identity_card_(SAMPLE)_front.png)
- 居民身份证国徽面采用 CC0 照片，遮盖签发机关和日期。港澳台居民居住证采用深圳市公开附件第 22 页的港澳、台湾照面式样。[身份证国徽面](https://commons.wikimedia.org/wiki/File:Front_side_of_Resident_Identity_Card_of_the_People%27s_Republic_of_China.jpg) · [深圳市公开附件](https://www.sz.gov.cn/attachment/1/1765/1765668/13051010.pdf) · [港澳台居民居住证申领发放办法](https://www.hmo.gov.cn/2026/08/21/ARTIgyTnQVriO5vg6DT2lZMi260821.shtml)
- 电子驾驶证采用公安部交管局公布的正、副页，遮盖姓名、人像、号码、住址和校验码。电子行驶证采用武汉市政府转载的照面示例，遮盖车辆识别信息和校验码。[公安部交管局指南](https://app.www.gov.cn/govdata/gov/202109/01/475394/article.html) · [电子行驶证图例](https://www.wuhan.gov.cn/zwgk/tzgg/202412/t20241202_2492061.shtml) · [北京交管申领指南](https://jtgl.beijing.gov.cn/jgj/qaknowledge/325750668/325750674/325731091/744114648/index.html)
- 电子社保卡截取上海市政府门户办事指南卡面。营业执照采用云南省市场监管部门公布的 2019 年横版式样，实际照面按现行登记规范。[电子社保卡指南](https://www.shanghai.gov.cn/xbhygq/20240624/7a682d635b8240868a17ada85d434f53.html) · [营业执照样式](https://www.yjx.gov.cn/yjxzfxxgk/yjxscjdgljtzgg/20190221/1018164.html) · [市场主体登记管理条例](https://app.www.gov.cn/govdata/gov/202108/24/475109/article.html)
- 退役军人优待证截取威海市退役军人事务局附件第 4 页的正面样式。电子无偿献血证展示上海随申办的照面样例和全国版查看入口。[优待证样式](https://www.weihai.gov.cn/attach/0/5016c84dc4b74b46ad4b3abdf4580709.pdf) · [优待证管理办法](https://www.mva.gov.cn/gongkai/zfxxgkpt/zhengce/gfxwj/202209/t20220902_65209.html) · [上海照面示例](https://www.shblood.org.cn/news/comprehensive/3337.html) · [全国版使用指南](https://test.csbt.org.cn/plus/view.php?aid=118847)
- 学历备案表采用上海中医药大学公开样例，遮盖身份及核验信息。学信网提供三类独立报告，应按材料要求区分学历、学籍和学位。[公开样例](https://yjsy.shutcm.edu.cn/_upload/article/files/67/90/f4f107c34190b364d7cd32867abf/abacc847-3b83-409e-9a6b-6a403590564a.pdf) · [学信网报告申请](https://www.chsi.com.cn/xlcx/rhsq.jsp)
- 中国普通电子护照只展示封面，文件页标注中国大陆公有领域。[原图说明](https://commons.wikimedia.org/wiki/File:%E4%B8%AD%E5%8D%8E%E4%BA%BA%E6%B0%91%E5%85%B1%E5%92%8C%E5%9B%BD%E6%8A%A4%E7%85%A7.jpg)
- 银行卡为 AlexJ、Andreasl01 和 VulcanSphere 的通用示意图，作者已发布至公有领域。[原图说明](https://commons.wikimedia.org/wiki/File:CCardFront.svg)
- 四级、六级成绩报告单取自教育考试院发布的 2016 年版考试大纲，分别为书内第 207 页和 209 页的空白纸质样张。[考试大纲](https://cet.neea.edu.cn/res/Home/1704/55b02330ac17274664f06d9d3db8249d.pdf)
- 社会保障卡为广州发布的第三代社保卡卡面。[广州市人社局](https://rsj.gz.gov.cn/ywzt/shbz/gzdt/content/post_6545644.html)
- 往来港澳、往来台湾通行证采用主管部门发布的证件样本。[港澳通行证样式](https://www.nia.gov.cn/n741445/n741629/c763351/content.html) · [台湾通行证样式](https://www.nia.gov.cn/n741445/n741629/c763397/content.html)
- 第七版出生医学证明截取正页样证，不动产权证书展示封面。[国家卫生健康委通知](https://app.www.gov.cn/govdata/gov/202303/30/498666/article.html) · [中国雄安官网](https://www.xiongan.gov.cn/2024-09/24/c_1212399645.htm)
- 结婚证封面由 Neat 摄影，缩放并裁切，处理后图片沿用 CC BY-SA 3.0。[原图](https://commons.wikimedia.org/wiki/File:Marriage_certificate_2004_face.jpg) · [许可](https://creativecommons.org/licenses/by-sa/3.0/)
- 驾驶证封套由 Kcx36 摄影，缩放并裁切，处理后图片沿用 CC BY-SA 4.0。[原图](https://commons.wikimedia.org/wiki/File:中华人民共和国机动车驾驶证-封面.jpg) · [许可](https://creativecommons.org/licenses/by-sa/4.0/)
- 专业技术人员职业资格证书展示准入类和水平评价类通用封面。职业技能等级证书展示空白参考版式，实际设计因评价机构而异。[湖南省人社厅](https://rst.hunan.gov.cn/rst/qta/202408/t20240813_33430610.html) · [中国就业网](https://chinajob.mohrss.gov.cn/c/2021-01-12/245606.shtml)
- 特种作业操作证展示 2026 年公布的通用空白正反面。[应急管理部](https://www.mem.gov.cn/gk/zfxxgkpt/fdzdgknr/202605/t20260526_604980.shtml)
- 居民户口簿采用公有领域的封面扫描件。临时居民身份证采用 Kcx36 的 CC BY-SA 4.0 扫描图，裁取名称面并按原许可分发。[户口簿扫描件](https://commons.wikimedia.org/wiki/File:Hukou_zh.jpg) · [临时居民身份证原图](https://commons.wikimedia.org/wiki/File:中华人民共和国临时居民身份证.png) · [CC BY-SA 4.0 许可](https://creativecommons.org/licenses/by-sa/4.0/)
- 居住证采用北京市居住证卡面照片。医保码截取国家医保局使用指南中已遮盖号码的入口截图。[北京市居住证卡面](https://m.baike.com/wikiid/2217224241410565633) · [国家医保局](https://www.nhsa.gov.cn/art/2025/1/17/art_14_15488.html)
- 行驶证采用空白字段示意，机动车登记证书采用封面示意。[泰康在线行驶证示例](https://car.tk.cn/offweb/views/page/basicInfo/basicInfo.html) · [机动车登记证书封面](https://www.sohu.com/a/525877828_121117490)
- 高等教育毕业证书展示长春大学本科毕业证封面。学士学位证书展示成都信息工程大学的空白版式，各学校的样式可不同。[长春大学](https://sjsb.ccu.edu.cn/yybf/bgxtgf1/bkbyzs.htm) · [成都信息工程大学](https://cjy.cuit.edu.cn/crjy/jxjw/zsyb.htm)
- 中小学教师资格考试展示考试合格证明的标题局部，教师资格证书展示纸质封面。[考试合格证明原始报道](https://www.asiae.co.kr/en/article/2022100709554257671) · [教师资格证书封面](https://www.sohu.com/a/277186258_120019554)
- 护士执业证书、导游资格证书均展示纸质封面。[北京市政务服务](https://banshi.beijing.gov.cn/pubtask/task/1/110105000000/a104e586-b185-4e62-9f97-5c7db47a7dc9.html?locationCode=110105000000&serverType=1003) · [导游资格证书封面](https://ecywang.com/pic/%E5%AF%BC%E6%B8%B8%E8%B5%84%E6%A0%BC%E8%AF%81%E4%B9%A6%E5%9B%BE%E7%89%87/)
- 红十字救护员证截取浦江县培训规范附件 26 的空白正面。法考展示《法律职业资格证书》封面照片。[浦江县培训规范](https://zjjcmspublic.oss-cn-hangzhou-zwynet-d01-a.internet.cloud.zj.gov.cn/jcms_files/jcms1/web3609/site/attach/0/f9fa0ab19cfc45fd83f5ddc7c09af997.pdf) · [北京市司法局](https://sfj.beijing.gov.cn/sfj/sfdt/ywdt82/flfw93/743569474/index.html)
- 注册会计师考试采用中注协 2019 年《合格证管理办法》附 2 的全科合格信息确认单式样。计算机等级考试采用二级纸质合格证示例。[中注协](https://www.cicpa.org.cn/xxfb/news/201912/W020210118391153588863.pdf) · [计算机二级合格证示例](https://c.biancheng.net/view/8640.html)
- 普通话测试和全国英语等级考试采用纸质证书封面照片。[武汉学院](https://jw.whxy.edu.cn/info/1065/1524.htm) · [江苏省无锡交通高等职业技术学校](https://www.jswxjx.com/jxjy/info/news-26952.html)

## 数据与隐私边界

- 首版仅在本机保存资料，不提供账号、云同步或导出。卸载或换机后不能恢复；请保留实体证件及原始电子资料。
- 不填写银行卡密码、PIN、CVV/CVC 或安全码。
- Android 拍照使用系统相机返回的图片；不同相机应用可能自行留存原图。若不希望相机应用留存，建议使用已处理的图片导入。
- iOS 项目已编写原生通道，但当前 Windows 环境无法编译或实机验证 iOS。
- 证件号码、证件照片与个人备注不进入应用日志或通知内容。通知只提示打开应用查看。
