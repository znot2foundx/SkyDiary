# 晴空日记 · 开发与测试记录

## 2026 年 12 月 20 日 · 语境配画与日记追问

![安慰、鼓励、表扬、恭喜的四个模拟器画面](sky-support.jpg)

使用 API 22 模拟器的独立测试包 `com.skyjournal.qingkong.breezeqa`，经 HDC 调用本机 Ollama。四个窗口分别分享替大家道歉、犹豫是否报名、归还饭卡、收到报到通知，均未主动要求换景。截图可见落花和流萤、纸飞机、金星、焰火和彩带。静态截图无法证明帧率。测试包已卸载，保留原应用。

![确认选段、直接回应、追问原文、滚回上方](journal-scroll.jpg)

用虚构的取餐日记重现“分享后又被问是哪一段”。本轮摘录和问题改为一起送达模型，首次分享直接聊到手机与蓝色保温袋。首轮本地测试曾把地点误说成床底。加入原文引用核对后，第二轮正确指出花盆旁，第三轮同时找回门口转两圈和手机在宿舍。滚动前后人物保持在背景，最后一条气泡能覆盖人物。开放式聊天仍可能出现主观推断，引用核对不能保证模型对任意问题的理解。

### DeepSeek 官方接口

在开发机使用 `deepseek-flash`、项目实际的外部请求构造与回包解析代码。仅发送合成素材。下表检查返回状态、场景类别、拒绝换景、正文无控制字段和关键细节，不代表回复文字质量评分。

| 批次 | 结果 | 观察 |
| --- | --- | --- |
| 首轮 8 条 | 8 次 HTTP 200，5 条符合预期 | 强撑被当作释然，犹豫和善意未触发动效 |
| 调整后同组 8 条 | 8 条符合预期 | 改为先用中文判断回应方式，再写正文。强撑、犹豫、善意、喜讯分别给出安慰、鼓励、表扬、恭喜。拒绝换景和事实问答未触发动效 |
| 新场景 4 条与日记 2 条 | 6 条符合预期 | 笑着回家后落泪、招新临近截止、练字六十天、故事即将刊登四种情境触发预期组合。日记直接聊到已发内容，追问回答花盆旁 |

复测可用 [测试脚本](../tools/test-deepseek.cjs) 的 `--support` 或 `--transfer`。两组分别会产生 8 次和 6 次可能收费的真实请求。凭据只从进程环境读取，不进入源码或 HAP。截图来自模拟器的本地模型，DeepSeek 联调在开发机进行。后续增加的事实核对和纯文本兼容由本地测试覆盖，未继续重复计费。模型版本、语言、模板与生成随机性都会影响结果，其他兼容服务没有逐一实测。

### 工程与限制

- HarmonyOS 6.0、API 20、Stage，Hypium 87 项和 Node 32 项通过，主工程生成未签名调试 HAP。未配置真机签名，没有真机帧率、功耗或真机直连服务商数据。
- [设备判断](../entry/src/main/ets/model/Support.ets)与[模型适配](../server/providers.mjs)覆盖中英文分类与普通文本。较弱的本地模型仍可能混淆鼓励和安慰，或把未来计划当作已经完成。旧版模型在四个抽样中匹配三项。默认接入本机 Ollama，无需单独下载某一型号。
- 检查了明确拒绝、手动场景优先、跨轮调速和疏密变化、重复场景间隔、截断回复、切换摘录后的历史隔离。Ollama 启动脚本另用模拟的本机列表验证参数优先级及没有预设模型时的选择。

## 2026 年 12 月 20 日 · 回信补充和主动联想

本次使用 API 22 模拟器的独立测试包 `com.skyjournal.qingkong.lightsqa`，经 HDC 连接开发机的 Qwen3 4B。仅使用合成文字。外部模型通过请求构造、模拟响应解析和控制边界的自动化测试，没有重复调用付费接口。

![不要求换景的四次真实聊天](sky-lights.jpg)

四句输入分别描述室友留灯、答辩结束、想念外婆和期待上台。四次均未要求改变画面，实际出现晚霞流萤、雨后彩虹、湖上天灯和流星。自动化另覆盖安静的喜悦、模型从个人叙述联想场景、拒绝换景、海岸上叠加流萤、调色温及疏密、变速、移除点缀和复位。

![留空和填入补充时的回信预览及三段回复](letter-note.jpg)

用 65 字日记和 26 字补充核对独立计数、键盘收起、接收方和授权提示，保存回信后日记原文未变。调试时遇到回复太短，客户端按预期保留了两处输入。随后给本地模型每段增加长度要求，再次生成的三段分别写到等车时的小狗、散文集和补充的惦记。另用同篇正文省略补充，服务也返回了三段。小模型曾自行添加公园里的猫，已将这类第一人称往事加入解析回归。检测仅覆盖部分明显表达，仍可能推测未写明的情节、时间或感受。

工程按 API 20 构建，Hypium 78 项与 Node 30 项均通过。未签名的主工程 HAP 为 5,949,480 字节。没有做真机帧率和功耗测量。后面的记录保留旧版行为供比较。

## 2026 年 12 月 20 日 · 分窗口续聊与 DeepSeek 联调

