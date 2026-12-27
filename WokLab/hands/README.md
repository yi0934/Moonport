# 重建手模和握姿

本目录用于美术制作。游戏直接使用 [kitchen_hands](../../wok3d/kitchen_hands/) 内的结果。运行游戏无需 Python。

使用 Python 3.10 或更新版本，在独立环境安装 NumPy 和 SciPy。运行 `python fit.py` 会重写 `cook_l.gltf`、`cook_r.gltf` 和 `kitchen_poses.gd`。重新导入 Godot 工程后运行手部测试。不同版本的数值库可能导致拟合结果有微小差异。

- `source/Hand_Nails_*.gltf` 是 [Godot XR Tools 该版本的原始手模](https://github.com/GodotVR/godot-xr-tools/tree/6c6189bdfcdf855052ef1aeb9f3e0ec4c7a7eb60/addons/godot-xr-tools/hands/model)，作者为 Miodrag Sejic（DigitalN8m4r3）。参见 [CC0 声明](../../wok3d/kitchen_hands/CC0.md)和[作者说明](../../wok3d/kitchen_hands/About.md)。
- `source/rot.json` 存放同版本左右手的九个参考手势。数据来自 Godot 逐关节读取各 Animation 资源首帧得到的局部四元数，按 x、y、z、w 排列。参见[上游 MIT 许可和版权声明](../../wok3d/kitchen_hands/LICENSE-MIT.txt)。
- `shape.py` 针对该版本模型的缓冲区布局，修改骨段长度、蒙皮顶点、逆绑定矩阵和颜色遮罩。
- `fit.py` 用蒙皮表面拟合柄、蛋、蛋壳的近似形状。调整末尾 options 中的半径时使用毫米。右手的拟合结果在游戏中镜像到左手。厨具尺寸和手模型缩放要一起核对。

师傅的身体、袖子和前臂由上级目录的 `chen.py` 在 Blender 中生成。师傅的双手由 Godot 加载，在 `chen_stage.gd` 里对齐器具。
