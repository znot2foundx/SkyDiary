# 晴空日记

一款在手机上记录日常、心情与天气的鸿蒙应用。当前版本涵盖开发计划的第一至第三阶段。

![模拟器上的今日、编辑及详情](docs/preview.jpg)

## 打开工程

在 DevEco Studio 选择 File → Open，打开含有 `AppScope`、`entry` 和 `build-profile.json5` 的工程根目录。本机路径为 `D:\tools\Huawei\ProjectOH\Aqm`。等待 OHPM 依赖同步后，选择一台 HarmonyOS 6.0 及以上的手机模拟器，运行 `entry`。

- 本次使用 DevEco Studio 6.0.2.670、Stage、ArkTS 与 ArkUI。工程的目标和最低兼容版本均为 HarmonyOS 6.0.0（API 20），编译工具来自本机的 6.0.2 SDK。
- 包名为 `com.skyjournal.qingkong`。仓库内没有个人签名或私钥。调试真机前请在 DevEco Studio 的 Project Structure → Signing Configs 中配置自己的调试签名。
- 只声明网络权限 `ohos.permission.INTERNET`。天气接口无需密钥，日记的读写与搜索不依赖天气服务。

## 使用方式

1. **今日**。查看天气和每日写作提示。点城市名切换城市，点天气卡右下角刷新。点一种心情就能带着该心情进入编辑页。
2. **写日记**。底栏中央的笔形按钮也能新建日记。正文必填，标题可选，可更改日期和心情。保存后直接进入详情页。
3. **日记**。按月份浏览。支持按标题、正文、日期或天气搜索，再按心情筛选。进入详情页可编辑或删除。删除需要二次确认。
4. **心晴**。展示总篇数、去重后的记录天数和五种心情的篇数。统计范围为所有已保存的日记。
5. **我的**。选择天气城市并查看数据保存方式。默认福州，内置 32 座城市。当前使用城市中心坐标，未申请设备定位。

## 数据与分层

| 目录 | 职责 |
| --- | --- |
| `entry/src/main/ets/entryability` | Stage 应用入口，加载主页 |
| `pages` | 首页、列表、编辑、详情、城市、统计与我的页面。通过 Navigation 和 NavPathStack 传递日记 ID 或 EditorArgs |
| `components`、`constants` | 共用的导航栏、心情选择器、日记条目、配色与图标 |
| `model`、`utils` | 数据类型、筛选排序、日期处理与天气数据校验 |
| `viewmodel` | 管理共享响应式状态、数据加载和写入结果 |
| `repository` | 访问加密 RDB 数据库，关闭查询结果集 |
| `service` | 使用 Network Kit 发起 HTTPS 请求，控制超时并释放连接 |

日记表 `diary` 保存标题、正文、心情、记录日期、天气快照和创建、修改时间。数据库写入成功后才同步界面。历史天气按创建时的快照展示。补写其他日期时不自动附带今天的天气。当前版本仅在点击保存后持久化，应用被强制关闭时不会恢复未保存的草稿。卸载应用或清除数据会删除日记。

天气数据来自 [Open-Meteo](https://open-meteo.com/)，遵循 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。应用把 WMO 天气编码转换为中文，将温度取整，并按昼夜及天气选择插画。Preferences 保存所选城市及各城市的最近一次有效响应。联网失败时，有缓存则标注缓存时间，否则展示重试入口。切换城市后，旧请求不能覆盖当前城市。

当前没有接入 AI、树洞对话、图片或聊天驱动的临时氛围。首页插画由天气数据切换，写作提示来自本地文案。

## 本地验证

在工程根目录执行以下 PowerShell 命令，可安装依赖、运行单元测试和构建调试包。其他机器可用 `-DevEcoHome` 指定安装目录。

```powershell
.\tools\verify.ps1
```

调试包位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。查看[测试记录](docs/verification.md)与[模拟器截图](docs/screenshots)。本地 Git 历史可用 `git log --oneline` 查看。