本轮在 API 22 手机模拟器使用独立包 `com.skyjournal.qingkong.coveqa`。只录入合成内容。结束后已卸载测试包，原应用仍在。主工程构建未签名，最低与目标 API 20。未取得 API 20 真机帧率或功耗数据。

![日记目录、接续原窗口、当天的树洞目录、带标记的日期](conversation-book.jpg)

| 验证项 | 观察 |
| --- | --- |
| 日记续聊 | [首次分享](screenshots/share-cove.jpg)后返回编辑器，再次进入有[上次对话和待确认片段](screenshots/reenter-cove.jpg)。确认后[追问合唱团](screenshots/follow-cove.jpg)接在原窗口。可[展开当时的片段](screenshots/passage-cove.jpg) |
| 新开、迁移与删除 | [新开窗口看海](screenshots/newjournal-cove.jpg)，原两轮问答仍可从目录查看。保存新稿为正式日记，强制停止并重新启动，仍能看到[两个窗口](screenshots/restart-cove.jpg)。重新安装无回放代码的测试构建，再次核对[目录](screenshots/directoryfinal-cove.jpg)。[单独删除](screenshots/deleteconfirm-cove.jpg)后退出重进，[保留原窗口和两轮消息](screenshots/deleted-cove.jpg) |
| 树洞 | 设置一条前日的旧版合成记录验证迁移。当天两段问答[冷启动后仍能找到](screenshots/restarttree-cove.jpg)。[小日历](screenshots/dates-cove.jpg)有两天显示标记，可[查看昨天](screenshots/yesterday-cove.jpg)并[回到今天](screenshots/today-cove.jpg) |
| 自动化 | [验证脚本](../tools/verify.ps1)通过，Hypium 71 项，Node 28 项。覆盖 52 轮历史、窗口隔离、跨日、不同接收方、旧摘录不重发、重复特效、手动优先和倾听不追问。主工程 HAP 5,865,168 字节 |

### 模型和 UI 分开验证

开发机用 [DeepSeek 测试脚本](../tools/test-deepseek.cjs)加载 ArkTS 中实际使用的请求构造和返回解析逻辑，向官方 `https://api.deepseek.com/v1/chat/completions` 发起合成样例请求。首次鉴权失败，更换凭据后 `deepseek-flash` 十条均为 HTTP 200。服务返回的用量总计 5,374 token。没有发送私人日记、聊天历史或截图。模拟器用独立测试构建回放该轮的回复文字，验证气泡、设备识别、动效和持久化。界面内显示本机和测试时间，部分输入经过改写。这些截图不代表设备直连生产服务。

![模拟器回放中显示庆祝彩带、安慰落花和失落森林](reactions.jpg)

| 场景 | 观察 |
| --- | --- |
| 进校队、想被抱抱、准备三个月差一分 | 应用解析结果分别为庆祝、落花、森林。模拟器[彩带](screenshots/win-cove.jpg)、[花瓣](screenshots/hug-cove.jpg)、[树林](screenshots/forest-cove.jpg)随对话变化 |
| “我今天得奖了，不过不用换背景，先听我说。” | 未换景。原始回复仍追问获奖细节，随后加上倾听保护。将这句原始回复纳入 [Hypium 回归](../entry/src/test/Provider.test.ets)，验证只留下“好，我听着。”。该修正没有再次调用付费服务 |
| 分享合唱团录取通知并追问 | 先庆祝。继而回答“记得，学校合唱团。今天收到的是录取通知。”未重复换景 |
| 海边和放慢 | 先返回海岸，再由端侧识别慢速。画面只有视觉效果，不播放浪声 |
| 四级成绩与想告诉妈妈、暂时放回书架的书 | 普通信 148 字符两段，长信 168 字符三段，含标点和换行。长信结尾有“书店不催人”，也有对作者想法的推测，仍需本人核对 |

### 水面的变化

[三帧裁图](water-phases.jpg)来自去掉回放代码后的构建。水纹由屏幕刷新回调驱动，仅重绘水面窄条。每道反光独立伸缩、起伏、变亮和消散。雨天使用逐渐扩大的椭圆。速度调整保留水面的运动进度。比对同一页面连续六张 1320 × 2856 截屏，灰度差大于 12 的像素数在水面裁区（横坐标 250 至 1059，纵坐标 1415 至 1649）依次为 1566、2319、2476、2388、2656。对照区（相同横坐标，纵坐标 1100 至 1299）五次均为 0。目标回调率为每秒 30 次，截图只能说明存在变化。

开发提交为 `3e5f995` 水面动效、`219840e` 情境和回信、`7d663d3` 续聊目录。以下为历史版本记录，其中早期的临时会话、动效冷却和测试总数已由本轮更新。

## 2026 年 12 月 20 日 · 第八阶段体验打磨

在 DevEco Studio 6.0.2.670 和 API 22 手机模拟器上运行。测试用独立包 `com.skyjournal.qingkong.lakeqa`，仅录入合成素材。测试结束后已卸载该包，确认原包 `com.skyjournal.qingkong` 仍在。正式调试构建未配置签名，最低和目标 API 均为 20。本轮未在 API 20 真机上跑，也没有用外部付费密钥发送消息。

