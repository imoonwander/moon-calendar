<img src="assets/icon/calendar-icon-128.png" width="72" alt="Moon Calendar">

# Moon Calendar

**今天农历几号？周六要补班吗？** 从 Mac 菜单栏打开月历，或把小组件放在 iPhone 主屏幕上，查看农历、节气和中国内地调休安排。

[English](README.md) · macOS 14+ / iOS 17+ · v0.0.34 · [MIT](LICENSE)

支持中英文、八种主题和可选天气卡。日期按北京时间计算，农历由系统 Foundation 转换。节气和内地放假调休数据目前仅覆盖 **2026 年**。

## 从源码运行

需要安装 Xcode、Python 3 和 curl 的 Mac。仓库不附带香港天文台年表。请先阅读[香港天文台使用条件](https://www.hko.gov.hk/en/publica/non-commercialuse.htm)，在允许的使用范围内从项目根目录执行以下命令。

```sh
mkdir -p .build
curl -fLsS --retry 3 https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt -o .build/T2026c.txt
python3 scripts/import_hko.py .build/T2026c.txt
bash scripts/test.sh
bash scripts/build.sh
open "dist/Moon Calendar.app"
```

打开后从 Mac 菜单栏进入日历。下载失败时，可把[年表原文](https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt)保存到 `.build/T2026c.txt`，再从导入步骤继续。脚本会检查 365 天与 24 个节气。

如需运行 iPhone 版，先安装 iOS 模拟器运行时。导入年表后执行以下命令，或打开 `iOS/MoonCalendar.xcodeproj`，选择 **CalendarPhone**。

```sh
bash scripts/build-ios.sh
bash scripts/test-ios.sh -only-testing:CalendarPhoneTests
```

上面的测试命令只运行逻辑测试。运行完整的 `bash scripts/test-ios.sh` 还会请求实时天气并改变模拟器的主屏幕布局。建议使用临时模拟器执行界面测试。

真机需要自行配置签名团队和可用的应用标识。源码版使用 `net.moontool.MoonCalendar` 和 `moon-calendar` URL Scheme，应用标识不同的版本不会自动共享偏好设置。

## 隐私与许可

设置与可选出生日期保存在设备上。天气功能可关闭，搜索城市会把搜索词发给 Open-Meteo，获取天气时会发送所选城市坐标，不申请设备定位权限。

原创软件采用 [MIT](LICENSE)。第三方数据和服务单独适用各自条款。

- 农历核验与节气来自[香港天文台](https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt)。构建时会把导入的年表打包进应用，分享安装包或归档前需另行确认分发许可。
- 内地班休安排依据[国务院办公厅 2026 年节假日通知](https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html)整理。
- 城市搜索和天气由 [Open-Meteo](https://open-meteo.com/) 提供，免费 API 限非商业用途，使用前请核对[服务条款及署名要求](https://open-meteo.com/en/terms)。
