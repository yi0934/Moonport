这里收录了 Blender 建模与绑定脚本。游戏直接使用相邻 wok3d 目录中的 GLB 模型，无需安装 Blender。部分脚本会清空当前场景或覆盖导出的模型，请在项目副本和空白场景中操作。

## 陈伯与月港厨房

陈伯的人设参考图为 [chef_chen.png](../wok3d/title/chef_chen.png)。主菜单和片尾共用 [supper.png](../wok3d/title/supper.png)，剧情窗景使用 [master_window.png](../wok3d/title/master_window.png)。

从本目录用 Blender 5.3 重新生成模型，可指定一个单独的输出文件。

~~~sh
blender --background --factory-startup --python-exit-code 1 -P chen.py -- ./preview.glb
~~~

省略最后的输出参数会更新游戏目录中的 [chen.glb](../wok3d/chen.glb)。模型按动作拆成 Coat、Head、Eyes、Smile、Sleeve、Forearm 六个部件，颜色烘焙到顶点。游戏在 [chen_stage.gd](../wok3d/chen_stage.gd) 里组装角色，复用两侧袖子和小臂，挂接握持手模并驱动眨眼和笑容。直接打开 GLB 会看到各部件的局部原点，完整动作以师徒篇为准。

[atelier.gd](../wok3d/atelier.gd) 管理锅具和食材的画面材质。锅具按模型内的材质名区分铁、铜、木与瓷。食材按灶台保留独立的熟度颜色，米粒与面条共用 [food_paint.gdshaderinc](../wok3d/food_paint.gdshaderinc) 的明暗规则。

## 成品近景

在仓库根目录运行以下命令，重新生成米粒、五种蛋花、牛肉片和葱花。默认输出到 `wok3d`，命令末尾可加 `-- 目标目录` 单独预览。

~~~sh
blender --background --factory-startup --python-exit-code 1 -P WokLab/supper.py
~~~

装盘动作由 [rice.gd](../wok3d/rice.gd) 处理。[supper_light.gd](../wok3d/supper_light.gd) 根据实机米粒、面条和配菜落点计算遮挡，供食材和盘子共用。修改模型后请先用 Godot 重新导入，再检查表面颜色和摆盘。