![福州阴天、自动庆祝、换到海边、落樱](scenery.jpg)

### 这次怎样验证

| 路线 | 实际观察 |
| --- | --- |
| 今日 → 树洞 | [福州 14°C 阴](screenshots/homefilled-lake.jpg)来自 Open-Meteo。比较[同场景另一帧](screenshots/homemove-lake.jpg)，天空与水面均有变化。城市和真实天气不受临时效果影响 |
| 好消息 → 调整画面 | “我终于通过四级考试了！”触发[庆祝彩带](screenshots/confetti-lake.jpg)。接着说“带我去海边，保持30秒。”，出现[海岸](screenshots/coast-lake.jpg)。继续说[让海浪慢一点](screenshots/slow-lake.jpg)，再要求[樱花](screenshots/petals-lake.jpg)。速率和时间边界另由单测检查 |
| 编辑器 → 聊聊这页 | [陪我读读](screenshots/fill-lake.jpg)填入“我想和你分享这一段”。确认后再问菜名，回答[豆豉炒肉](screenshots/follow-lake.jpg)。接着要求[雪景](screenshots/snow-lake.jpg)和[再淡一点](screenshots/soft-lake.jpg)。小人换上冬装 |
| 边聊边写 → 隐私 | [键盘打开时补写一句](screenshots/editlive-lake.jpg)。核对[实际分享](screenshots/private-lake.jpg)仍是原片段，[返回编辑器](screenshots/return-lake.jpg)可见新增文字。打开[普通树洞](screenshots/tree-lake.jpg)没有日记问答。界面观察与请求字段测试相互补充 |
| 整理草稿 → 保存 | 选取关于四级、三个月、想告诉妈妈的三条发言。生成后进入新建日记并保存，在详情生成并[保存回信](screenshots/letterstored-lake.jpg)。[换个写法](screenshots/polishpreview-lake.jpg)后检查二次确认和编辑器替换。随后增加的意愿变化提醒和少改动提示经过构建，意愿规则另有单测 |
| 已存日记 → 继续聊 | 详情页分享后问“我最想先告诉谁？”，回答[妈妈](screenshots/mom-lake.jpg)。要求[小雨](screenshots/rain-lake.jpg)后，人物换上雨衣并撑伞。[结束分享](screenshots/close-lake.jpg)需确认 |

![分享预览、日记追问、临时换景和同屏编辑](journal-chat.jpg)

![检查分享快照、返回编辑器、已存日记追问、雨衣换装](journal-writing.jpg)

### 测试结果和局限

- [工程验证](../tools/verify.ps1)通过，Hypium 65/65，Node 27/27，Hvigor 生成 5,710,337 字节的未签名 HAP。包含[兼容 API](../entry/src/test/Provider.test.ets)、[聊天](../entry/src/test/Chat.test.ets)、[氛围](../entry/src/test/Atmosphere.test.ets)、[写作](../entry/src/test/Writing.test.ets)与[本机中转](../server/chat.test.mjs)的校验。
- **回复格式**。根据反馈构造 DeepSeek 兼容回答，覆盖普通文字后跟 JSON、围栏未闭合、仅指令、嵌套、双重编码和截断。检查合法正文、场景和时长，异常数据不原样写入气泡。这是合成响应回归。上一轮官方联调记录见下文。
- **首页动态**。比较 1320 × 2856 的两张同场景截屏，在灰度差大于 12 的条件下，天空区域（横坐标 640 至 1279，纵坐标 400 至 1099）变化 512 像素，水面区域（横坐标 185 至 1069，纵坐标 1415 至 1664）变化 8391 像素。截图能够观察运动，不能推算实际帧率和功耗。归档图已缩小。
- **真实推理**。[本地 Qwen3 4B 评测](../server/evaluate.mjs)一轮 37 次均取得响应。报喜触发 5 秒庆祝，海岸保持 30 秒，追问菜名答“豆豉炒肉八块多一份”。草稿把原来三条内容整理为标题“四级通过”和正文“今天终于看到四级成绩了，整整准备了三个月。我最想告诉妈妈这个好消息。”短稿可能仍与原文接近，或把数字换成中文。模型输出每次都有差异。
- **回信专项复测**。发现模型擅自补写先前分享的事后，单独调整了回信提示词。用公交站、四级、午饭、争执四组素材再测，均返回 HTTP 200、正文和祝愿两段。含标点和换行的长度依次为 66、109、69、122 个字符。长版在此轮较长，仍未完全达到提示目标。模型还会把“睡着”写成“打呼噜”，或加入作者没写的感受。用户确认保存前需核对，自动测试不评价文风。界面录图和最终文案试验分开进行。

### 本轮开发提交

| 提交 | 改动 |
| --- | --- |
| `dbedc27` | 隔离 JSON 指令与气泡，旧记录清理 |
| `cd777d4` | 五套主题、首页动态、调速与延长 |
| `ed277ed` | 选择性授权、日记多轮、同屏编辑与四套人物 |
| `7718c34` | 筛选、重组、润色、替换确认与长回信 |
| `4341e99` | 日记指代、回信分段、少改动提示和双重编码处理 |

