# 队友模块接口

## 1. 数据结构

### 场地 `scene`

```matlab
scene.domain          % x/y/z 上下界
scene.buildings(k)    % x0,x1,y0,y1,z0,z1,height
scene.occ             % 三维 logical 建筑占据网格
scene.buildingId      % 占据网格到建筑编号的映射
scene.cellSize        % 占据网格分辨率，单位 m
scene.mesh            % 可视化用 vertices/faces
```

### 污染源 `sources(k)`

统一字段：

```matlab
index, name, type, rate, startTime, stopTime, share, color
position, start, end, width, height, bounds, exitVelocity
```

`type` 可取 `"point"`、`"line"`、`"area"`。无效字段保留为空，
避免 MATLAB struct array 字段不一致。

### 粒子 `particles`

```matlab
x, y, z                 % 位置，m
u, v, w                 % 粒子附加速度，m/s
turbU, turbV, turbW     % 湍流速度分量，m/s
birthTime, age          % s
mass                    % 单粒子代表质量，g
sourceId                % 来源编号
state                   % 0-5，含义见 README
```

## 2. 风场模块

输入和输出都按粒子逐个对应，必须支持数组：

```matlab
function [uMean, vMean, wMean] = team_wind_field(x, y, z, cfg)
```

- `x/y/z`：米；
- `uMean/vMean/wMean`：平均风分量，米每秒；
- 不得修改 `cfg`；
- 建筑绕流、尾流和稳定度修正都应封装在此函数；
- 将 `cfg.modules.windField` 改成函数名字符串即可接入。

## 3. 降雨清除模块

```matlab
function clearanceRate = team_rain_clearance(t, cfg)
```

- `t`：当前模拟时间，s；
- 返回值：湿清除系数，1/s；
- 模块内部负责雨区、起止时间、雨强和捕获效率；
- 将 `cfg.modules.rainClearance` 改成函数名字符串即可接入。

目前代码用以下概率清除空中粒子：

```matlab
pWet = 1 - exp(-clearanceRate * dt);
```

如果队友采用“逐雨滴碰撞”方案，应先在模块内部换算成等效清除率，
或者与 A 侧一起把接口改成返回逐粒子概率矩阵。

## 4. 建筑碰撞模块

碰撞已经从 `step_particles.m` 中独立，并由
`cfg.modules.collision` 指定函数：

```matlab
[positions, info] = resolve_building_collision( ...
    previousPositions, proposedPositions, scene, cfg);
```

输入：

- `previousPositions`：N×3，子步起点；
- `proposedPositions`：N×3，子步终点；
- `scene.buildings`：轴对齐建筑包围盒；
- `scene.buildingId`：占据网格到建筑编号的映射。

输出：

- `positions`：N×3，碰撞修正后的位置；
- `info.hit`：N×1，是否发生接触；
- `info.deposit`：N×1，是否转为建筑表面附着；
- `info.hitTime`：N×1，首次接触在子步中的比例位置；
- `info.normal`：N×3，接触面外法向；
- `info.buildingId`：N×1，接触建筑编号。

内置模块支持：

- `stick`：全部贴附；
- `slide`：沿墙面滑移；
- `reflect`：按恢复系数反弹；
- `mixed`：按概率贴附、滑移或反弹。

接入新模块时只改 `cfg.modules.collision`，不得修改核心粒子推进循环。

## 5. 建筑轮廓导入

`cfg.scene.mode = "footprints"` 时，`make_scene` 从
`cfg.scene.footprintFile` 指向的 CSV 读取建筑体块。

CSV 列为：

```text
x0,x1,y0,y1,z0,z1
```

其中 `z0` 可省略，`z1` 也可以用 `height` 替代。当前导入器只支持轴对齐体块。

## 6. 合并约定

- 每个模块一个函数文件，不直接修改 `step_particles.m`；
- 接口统一后，各自在独立 Git 分支开发；
- 提交前至少运行 `tests/run_smoke_tests.m`；
- 所有随机过程使用当前 `rng` 状态，不单独重置随机种子；
- 图形输出统一保存到 `figures/`；
- 不把生成的视频、`.mat` 和临时文件提交到 Git。
