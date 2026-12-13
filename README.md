# 启用 X 手势 (XGesture)

给 iPhone 8 / iOS 16.7.16 / RootHide Dopamine 用的越狱插件。

## 功能

- 禁用 Home 键物理按压（Touch ID 指纹解锁保留）
- 按下 Home 键不震动
- 显示底部小白条（Home Indicator）
- 启用 iPhone X 风格上滑手势（上滑回主屏、上滑悬停多任务）
- 锁屏隐藏“按下主屏幕按钮以解锁”，改为上滑解锁

## 怎么编译（GitHub Actions 云编译，无需 Mac）

1. 注册/登录 GitHub，新建一个仓库（Public 或 Private 都行，Public 不消耗免费额度）。
2. 把 `xgesture` 文件夹里的**全部文件**（含隐藏的 `.github` 文件夹）上传到仓库根目录。
   - 网页端上传无法带上 `.github`，建议用 GitHub Desktop 或命令行 `git`：
     ```
     git init
     git add .
     git commit -m "init"
     git branch -M main
     git remote add origin https://github.com/你的用户名/仓库名.git
     git push -u origin main
     ```
3. 打开仓库的 **Actions** 标签页，等 `Build XGesture` 跑完（约 3-5 分钟）。
4. 点进最新一次运行，页面底部 **Artifacts** 下载 `XGesture-deb`，解压得到 `.deb`。

## 怎么安装

1. 把 `.deb` 传到手机（AirDrop / 微信文件传输 / Filza 局域网都行）。
2. 用 **Filza** 打开 → 用 Sileo 安装；或直接在 Sileo 里「本地安装」。
3. 装完 **重启一次 SpringBoard**（或重启手机后重新越狱）。
4. 如果之前装过 HomeGesture 之类的同类插件，**先卸载**，否则两套 hook 会打架。

## 注意

- 这是 RootHide 打包方案（`THEOS_PACKAGE_SCHEME = roothide`），只适用于 RootHide / Dopamine RootHide 环境。
- 半完美越狱：插件若导致异常，重启手机即回到原生系统，Home 键自动恢复，不会变砖。
- `Tweak.xm` 里第 5 段 `BSPlatform` 的 hook 如果导致异常（比如某些界面错乱），把它注释掉再编一次即可。
- 手指按压 Home 键时如果仍有轻微震动，说明 `SBHomeHardwareButton` 的初始化钩子没命中当前版本，需要按实际类名微调。