详细边界和后续优先级见[对话设计](ai.md)及[课程计划](roadmap.md)。以下为先前版本的历史记录。

## 2026 年 12 月 19 日 · 第八阶段

在 DevEco Studio 6.0.2.670、编译 SDK 6.0.2.130 和 API 22 手机模拟器上验证。Stage 工程最低及目标 API 均为 20。界面与故障测试采用独立包名，测试后已卸载。原应用及其日记保留。正式调试包 `com.skyjournal.qingkong` 构建通过，未配置个人签名。

![今日实况、进入树洞、换成雪景、再淡一点](stage8.jpg)

### 功能与弱网

| 操作 | 结果 |
| --- | --- |
| 模拟器连接 Open-Meteo，选择福州 | [今日](screenshots/rain-8.jpg)显示 14°C 毛毛雨，进入[树洞](screenshots/chat-8.jpg)仍为同一片雨中湖景。状态栏、底部手势条和[软键盘](screenshots/keyboard-8.jpg)避开主要控件 |
| 在树洞发送“想看雪，保持30秒。”，再发“再淡一点。” | [初次飘雪](screenshots/snow-8.jpg)后，[仍是雪景，颜色变淡](screenshots/soft-8.jpg)，保留原时长重新计时。试用[雷雨](screenshots/storm-8.jpg)后可[回到实况](screenshots/reset-8.jpg)。无样式选择栏，不修改日记中的天气 |
| 在隔离构建中注入天气数据，改变天气代码与昼夜 | [晴](screenshots/fixture-sun-8.jpg)、[云](screenshots/fixture-cloud-8.jpg)、[雾](screenshots/fixture-fog-8.jpg)、[雪](screenshots/fixture-snow-8.jpg)、[白天雷雨](screenshots/fixture-storm-8.jpg)、[夜间雷雨](screenshots/fixture-night-storm-8.jpg)和[树洞雷雨](screenshots/fixture-storm-chat-8.jpg)按输入展示。下图为模拟输入，城市温度仅作测试 |
| 有缓存时模拟天气超时，再刷新 | [保留上次天气和日期](screenshots/cache-8.jpg)。另在单测中先后返回不完整内容、正常结果及旧城市的迟到结果，确认新城市数据不会被覆盖 |
| 暂时断开本项目 HDC 反向端口，再恢复并点重试 | [原问题保留](screenshots/retry-8.jpg)，恢复后[收到真实 Qwen3 回复并起雾](screenshots/recovered-8.jpg)。此项验证连接中断，未模拟运营商丢包 |
| 从[我的](screenshots/profile-8.jpg)进入[试聊与 API 配置](screenshots/model-8.jpg) | 官方快捷入口仅预填地址和模型。密钥由用户输入，改地址时清空。默认不记住外部配置 |

![隔离测试包注入晴天、雾、雪、夜间雷雨](weather8.jpg)

### 接口和自动化测试

| 项目 | 结果 | 范围 |
| --- | --- | --- |
| [工程验证](../tools/verify.ps1) | Hypium 56/56，Node 24/24，Hvigor 构建通过 | 包含[天气与慢响应](../entry/src/test/Weather.test.ets)、[连续调整与边界](../entry/src/test/Atmosphere.test.ets)、[兼容接口](../entry/src/test/Provider.test.ets)和[聊天中转](../server/chat.test.mjs)。与以下真实请求分开统计 |
| [本机模型评测](../server/evaluate.mjs) | 最后一轮 26 次真实请求 | Qwen3 4B 接收合成短句、连续两轮邀请与同意、雪景与微调、写作素材等。对照原文复核[生成结果](ai.md)，接口成功不保证文字忠实 |
| 开发机访问 DeepSeek 官方 HTTPS 服务 | 模型查询成功，3 次聊天均为 HTTP 200，结束原因为 `stop` | 使用官方列表中的 `deepseek-flash`，采用与应用相同的提示词和请求字段。仅发送固定问候、20 秒雪景、再淡一点，分别报告 258、293、284 个 token。未发送个人日记 |
| 模拟器运行 [CompatibleService](../entry/src/main/ets/service/CompatibleService.ets) | 独立 HTTPS 测试服务覆盖 9 种情形 | 成功、401、429、拒绝 307 重定向、503、截断 JSON、超时、取消、恢复。虚构凭据，传输超时缩短至 2.8 秒。测试证书只在独立构建中信任，未更改系统信任库。正式工程连接与传输超时分别为 6 秒和 75 秒 |

### 动画与适配

[动态层](../entry/src/main/ets/components/AtmosphereLayer.ets)在尺寸或场景变化时绘制，循环运动交给 ArkUI 处理。对同一画面前后两次 1320 × 2856 截屏，裁取全宽、纵坐标 740 至 1599 的同一区域，统计灰度差大于 12 的像素。以下为原始图的比较，归档的 JPEG 已缩小。

