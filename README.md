# 晴空日记

把每天的天气与文字收进一本随身日记。当前版本涵盖第一至第三阶段，并加入全屏天气插画、书签与侧边日历。

![模拟器上的今日、日历及编辑页](docs/preview.jpg)

## 打开工程

在 DevEco Studio 选择 File → Open，打开含有 `AppScope`、`entry` 和 `build-profile.json5` 的工程根目录。本机路径为 `D:\tools\Huawei\ProjectOH\Aqm`。等待 OHPM 依赖同步后，选择一台 HarmonyOS 6.0 及以上的手机模拟器，运行 `entry`。

- 本次使用 DevEco Studio 6.0.2.670、Stage、ArkTS 与 ArkUI。工程的目标和最低兼容版本均为 HarmonyOS 6.0.0（API 20），编译工具来自本机的 6.0.2 SDK。
- 包名为 `com.skyjournal.qingkong`。仓库内没有个人签名或私钥。调试真机前请在 DevEco Studio 的 Project Structure → Signing Configs 中配置自己的调试签名。
- 只声明网络权限 `ohos.permission.INTERNET`。天气接口无需密钥，日记的读写与搜索不依赖天气服务。

## 使用方式

1. **今日**。点城市切换天气，点更新时间刷新。首页下方展示最多两篇日记，优先展示置顶记录，其余按记录日期倒序排列。点纸页看详情，左右滑动或点页码圆点切换。首页仅展示第一枚自定义标签。
2. **日历**。点左侧日历或向右滑出。上个月、下个月和今天按钮可切换月份。带底色的日期表示有日记，涂鸦来自当天最近一篇记录了天气的日记。选中日期可查看当日所有条目或补写。左滑、点击遮罩或按返回键收起。
3. **写日记**。底栏中央的笔形按钮可新建记录。正文必填，标题可选。当天有天气快照时自动带入，点击符号可以改选或取消天气。补写过去日期时可手选天气。最多 3 个标签，每个最多 8 个字，空格或逗号分隔。编辑时可切换置顶。
4. **日记**。按月份浏览。支持搜索文字、日期、天气和标签，可叠加天气筛选。详情页可编辑或删除，删除需要二次确认。
5. **足迹**。展示去重后的记录天数、总篇数与各类天气的日记篇数，未记录天气的日记单独统计。
6. **我的**。选择天气城市并查看数据保存方式。默认福州，内置 32 座城市。当前使用城市中心坐标，未申请设备定位。

## 数据与分层

| 目录 | 职责 |
| --- | --- |
| `entry/src/main/ets/entryability` | Stage 应用入口，加载主页 |
| `pages` | 首页、列表、编辑、详情、城市、统计与我的页面。通过 Navigation 和 NavPathStack 传递日记 ID 或 EditorArgs |
| `components`、`constants` | 共用导航栏、天气符号、层叠纸页、月历抽屉、配色与图标 |
| `model`、`utils` | 数据类型、筛选排序、日期处理与天气数据校验 |
| `viewmodel` | 管理共享响应式状态、数据加载和写入结果 |
| `repository` | 访问加密 RDB 数据库，关闭查询结果集 |
| `service` | 使用 Network Kit 发起 HTTPS 请求，控制超时并释放连接 |

日记表 `diary` 保存标题、正文、记录日期、天气快照、标签、置顶状态和创建、修改时间。首次升级会检查旧表并补齐标签与置顶列，保留原字段。历史天气按保存时的快照展示。数据库写入成功后才同步界面。未保存的草稿在应用被强制关闭后不会恢复。卸载或清除应用数据会删除日记。

天气数据来自 [Open-Meteo](https://open-meteo.com/)，遵循 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。应用把 WMO 天气编码转换为中文，将温度取整，并按昼夜及天气选择插画。Preferences 保存所选城市及各城市的最近一次有效响应。联网失败时，有缓存则标注缓存时间，否则展示重试入口。切换城市后，旧请求不能覆盖当前城市。

当前没有接入 AI、树洞对话、日记配图或聊天驱动的临时氛围。首页插画由所选城市的天气数据切换。

## 本地验证

在工程根目录执行以下 PowerShell 命令，可安装依赖、运行单元测试和构建调试包。其他机器可用 `-DevEcoHome` 指定安装目录。

```powershell
.\tools\verify.ps1
```

调试包位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。查看[测试记录](docs/verification.md)与[模拟器截图](docs/screenshots)。本地 Git 历史可用 `git log --oneline` 查看。
