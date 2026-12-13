# 20组三维城市污染物扩散模型

这是第 20 组 MATLAB 工程的 A 侧整合骨架，重点实现：

- 三维城市建筑场景；
- 基础拉格朗日粒子扩散模型；
- 点源、线源、面源统一参数化；
- 质量统计、浓度切面、三维可视化和工程化代码结构；
- 为队友的风场、降雨场和建筑碰撞改进预留替换接口。

当前版本不需要额外工具箱，使用 MATLAB R2024a 的基础功能即可运行。

默认使用 32,000 个粒子，浓度结果默认采用 10 分钟移动平均，并使用可配置的
三维高斯核做可视化平滑。粒子质量守恒始终在平滑前核对。

## 组员从这里开始

组员只需阅读 [docs/TEAM_START_HERE.md](docs/TEAM_START_HERE.md)，即可完成：

- 克隆并运行项目；
- 找到风场、降雨和碰撞模块的接入位置；
- 建立自己的 Git 分支；
- 运行验收测试；
- 提交 Pull Request。

仓库地址：

```text
https://github.com/sailan-huang/matlab20-lpdm
```

当前示例结果：

![三维场景](figures/demo_scene.png)

![多高度浓度切面](figures/demo_z_panels.png)

![雨强、风速与干湿沉降](figures/rain_wind_deposition_actual.png)

## 最终交互版代码

组内最终 MATLAB 交互程序位于 [run_lpdm.m](run_lpdm.m)，包含：

- GUI 参数控制；
- 点源、线源和面源释放；
- 建筑绕流、尾流与碰撞；
- Marshall-Palmer 雨滴谱；
- 干沉降、湿清除、质量账本和沉降通量图。

最终代码的环境与沉降图为 [rain_wind_deposition_actual.png](figures/rain_wind_deposition_actual.png)。
四个面板分别给出雨强时间过程、风速时间过程、累计干沉降浓度和累计湿沉降浓度。
曲线由 [run_lpdm_actual_export.m](experiments/run_lpdm_actual_export.m)
逐粒子运行最终物理循环后直接导出，保留建筑碰撞、随机释放、湿沉降下落和出界。

重新生成：

```matlab
run_lpdm_actual_export(1200)
run("experiments/plot_actual_lpdm_deposition.m")
```

如果只需要一个不依赖仓库其他函数的独立脚本，可直接运行：

```matlab
plot_rain_wind_deposition_final
```

## 快速运行

在 MATLAB 中把当前文件夹切换到此目录，然后执行：

```matlab
startup
main
```

`main` 会完成一次完整模拟，并生成：

- `figures/demo_scene.png`
- `figures/demo_z2_concentration.png`
- `figures/demo_z_panels.png`
- `figures/demo_vertical_section.png`
- `figures/demo_monitors.png`
- `figures/demo_mass_balance.png`
- `results/latest_result.mat`

运行自动化检查：

```matlab
run("tests/run_smoke_tests.m")
```

命令行也可以直接运行：

```powershell
matlab -batch "cd('项目所在目录\matlab20_group'); startup; main"
```

## 当前模型链路

```text
配置
  -> 生成城市建筑和占据网格
  -> 生成点源/线源/面源
  -> 分配粒子、出生时间和代表质量
  -> 风速 + 湍流 + 浮力 + 干沉降
  -> 精确线段/建筑包围盒碰撞与边界处理
  -> 降雨湿沉降
  -> 质量记账、10 分钟移动平均和浓度网格
  -> 三维场景/多高度切面/垂直剖面/监测点/质量图
```

当前风场和降雨清除仍是可替换基线版本，用于保证整个工程先跑通。
建筑碰撞已经拆成独立模块，并使用线段与建筑包围盒精确求交。
队友的正式模型接入后，不需要改写粒子出生、质量统计和可视化代码。

## 关键数据结构

所有对象先使用 `struct + 数组`，不急着写 `classdef`：

- `scene.occ`：三维建筑占据网格；
- `scene.buildings`：建筑轴对齐包围盒；
- `sources(k)`：污染源类型、位置、源强和粒子份额；
- `particles`：位置、质量、出生时间、来源、状态和湍流分量；
- `results.concentration`：每个输出时刻的三维质量浓度网格。

粒子状态编码：

| 状态 | 含义 |
|---:|---|
| 0 | 尚未释放 |
| 1 | 空中运动 |
| 2 | 附着在建筑表面 |
| 3 | 地面干沉降 |
| 4 | 降雨清除 |
| 5 | 离开计算域或寿命结束 |

## 可切换场景

```matlab
cfg = lpdm_default_config("point_only");
cfg = lpdm_default_config("demo");
cfg = lpdm_default_config("rain_all_sources");
cfg = lpdm_default_config("strong_wind");
cfg = lpdm_default_config("no_buildings");
```

所有物理参数都在 `config/lpdm_default_config.m` 中集中设置。固定随机种子，
因此相同配置可以复现相同结果。

## 导入建筑轮廓

默认是规则虚拟街区。若已整理好轴对齐建筑体块，可改用 CSV：

```matlab
cfg = lpdm_default_config("demo");
cfg.scene.mode = "footprints";
cfg.scene.footprintFile = "data\buildings.csv";
```

CSV 必须包含 `x0,x1,y0,y1`，并包含 `z1` 或 `height`；可选 `z0`。
坐标单位为米。非轴对齐轮廓建议在导入前拆成若干轴对齐体块，或者同时替换碰撞模块。

## 队友接口

详见 `docs/team_interfaces.md`。风场函数的输入输出已确定，正式风场只需实现：

```matlab
[uMean, vMean, wMean] = team_wind_field(x, y, z, cfg)
```

降雨模块只需实现：

```matlab
clearanceRate = team_rain_clearance(t, cfg) % 单位 1/s
```

然后在配置中修改 `cfg.modules.windField` 或 `cfg.modules.rainClearance`。

碰撞模块：

```matlab
[positions, info] = team_collision( ...
    previousPositions, proposedPositions, scene, cfg);
```

接口通过 `cfg.modules.collision` 切换。当前内置
`resolve_building_collision`，支持贴附、滑移、反弹和混合响应。

## 代码边界

本工程属于 A 侧整合和基础程序，不替代以下队友工作：

- B/C 的正式数据结构设计；
- E/F 对正式碰撞参数和更复杂建筑几何的进一步扩展；
- 队友的正式风场、降雨场公式；
- 最终报告和 PPT。