| 对照 | 变化像素 |
| --- | ---: |
| [实况雨丝](screenshots/rain-8.jpg)与[后续画面](screenshots/rain-move-8.jpg) | 9809 |
| [注入雪景](screenshots/fixture-snow-8.jpg)与[后续画面](screenshots/fixture-snow-move-8.jpg) | 3835 |
| [变淡后的雪](screenshots/soft-8.jpg)与[后续画面](screenshots/soft-move-8.jpg) | 5313 |
| 启用[减少动态效果](screenshots/reduced-8.jpg)后分别比较[今日](screenshots/static-8.jpg)与[树洞](screenshots/static-chat-8.jpg)各自前后画面 | 均为 0 |

差值只表明画面是否变化。雷雨树洞进程一次采样的 PSS 为 74093 KB，CPU 为 0.07%。合成器帧率查询仅返回零值，无法据此评估帧率、长帧和功耗。未接入 API 20 真机，设备直连生产接口、物理设备上的键盘与挖孔屏、移动弱网及长时间动画仍需按[后续计划](roadmap.md)验收。

### 对应 Git 提交

- `31fe8c7` 细分昼夜天气插画，处理刷新失败和旧响应。
- `b9c043c` 扩充临时场景与连续调整，修正倒计时。
- `d21c9d6` 接入 DeepSeek 快捷配置和异常提示。
- `7ab2d28` 首页与树洞共用动态湖景，适配系统安全区。
- `62d7880` 加强拒绝换景的处理，调整回信提示词和评测项。

## 2026 年 12 月 19 日 · 第七阶段

使用 DevEco Studio 6.0.2.670、编译 SDK 6.0.2.130、API 22 手机模拟器和本地 Qwen3 4B。Stage 工程目标与最低兼容 API 为 20。用独立包名做界面验证，另用隔离测试程序验证安全存储和导出内容。日记、对话和外部配置均为测试素材，未使用真实 API Key。未覆盖原应用。

![晴空邀请、编辑器星夜、足迹与个人设置](stage7.jpg)

### 可复现的检查

在工程根目录执行 `tools/verify.ps1`。启动电脑上的本机服务后，单独运行 `node server/evaluate.mjs` 做模型评估。

| 项目 | 结果 | 主要检查点 |
| --- | --- | --- |
| Hypium | 48/48，无失败、错误或忽略 | 新增 [6 项统计、标签与导出](../entry/src/test/Review.test.ets)、[5 项 API 协议](../entry/src/test/Provider.test.ets)和 [1 项冷却与主动覆盖](../entry/src/test/Atmosphere.test.ets)。含同日多篇、跨年、闰日补写与删除、错误字段和分享授权 |
| [Node](../server/chat.test.mjs) | 20/20 | 新增随对话选景、自然语言控制、单一邀请与紧邻同意。覆盖拒绝、换话题、未知指令与写作隔离 |
| Hvigor | 构建通过 | 调试 HAP 未签名，正式工程包名为 `com.skyjournal.qingkong` |
| [本机模型](ai.md) | 20 次真实推理 | 收到可解析回复，包括 18 个独立用例与连续两轮的邀请和接受。生成质量单独人工核对 |

### 模拟器界面和设备行为

| 操作 | 观察 |
| --- | --- |
| 从[空白会话](screenshots/empty-chat-7.jpg)发送“夜深了，房间里静悄悄的。” | 自然出现[星夜](screenshots/context-7.jpg)，无顶部样式选择和倒计时。重启后[仅恢复对话](screenshots/restart-7.jpg)，不重播画面 |
| 发送“陪我待一会儿吧。” | 晴空[先问是否一起看星星](screenshots/invite-7.jpg)，保持原样。回“好呀！”后[亮起星光](screenshots/accepted-7.jpg)。再请求暖色、淡一点、20 秒，出现[柔和暖阳](screenshots/warm-7.jpg) |
| 直接请求[看星星](screenshots/explicit-7.jpg)，再长按标题 | [原背景恢复](screenshots/restored-7.jpg)，文字仍在 |
| 从编辑中的日记打开树洞，要求日记背景为星空并返回 | [稿纸与湖景](screenshots/editor-7.jpg)跟随选择，正文、标签和福州小雨 15°C 仍在 |
| 保存第三篇，查看[足迹](screenshots/review-7.jpg) | 记录 3 天、连续 3 天、3 篇，月历三种天气。翻到[上个月](screenshots/previous-7.jpg)为 0 天 0 篇。点 17 日进入[当日的一篇](screenshots/day-7.jpg) |
| 从[今日书签](screenshots/today-7.jpg)点“散步” | [精确筛选](screenshots/filter-7.jpg)得到两篇，[清除条件](screenshots/cleared-7.jpg)后恢复三篇 |
| 打开[资料编辑](screenshots/profile-edit-7.jpg)，修改昵称、头像和纸色，开启[本机保存](screenshots/history-7.jpg) | [个人页](screenshots/profile-7.jpg)和[树洞](screenshots/welcome-7.jpg)同步。固定问候[本地试聊](screenshots/model-7.jpg)得到回复，不加入树洞历史。[无效地址](screenshots/validation-7.jpg)在发请求前被拦截 |
| 关闭日记分享，再打开回信 | [预览可读但发送禁用](screenshots/locked-7.jpg)。应用提示到“我的 → 数据与隐私”调整 |
| 使用虚构配置测试 Asset Store | [隔离测试结果](screenshots/isolation-7.jpg)显示凭据写入、读取、移除及切换模型后恢复本地聊天和输入框均成功。未向外部服务发请求 |
| 确认[明文导出](screenshots/export-7.jpg)，在系统选择器保存 TXT | 用独立测试程序通过系统选择器[回读核对](screenshots/readback-7.jpg)，3 篇正文及标签共 192 字符、410 字节。选择器授权的读取操作不包含删除权限，模拟器 Download 目录留有合成样本 `qa-sky-77f9e1.txt` |

