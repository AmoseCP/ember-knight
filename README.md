# 星火骑士 · Ember Knight

《星火骑士》是一款原创像素横版平台游戏。穿越苔原、幽洞、风岭和烬塔，点亮 20 座信标。20 张地图各有独立地形和路线，包括树冠分岔、竖井攀爬、峡谷吊桥、熔岩石柱和反向穿越。各关布局见 [PLAN.md](PLAN.md)。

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

发布正式 GitHub Release 时上传 `EmberKnight-Web.zip`。GitHub Actions 会将同一份 Web 构建发布到 Pages。
