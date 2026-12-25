# 再炒一锅 · 月港夜市

**Moonport · V2.9.11 · Godot 4.8**

2186 年的月港夜市，一口铁锅，一排等餐的客人。用鼠标把配菜拖进锅里，划散米饭、挑起面条，或者抓准时机来一次颠锅。顾客有自己的口味和耐心，收摊后可以研究手艺、解锁食材和扩建摊位。

## 下载和运行

1. 在仓库页面选择 **Code → Download ZIP**，解压整个项目。也可以执行 `git clone https://github.com/yi0934/Moonport.git`。
2. 用 **Godot 4.8 标准版**的项目管理器导入 [wok3d/project.godot](wok3d/project.godot)。首次打开需要等待模型、字体和音频导入完成。
3. 按 **F5** 运行。主菜单按 **1** 练习，按 **2** 开摊，按 **3** 自由炒制。

已在 Windows x64 验证。直接运行使用 GDScript 模拟，保留炒饭、炒面、订单与经营玩法。想体验完整的米粒碰撞、软体面条和出锅物理，请按下方步骤编译原生扩展。运行游戏无需 Blender。

## 第一锅

在备菜页按 Enter 开摊。点顾客的订单查看要求，按住左键把油、鸡蛋和米饭依次拖入锅中。左右移动鼠标炒散，留意左侧的盐和酱油提示。出锅后点击顾客交餐。下料顺序由你决定，单用锅铲也能完成订单。

| 操作 | 按键或手势 |
| --- | --- |
| 加料、取消 | 左键拖到锅内松开，在锅外松开取消 |
| 翻炒、挑面 | 左右滑动鼠标，往上滑挑面 |
| 调整火力 | 鼠标滚轮 |
| 颠锅 | 按住空格蓄力，瞄准判定区松开 |
| 盐、酱油 | 按住 Q 或 E 控制用量 |
| 撤回、出锅 | Z、Enter |
| 切换轻松营业 | 第四天起在备菜页按 Tab |

## 完整物理模拟 · Windows x64

关闭游戏和编辑器，准备 **Zig 0.13.0**。在仓库根目录运行以下命令。如果 Zig 不在 PATH 里，给脚本传入 `zig.exe` 的完整路径作为第一个参数。

```bat
.\build-physics.cmd
```

脚本用 C++17 编译 [soft/rope.cpp](soft/rope.cpp)，在本机生成 `wok3d/rope.dll` 和 `wok3d/rope.gdextension`。重新打开 Godot 项目即可加载。要恢复脚本模式，关闭编辑器后移除这两个生成文件，再重新导入项目。

## 命令行验证

以下命令在仓库根目录执行，假设 Godot 4.8 已加入 PATH 并命名为 `godot`。普通试玩在导入后执行 `godot --path wok3d`。

```sh
godot --headless --path wok3d --import
godot --headless --path wok3d --script res://mouse_test.gd
godot --headless --path wok3d --script res://weekly_curve_test.gd
```

- [wok3d](wok3d/) 包含主场景、玩法、着色器、测试和游戏启动所需的资源。存档位于 `user://night_market.cfg`。
- [soft](soft/) 包含可选的原生物理扩展源码及 Godot 接口头文件。
- [WokLab](WokLab/) 包含 Blender 模型生成脚本。运行游戏直接读取仓库中的 GLB 文件。
- 字体授权见 [OFL.txt](wok3d/OFL.txt)。Godot 接口头文件的许可声明保留在 [gdextension_interface.h](soft/gdextension_interface.h) 文件开头。