测试中模拟器两次记录 `render_service SERVICE_BLOCK`，一次覆盖安装后的启动同时出现 `LIFECYCLE_TIMEOUT`。主线程堆栈显示在等待系统创建绘图窗口（`CreateNodeAndSurface`）。系统恢复后重新启动、读取聊天、邀请换景和暖色调整成功。尚需在 API 20 真机上复测稳定性和动画开销。两款测试包已卸载。未配置个人签名，未进行外部付费服务联调。

### 对应 Git 提交

- `b671785`、`fbab40c` 实现足迹、日期和标签筛选，修复保存后统计更新并增加随对话选景。
- `653be6a` 移除手动切换栏，接入临时样式、模型配置、会话隔离和凭据存储。
- `481437a` 增加个人资料、纸色、分享开关与导出。
- `6a4b304`、`c5ec039` 修正日记背景请求与写作意图的冲突，增加晴空邀请与明确同意。

以下为旧版本记录。第六阶段的手动入口已在第七阶段移除。

## 2026 年 12 月 19 日 · 第六阶段临时氛围

在 DevEco Studio 6.0.2.670、HarmonyOS 6.0.2 手机模拟器（API 22）上，以单独的包名安装调试版本。截图使用测试日记和本机 Qwen3 4B 的实际回复。没有覆盖原应用。目标和最低兼容版本均为 API 20，尚未配置个人签名或在 API 20 真机上回归。

![树洞三种氛围与设置](stage6.jpg)

### 自动化与模型

- [验证脚本](../tools/verify.ps1)完成依赖同步、单元测试和调试 HAP 构建。Hypium 36 项全部通过，其中[新增 7 项](../entry/src/test/Atmosphere.test.ets)覆盖默认值、非法格式、参数范围、聊天持久化字段、手动优先、自动开关和复位。
- [Node 接口](../server/chat.test.mjs)17 项全部通过，含新增加的 5 项。覆盖枚举、时间范围、直接请求、拒绝与天气事实、模型建议、错误字段仅保留文字、历史和写作隔离，以及原有超时和繁忙场景。
- [本机评估](ai.md)的 14 次真实请求都返回可解析的回复。开放邀请时模型选出星夜，明确拒绝时没有建议。自动化检查不评判所有内容是否合乎事实。

### 模拟器操作记录

| 操作 | 实测结果 |
| --- | --- |
| 在树洞分别请求一点阳光、听细雨、看星星 | 收到文字后出现[暖阳](screenshots/sun-6.jpg)、[细雨](screenshots/rain-6.jpg)、[星夜](screenshots/stars-6.jpg)。间隔截图能看到光晕亮度、雨丝位置或星光亮度变化 |
| 等待倒计时结束，再连续手选暖阳和细雨并点“恢复” | 到时[恢复原样](screenshots/restored-6.jpg)，聊天文字保留。手动切换会重新计时，点恢复立即结束 |
| 请求阳光后在等待期间手选细雨 | 回复抵达，画面仍为手选的细雨。另一次在请求星夜时点停止，原问题[回到输入框](screenshots/stopped-6.jpg)，效果结束 |
| 开启聊天本机保存，在星夜仍有 12 秒时重启进程 | [重启前](screenshots/history-live-6.jpg)与[重启后](screenshots/history-after-6.jpg)两轮文字和时间一致。重新进入树洞时不重播上一轮氛围 |
| 编辑时调出键盘写入两句测试文字，手选暖阳和星夜，进入树洞再返回 | 键盘可用，回来后文字和天气仍在，草稿显示已加密暂存。编辑已有日记时预览[星夜](screenshots/editor-6.jpg)，切到桌面再回来[背景复位](screenshots/resume-6.jpg) |
| 在临时星夜中保存，重启后重开日记 | [详情](screenshots/detail-6.jpg)仍为“福州 小雨 15°C”，[足迹](screenshots/stats-6.jpg)中雨为 1 篇，晴为 0。清空测试对话后日记仍在 |
| [我的](screenshots/preferences-6.jpg)关闭 AI 切换并开启减少动态效果，重启及覆盖安装测试包 | [两个偏好都保留](screenshots/prefs-saved-6.jpg)。聊天只显示文字，手选细雨可看[静态蓝色底](screenshots/manual-6.jpg)，无雨丝 |

### 对应 Git 记录

- `08690dd` 与 `97d406d` 实现聊天建议、规则、提示词及接口测试。
- `6cbf8f8` 实现设备校验、倒计时、偏好和单元测试。
- `3089d11` 接入共享图层、手动入口、设置和页面生命周期。

