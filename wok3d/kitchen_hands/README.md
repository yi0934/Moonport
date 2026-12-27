# 月港夜市的手模和抓握动作

[Godot XR Tools 的手部素材](https://github.com/GodotVR/godot-xr-tools/tree/6c6189bdfcdf855052ef1aeb9f3e0ec4c7a7eb60/addons/godot-xr-tools/hands)来自提交 `6c6189bdfcdf855052ef1aeb9f3e0ec4c7a7eb60`。原手模由 Miodrag Sejic（DigitalN8m4r3）制作，保留了[作者说明](About.md)和[手模的 CC0 声明](CC0.md)。手势数据保留[上游项目的 MIT 许可及版权声明](LICENSE-MIT.txt)。

游戏读取左右两份带指甲的蒙皮模型和一份手势数据，不需要安装 XR 插件或使用头显。沿用了每只手的 26 个骨骼节点，其中 19 个关节用于手势。针对本作缩短了部分指节，加厚了掌指，重新计算了绑定矩阵。顶点颜色的红通道控制指尖血色，绿通道标记指甲。

`kitchen_hand.gd` 把手掌放在器具的握点上。工具局部 X 轴沿着手柄指向尾端。玩家从手腕反解肘和肩，取料时五指错峰松开、收紧，并对相邻器具作近似接触修正。师傅复用相同模型，按舞台的比例、握点及动作单独驱动。

在游戏项目目录运行 `godot --headless --script res://kitchen_hand_test.gd` 可检查开合、取料、臂长、师傅连颠与剧情中的手势。美术源文件和离线重建步骤见 [WokLab/hands](../../WokLab/hands/README.md)。
