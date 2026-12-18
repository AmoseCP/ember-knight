# 星火骑士 · Ember Knight

《星火骑士》是一款原创像素横版平台游戏。穿过十二个区域，点亮 60 座信标。第 41–60 关开放菌语林、浮羽湾、冰穹和暮翼群岛，加入可乘坐的移动弹跳蘑菇、限时飞行和风柱。各关布局见 [PLAN.md](PLAN.md)。

## 开始游戏

[在线试玩](https://amosecp.github.io/ember-knight/) · [下载发行版](https://github.com/AmoseCP/ember-knight/releases/latest)

- **Godot 4.7.2** · 打开 `project.godot`，按 **F5** 运行项目。
- **Windows 64 位** · 双击 `release/windows/EmberKnight.exe`。游戏资源已内嵌在 EXE 中。
- **SteamOS / Steam Deck（x86_64）** · 从发行页下载 `EmberKnight-SteamOS-x86_64.tar.gz`。在 Steam Deck 上切换到桌面模式并解压，打开 Steam，选择「添加游戏 → 添加非 Steam 游戏」，浏览并添加 `EmberKnight.x86_64`，再返回游戏模式从库中启动。使用原生 Linux 可执行文件，兼容性工具保持默认。 [Steam Deck 桌面模式说明](https://help.steampowered.com/en/faqs/view/671A-4453-E8D2-323C)
- **浏览器** · 把 `release/web/` 整目录上传到静态站点，访问 `index.html`。在本机可以从项目根目录运行下面的命令，再打开 `http://localhost:8000`。浏览器需支持 WebGL 2，触屏设备可横屏游玩。

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory release/web
```

## 操作

| 操作 | 键盘 | 手柄 |
| --- | --- | --- |
| 移动 | A / D 或 ← / → | 方向键或左摇杆 |
| 跳跃 | 空格、W 或 ↑ | A |
| 暂停或继续 | Esc | 菜单键（Start / ≡） |
| 菜单确认 / 返回 | Enter / Esc | A / B |
| 重开本关 | R | 暂停后选择「重玩本关」 |

按住跳跃键可跳得更高。

标题画面、关卡选择和暂停界面均可切换简体中文与英文。每次通关会解锁下一关。语言、声音设置、解锁进度和每关金币纪录保存在设备本地。关卡内的青色信标是本次尝试的检查点。

关卡选择可在三页之间切换，也可按 Page Up / Page Down 或手柄 LB / RB。已有解锁进度和设置可继续使用。已通关第 40 关的存档可直接进入第 41 关。

第 21–40 关加入了可收集的符号砖、四种药水和 12 种水果。触碰符号砖获得金币，水果恢复一点生命，药水恢复两点。

第 41–60 关可站在移动菌盖上起跳，获得更高的弹跳。在带有飞行能量条的关卡，继续按住跳跃键可在起跳后扇动羽翼，松开即可下降。一次充能可飞约 1.6 秒，落地补满，飞入发亮的风柱也可恢复能量。

1.1.0 沿用之前的解锁进度和设置。重做后的地图单独记录金币成绩。

## 重新导出

在与项目版本匹配的 Godot 中安装正式导出模板，然后运行以下命令。项目已配置原创应用图标、Windows 图标和 Web 标签图标。Web 预设使用单线程模板。

```sh
mkdir -p release/web release/windows release/steamos
godot --headless --path . --editor --import --quit
godot --headless --path . --export-release Web release/web/index.html
godot --headless --path . --export-release "Windows Desktop" release/windows/EmberKnight.exe
godot --headless --path . --export-release SteamOS release/steamos/EmberKnight.x86_64
```

关卡布局在 `game/levels.gd`。角色、地形、音效、音乐和像素字体来自 CC0 素材包 [Brackeys’ Platformer Bundle](https://brackeysgames.itch.io/brackeys-platformer-bundle)。中文界面字库是 Noto Sans CJK SC 的子集，许可证见 [OFL-EmberSans.txt](assets/fonts/OFL-EmberSans.txt)。

扩展地图在 `game/expansion.gd` 和 `game/sky_trails.gd`，场景组合图块在 `game/atlas.gd`。导入项目后，可以运行 `godot --headless --path . --script res://tests/check_assets.gd`，单独核验第 21–40 关的图块、水果和平台造型，并测试第 21 关的字体、背景音乐与游戏音效。

运行 `godot --headless --path . --script res://tests/check_sky_trails.gd` 可检查菌盖载人和弹跳、飞行续航和风柱补能、第 60 关结算。

手动部署时，在 GitHub Actions 中选择 **Deploy playable release to Pages → Run workflow**，选择包含修复的分支。工作流会从该分支重新导出 Web 版。单独推送代码不会更新 Pages。

发布正式 GitHub Release 时上传本次重新导出的 `EmberKnight-Web.zip`。GitHub Actions 会将这份压缩包发布到 Pages。
