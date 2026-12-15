<img src="assets/icon/calendar-icon-128.png" width="72" alt="Moon Calendar">

# Moon Calendar

**Check the lunar date, a solar term or a mainland China make-up workday at a glance.** Open the month from the Mac menu bar or keep it on your iPhone with a home-screen widget.

[简体中文](README.zh-CN.md) · macOS 14+ / iOS 17+ · v0.0.34 · [MIT](LICENSE)

The interface supports English and Simplified Chinese, eight themes and optional weather. Dates follow Asia/Shanghai. Lunar dates use Foundation. Solar terms and mainland holiday adjustments are available for **2026 only**.

## Build from source

Use a Mac with Xcode, Python 3 and curl. First review the [Hong Kong Observatory usage conditions](https://www.hko.gov.hk/en/publica/non-commercialuse.htm). The annual table is excluded from this repository. For permitted local use, run these commands at the project root.

```sh
mkdir -p .build
curl -fLsS --retry 3 https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt -o .build/T2026c.txt
python3 scripts/import_hko.py .build/T2026c.txt
bash scripts/test.sh
bash scripts/build.sh
open "dist/Moon Calendar.app"
```

Look for the calendar in the menu bar. If the download fails, save the [original text file](https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt) as `.build/T2026c.txt` and resume at the import step. The importer checks 365 dates and 24 solar terms.

For iPhone, install an iOS Simulator runtime. After importing the same table, run both commands below or open `iOS/MoonCalendar.xcodeproj` and select the **CalendarPhone** scheme.

```sh
bash scripts/build-ios.sh
bash scripts/test-ios.sh -only-testing:CalendarPhoneTests
```

The command above runs logic tests. Running the full suite with `bash scripts/test-ios.sh` also exercises live weather and changes the simulator’s home screen. Use a disposable simulator for UI tests.

Physical devices require your own signing team and compatible bundle identifiers. The source build uses `net.moontool.MoonCalendar` and the `moon-calendar` URL scheme. Builds with different identifiers keep separate preferences.

## Data and privacy

Settings and an optional birth date stay on the device. Weather is optional. Searching for a city sends search text to Open-Meteo. Forecasts use the selected city's coordinates. The app does not request GPS access.

## License and sources

[MIT](LICENSE) covers the original software. Imported data and third-party services have separate terms.

- The [Hong Kong Observatory](https://www.hko.gov.hk/tc/gts/time/calendar/text/files/T2026c.txt) provides the lunar reference and solar terms. Local builds embed the imported table. Check permissions before sharing apps or archives.
- Holiday adjustments follow the [2026 State Council notice](https://www.beijing.gov.cn/zhengce/zhengcefagui/202511/t20251104_4258873.html).
- Weather and city search use [Open-Meteo](https://open-meteo.com/). Review its [terms and attribution requirements](https://open-meteo.com/en/terms). The free API is for non-commercial use.
