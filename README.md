# StockPulse（盘口脉冲 iOS 壳）

WKWebView 壳工程：加载「盘口脉冲」本地服务（默认 `http://192.168.1.100:8766`，可在 App 内 **长按任意空白处 1 秒** 修改服务器地址 / 切离线页）。
内置离线页（`StockPulse/resources/web/index.html`），首次安装未配置地址时显示离线界面。

## 云打包（GitHub Actions，免签名）
- 推送到 GitHub 后，Actions 自动跑 `ios.yml`：`xcodebuild -sdk iphoneos ARCHS=arm64 CODE_SIGNING_ALLOWED=NO` 编译 Release `.app`，打两个 IPA：
  - `StockPulse-unsigned.ipa`（未签名）
  - `StockPulse-adhoc.ipa`（`codesign -S -` ad-hoc 假签名，部分 TrollStore 固件更兼容）
- 在 Actions 运行页 → Artifacts 下载 `StockPulse-ipa` zip，解压即得。

## 本地/Xcode 构建
```bash
xcodebuild -project StockPulse.xcodeproj -scheme StockPulse -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO ARCHS=arm64 build
```

## 部署到 iPhone 13（TrollStore）
1. 电脑上启动服务：`python stock_pulse/server.py --host 0.0.0.0 --port 8766`（让手机能访问）。
2. 把 `StockPulse-unsigned.ipa` 传进 TrollStore 安装。
3. 首次打开长按空白处，把地址改成电脑的局域网 IP（例如 `http://192.168.1.100:8766`），保存即可。
4. 之后启动 Apps 自动打开上次地址；离线也能看内置页面（数据为空）。