后续在 API 20 真机验证动画性能、读屏、大字体、异常退出和系统回收。测试结果与[后续计划](roadmap.md)分开维护。

## 第五阶段 · 日记写作辅助与草稿恢复

开发环境沿用 DevEco Studio 6.0.2.670、Stage、ArkTS、API 22 手机模拟器。工程目标和最低兼容版本为 HarmonyOS 6.0（API 20）。本阶段使用改了包名和应用名的隔离构建进行界面联调，测试材料为虚构短文。原包内的日记和临时会话不参与测试。

![四个写作场景](stage5.jpg)

### 自动化检查

运行 [verify.ps1](../tools/verify.ps1)。应用侧共 29 项，覆盖日记与日历 12 项、天气 5 项、[聊天与模型信息](../entry/src/test/Chat.test.ets) 7 项、[写作辅助](../entry/src/test/Writing.test.ets) 5 项。应用侧和 [12 项服务测试](../server/chat.test.mjs)均通过。Hvigor 生成未签名调试 HAP。

服务测试在临时端口验证授权、角色顺序、选段隔离、字段限制、超时、并发、模型缺失、模型信息和文本清理。未来兼容 API 的 HTTPS 地址、请求头、重定向限制和返回结构由测试替身检查，未提交真实密钥或连接外部 AI。

### 模拟器实测

| 操作 | 结果 |
| --- | --- |
| 从 Git 提交 `42a3fa0` 构建第四阶段，在独立包中写入置顶条目，再覆盖安装第五阶段 | [升级前](screenshots/legacy-5.jpg)与[升级后](screenshots/upgraded-5.jpg)的正文、天气、置顶和记录时间一致，新版可打开写作辅助 |
| 从树洞点“整理成草稿”，选择自己的发言 | [候选条目](screenshots/choices-5.jpg)只含用户发言，预览后可生成标题、正文。新建时进入编辑器，列表篇数仍为 0 |
| 等到显示已加密暂存，停止进程再打开写日记 | 出现[恢复提示](screenshots/restore-5.jpg)。另写一篇后[草稿箱](screenshots/drafts-5.jpg)有两份独立记录，正式保存一篇仅移除对应草稿 |
| 拖动选区，选中“晚风吹过湖面”，点“聊聊选段” | [预览框](screenshots/excerpt-5.jpg)只有选中 6 字，未包含后一句。可使用建议问题或自填，确认后收到回复 |
| 打开润色并确认 | [原文与建议对照](screenshots/polish-5.jpg)可读，点“追加到文末”返回原编辑器，[原文与新段落](screenshots/append-5.jpg)均在 |
| 从有正文的编辑器进入树洞，继续聊天后生成草稿 | 同时出现[追加和新建](screenshots/insert-5.jpg)。选择追加后回到原编辑器，标题和此前段落保留 |
| 详情页打开[晴空回信](screenshots/letter-5.jpg) | 取消后返回原详情，普通聊天无相关记录。确认、生成、保存后重启仍能从原日记看到回信 |
| 为有回信的日记保留一份修改草稿，重新进入编辑，再删除测试日记 | 出现恢复提示。删除确认明确说明影响范围，执行后草稿箱入口消失，另一篇测试日记保留 |
| 我的 → 树洞模型 → 检查连接 | 显示电脑端[实际模型和安装状态](screenshots/profile-5.jpg)，不触发推理 |

提示词的人工评估与服务自动化测试分开记录。见[AI 设计与评估](ai.md)。下一轮补测 API 20 真机、长时间后台、低存储、超长粘贴、中文输入法选区和不同字体缩放。停笔后约 650 毫秒触发自动保存，系统在这之前立即结束进程可能丢失最后几次输入。

## 2026 年 12 月 18 日 · 第三至第四阶段

在 DevEco Studio 6.0.2.670 的手机模拟器上覆盖安装调试包，系统为 HarmonyOS 6.0.2（API 22）。解包核对 `module.json`，最低版本 `minAPIVersion` 和目标版本 `targetAPIVersion` 均为 60000020，编译 SDK 为 6.0.2.130。未配置个人签名，尚未在 API 20 真机上安装验证。

![四个实测界面](stage4.jpg)

### 自动化验证

从英文路径的项目根目录执行 [tools/verify.ps1](../tools/verify.ps1)，本次执行成功。

| 测试 | 结果 | 主要检查点 |
| --- | --- | --- |
| [日记与日历](../entry/src/test/Diary.test.ets) | 12/12 通过 | 日期、轮换提示、筛选、置顶、书签和补写天气 |
| [天气](../entry/src/test/Weather.test.ets) | 5/5 通过 | 天气编码、昼夜、三日预报字段、缺失概率、旧响应和异常格式 |
| [对话数据](../entry/src/test/Chat.test.ets) | 6/6 通过 | 请求字段、连续轮次、总长度、空白输入、错误映射和回复校验 |
| [Node HTTP 接口](../server/chat.test.mjs) | 5/5 通过 | 字段过滤、角色顺序、超限、网页来源、模型故障、并发和超时释放 |
| Hvigor assembleHap | 通过 | 生成 `entry-default-unsigned.hap`，仅提示未配置签名 |

