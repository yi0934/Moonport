# 再炒一锅 · 月港夜市

**Moonport · 师徒篇 · Godot 4.8**

2186 年的月港夜市，一口铁锅，一排等餐的客人。用鼠标把配菜拖进锅里，划散米饭、挑起面条，或者抓准时机来一次颠锅。顾客有自己的口味和耐心，收摊后可以研究手艺、解锁食材和扩建摊位。

## 下载和运行

1. 在仓库页面选择 **Code → Download ZIP**，解压整个项目。也可以执行 `git clone https://github.com/yi0934/Moonport.git`。
2. 用 **Godot 4.8 标准版**的项目管理器导入 [wok3d/project.godot](wok3d/project.godot)。首次打开需要等待模型、字体和音频导入完成。
3. 按 **F5** 运行。主菜单按 **1** 进入师徒篇，按 **2** 加载存档，按 **3** 自由炒制。也可以直接点击相应卡片。

已在 Windows x64 验证。直接运行使用 GDScript 模拟，保留炒饭、炒面、订单与经营玩法。想体验完整的米粒碰撞、软体面条和出锅物理，请按下方步骤编译原生扩展。运行游戏无需 Blender。

## 师徒篇《靠窗那口锅》

新开摊的前三晚，爷爷的大徒弟陈永和会回来搭把手。**01 师徒篇** 每次都从第 0 天备货开始，保留食材摆放习惯，按 Enter 进入第一夜。备货时返回菜单不影响原存档。实际开摊后，游戏会将原师徒篇保留为一份滚动备份。

**02 加载存档** 可继续师徒篇、夜市旧档或上一次师徒篇。继续备份并保存时，当前师徒进度会转为备份。存档保留开摊备菜或未完的收摊结算，锅内的即时状态不保存。

| 夜晚 | 玩家掌勺 | 陈师傅的安排 |
| --- | --- | --- |
| 第一天 | 先给小满炒一碗蛋炒饭 | 开场四锅同炒，示范三连颠，再让出靠窗的一号灶 |
| 第二天 | 同一道炒面，挑一位客人 | 接另一张单，收摊时两盘面一起亮相 |
| 第三天 | 试试校长的金筷挑战，也能让师傅代做 | 示范只用铲子翻底，按熟度调味 |

在自己的灶台空闲时，可以用两种方式跟师傅学做菜。

- **T 学这单**　先点客人，再按 T。点已经标有师傅灶号的客人会直接开始示范。师傅在独立的空锅里按这张单操作，备菜位置、食材和口味跟本次营业一致。看鼠标轨迹与下方按键提示，按 Tab 切换慢动作，按空格返回。示范、对话和选择期间营业计时与耐心暂停，示范不交单、不结账。
- **Y 看师傅**　放大正在营业的灶台，看师傅接单、换灶、下料和出餐。这个视角里时间照常走，再按 Y 返回。

选好客人后按 **H** 可以请求帮忙。前三晚亲手完成 1、2、2 单后，可继续接单，也可按 **B** 让师傅结清已经在做的单，提前收摊。个人经验和金筷徽章只计自己完成的单。第四天开摊时可再搭档一晚或独立经营。

## 第一锅

在备菜页按 Enter 开摊。点顾客的订单查看要求，按住 Z 倒油，在绿区松开。按 X 打蛋，按 F 下米饭或 G 下面，左右移动鼠标炒散，留意左侧的盐和酱油提示。出锅后点击顾客交餐。下料顺序由你决定，单用锅铲也能完成订单。

| 操作 | 按键或手势 |
| --- | --- |
| 倒油 | 按住 Z 或把油瓶拖入锅内，计时 0.35 到 0.65 秒松开。太早油少，太晚油多 |
| 鸡蛋、葱花 | X 每次打一颗，最多两颗。C 撒葱 |
| 主食 | F 米饭、G 面条，二选一 |
| 配菜、取消 | 第三排配菜用鼠标拖入锅里，锅外松开或右键取消。其他食材也可以拖入锅里 |
| 调整食材位置 | 按住食材约 0.4 秒，等食材晃动后拖到另一件食材或空位。松开自动保存，拖出备菜台或按 Esc 取消。换位期间火候和营业计时暂停 |
| 翻炒、挑面 | 左右滑动鼠标，往上滑挑面 |
| 调整火力 | 鼠标滚轮 |
| 颠锅 | 按住空格蓄力，瞄准判定区松开 |
| 盐、酱油 | 按住 Q 或 E 控制用量 |
| 撤回、出锅 | Backspace 撤回，Enter 出锅。未交餐时按 Backspace 回锅 |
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
godot --headless --path wok3d --script res://chen_test.gd
godot --headless --path wok3d --script res://chen_lesson_test.gd
godot --headless --path wok3d --script res://kitchen_hand_test.gd
```

- [wok3d](wok3d/) 包含主场景、玩法、着色器、测试和游戏启动所需的资源。师徒篇存档为 `user://window_shift.cfg`，备份为 `user://window_shift_previous.cfg`，夜市旧档为 `user://night_market.cfg`。
- [soft](soft/) 包含可选的原生物理扩展源码及 Godot 接口头文件。
- [WokLab](WokLab/) 包含 Blender 模型生成脚本。运行游戏直接读取仓库中的 GLB 文件。在仓库根目录执行 `blender --background --factory-startup --python-exit-code 1 -P WokLab/chen.py` 可重新生成师傅模型。
- 玩家与师傅共用[手部模型和握姿](wok3d/kitchen_hands/README.md)。翻炒、挑面和接锅时，手腕会跟随动作小幅弯曲。模型来源、许可和重建步骤见[手模制作说明](WokLab/hands/README.md)。
- 字体授权见 [OFL.txt](wok3d/OFL.txt)。Godot 接口头文件的许可声明保留在 [gdextension_interface.h](soft/gdextension_interface.h) 文件开头。
