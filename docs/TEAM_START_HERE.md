# 组员从这里开始

仓库：

```text
https://github.com/sailan-huang/matlab20-lpdm
```

## 1. 先运行现有版本

要求：MATLAB R2024a 或兼容版本，不需要额外工具箱。

```bash
git clone https://github.com/sailan-huang/matlab20-lpdm.git
cd matlab20-lpdm
```

在 MATLAB 中执行：

```matlab
startup
main
run("tests/run_smoke_tests.m")
run("tests/run_extended_checks.m")
```

正常结果：

- 32,000 粒子完整模拟能够跑通；
- 质量守恒误差接近机器精度；
- 基础测试 5 项、扩展测试 6 项全部通过；
- `figures/` 生成三维场景、浓度切面、垂直剖面、监测点和质量图。

## 2. 当前完成到哪一步

已完成：

- 三维城市建筑场景与占据网格；
- 点源、线源、面源参数化；
- 基础 LPDM、AR(1) 湍流和干沉降；
- 精确线段/建筑包围盒碰撞；
- 10 分钟移动平均浓度；
- 多高度切面、垂直剖面、虚拟监测点；
- 质量守恒、可复现性和粒子数收敛实验；
- 风、雨、碰撞模块的统一接入与输出校验。

当前风场和降雨清除仍是可运行基线，需要风场和降雨负责人替换成正式模型。

## 3. 风场负责人

在 `src/` 新建 `team_wind_field.m`：

```matlab
function [uMean, vMean, wMean] = team_wind_field(x, y, z, cfg)
```

要求：

- 输入输出都是与粒子逐项对应的数组；
- 单位：位置 m，速度 m/s；
- 包含背景风廓线，并尽量加入街道通道、建筑迎风绕流或背风尾流；
- 不修改 `cfg`；
- 输出必须有限，且不能改变数组元素数量。

在场景配置中接入：

```matlab
cfg.modules.windField = "team_wind_field";
```

提交前至少验证：

- 静风、常规风和强风；
- 不同风向；
- 无风速数据或退化参数下结果仍保持有限；
- 质量守恒不受影响。

## 4. 降雨负责人

在 `src/` 新建 `team_rain_clearance.m`：

```matlab
function clearanceRate = team_rain_clearance(t, cfg)
```

返回值必须是一个有限、非负的标量，单位为 1/s。

在场景配置中接入：

```matlab
cfg.modules.rainClearance = "team_rain_clearance";
```

如果实现雨区、雨滴捕获效率、粒径依赖等空间分布，请在模块中先转换为当前
粒子位置对应的清除率；如果必须改为逐粒子概率矩阵，请先提出接口变更，
不要直接修改粒子推进核心。

提交前至少验证：

- 雨前、雨中、雨后；
- 小雨、大雨；
- 关闭降雨时结果与无雨基线一致；
- 降雨清除质量仍被正确记账。

## 5. 碰撞与可视化负责人

碰撞模块接口见 [team_interfaces.md](team_interfaces.md)。

新模块必须在 `src/` 中实现，并把函数名配置为：

```matlab
cfg.modules.collision = "team_collision";
```

必须保留以下输出字段：

```matlab
info.hit
info.deposit
info.hitTime
info.normal
info.buildingId
```

若要增加真实建筑多边形、墙面滑移、反弹或碰撞概率，应在独立模块中完成。
可视化改进也应新增绘图函数，不修改粒子状态更新公式。

## 6. Git 协作方式

每个人从 `main` 新建自己的分支：

```bash
git switch main
git pull
git switch -c feat/wind-field
```

提交：

```bash
git add .
git commit -m "feat: add building-aware wind field"
git push -u origin feat/wind-field
```

然后在 GitHub 发起 Pull Request，不要直接修改 `main`。

合并前必须：

- 运行两套测试；
- 确认浓度和质量结果没有异常；
- 写清接口、参数和物理假设；
- 不提交 `results/*.mat`、临时视频或个人信息。

## 7. 代码地图

| 路径 | 作用 |
|---|---|
| `main.m` | 一键完整运行并生成全部图片 |
| `config/lpdm_default_config.m` | 物理参数、场景和模块切换 |
| `src/run_simulation.m` | 模拟主循环、质量记录和时间平均 |
| `src/step_particles.m` | 粒子更新流程及模块调用 |
| `src/make_scene.m` | 虚拟或 CSV 建筑场景 |
| `src/make_sources.m` | 点源、线源、面源 |
| `src/resolve_building_collision.m` | 精确碰撞基线模块 |
| `src/compute_concentration.m` | 粒子质量到浓度网格 |
| `tests/` | 基础与扩展验收测试 |
| `experiments/` | 情景组合与粒子数收敛实验 |
| `docs/team_interfaces.md` | 字段、单位和模块接口 |