Hypium 合计 23 项，失败、错误和忽略均为 0。接口测试使用可控返回值，下面的交互测试另行连接真实 Ollama 模型。

### 模拟器与本机模型联调

在开发机运行 [启动脚本](../tools/start-chat.ps1)，通过 HDC 反向映射设备回环 18763 端口，由 Node.js 调用本机 Ollama 的 `qwen:4b`。关闭服务测试只停本项目的 Node 进程。示例日记与对话均为测试时输入，结束后已移除，设备原有日记及城市设置保留。

| 操作 | 实测结果 |
| --- | --- |
| [今日](screenshots/today-4.jpg)点温度 | [三日预报](screenshots/forecast.jpg)显示青岛实况、日期、天气、图标、高低温及降水概率，可返回首页 |
| 底栏中央打开[树洞](screenshots/tree.jpg) | 选择建议语后填入输入框，点击发送才发起请求。键盘展开时仍能看到导航和发送按钮 |
| 提到湖边的白鹭，追问刚才提到的鸟名 | 第二轮回答“白鹭”。另一次[连续对话](screenshots/chat.jpg)中，第二次请求接续了上一次的湖面描写。模型生成内容仅作参考 |
| 切断聊天服务，发送，再恢复服务 | 出现[故障提示及修改、重试入口](screenshots/retry.jpg)。原问题保留，启动服务后重试收到回复 |
| 请求长回复后点停止 | 等待状态解除，原问题回填输入框，随后没有追加旧回复 |
| 写入一段文字，打开树洞，再返回 | [编辑器正文](screenshots/draft-4.jpg)和天气保留。添加标题和标签、置顶并保存，从[详情](screenshots/detail-4.jpg)也可以进入同一会话 |
| [开启本机保存](screenshots/save-chat.jpg)，停止进程再覆盖安装并打开 | 两轮已完成对话及保存开关均恢复。关闭保存后当前对话仍可用，清空后回到首屏。再发送临时消息并重启，未恢复聊天 |
| 运行停止脚本、启动脚本并再次启动 | 反向映射移除并恢复，重复启动复用当前服务。最终安装包可发送建议语并获得真实回复 |

待补测项包括 API 20 真机、跨午夜长时间运行、低存储空间、不同字体缩放、40 轮滚动淘汰和大批量日记。后续按[升级计划](roadmap.md)补齐。

## 早期版本记录 · 天气手账升级

使用 DevEco Studio 6.0.2.670 和 nova 16 Pro 手机模拟器（HarmonyOS 6.0.2，API 22）。工程最低和目标 API 均为 20。测试使用三篇示例记录，完成后已删除，模拟器恢复为原选城市广州。

### 构建与单元测试

在工程根目录运行 `tools/verify.ps1`。调试 HAP 构建成功，未配置真机签名。Hypium 运行 15 个测试，全部通过，失败、错误和忽略均为 0。

- [日记与日历测试](../entry/src/test/Diary.test.ets)覆盖日期转换、去重、天气和标签搜索、标题回退、排序、跨年翻月、闰年、六行月份、同日多篇的涂鸦选择、首页置顶、标签解析和补写天气。
- [天气测试](../entry/src/test/Weather.test.ets)覆盖实况解析、天气编码、昼夜插画及无效响应处理。

### 模拟器操作验证

| 操作 | 观察结果 |
| --- | --- |
| 从旧版覆盖安装、写入示例 | 可在原有数据库中保存新标签、天气和置顶状态，重启后仍保留 |
| [首页](screenshots/home.jpg)切换城市 | 选择福州与广州后能获取实况并切换星夜、雨夜插画，原日记保留写入时天气 |
| 天气更新失败 | [缓存](screenshots/cached.jpg)标明更新时间并可重试 |
| 左侧日历入口 | 点击、向右滑动均可打开[月历](screenshots/calendar.jpg)，按系统返回键可关闭 |
| 切换上月、下月和选中日期 | 日期排列随月份变化，未来日期禁用，选中日期列出该日的日记 |
| 从日历补写过去日期 | 过去日期初始不带今天的实况。手选雪天并[补写](screenshots/backdate.jpg)后，当天直接出现浅色底和雪花 |
| 置顶后横滑 | 首张展示置顶文章，横滑后显示最近一篇，日期、天气、标签和文字同步切换 |
| [编辑](screenshots/edit.jpg)、[查看](screenshots/detail.jpg)与退出 | 标签、置顶和天气正确显示，修改后返回显示[确认框](screenshots/discard.jpg)，放弃后保存值不变 |
| [日记列表](screenshots/list.jpg)与[足迹](screenshots/stats.jpg) | 3 篇按记录日排序，晴、雨、雪各 1 篇，累计 3 天 |
| 删除示例记录 | 逐篇删除后，对应日期的涂鸦及颜色一并消失，首页显示[首篇入口](screenshots/empty.jpg) |
| 空正文保存 | [提示输入正文](screenshots/validation.jpg)，停留在编辑页 |

尚未在 API 20 真机及所有屏幕尺寸上验证。此次升级前模拟器没有存量日记，旧版非空数据库未单独实测。
