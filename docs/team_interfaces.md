# 队友模块接口

## 1. 数据结构

### 场地 `scene`

```matlab
scene.domain          % x/y/z 上下界
scene.buildings(k)    % x0,x1,y0,y1,z0,z1,height
scene.occ             % 三维 logical 建筑占据网格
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

当前 A 侧基线版本用 `scene.occ` 做占据检测，撞到建筑后附着在建筑表面。
正式碰撞模块需要保留以下规则：

```text
输入：旧位置、新位置、scene、cfg
输出：是否碰撞、修正后的位置、终态
```

推荐下一步增加：

```matlab
[particles, hitInfo] = team_collision( ...
    particles, previousPositions, proposedPositions, scene, cfg);
```

但是接入前应先由 B/C 确认“贴附、滑移、反弹”的状态编码，避免每人各写一套。

## 5. 合并约定

- 每个模块一个函数文件，不直接修改 `step_particles.m`；
- 接口统一后，各自在独立 Git 分支开发；
- 提交前至少运行 `tests/run_smoke_tests.m`；
- 所有随机过程使用当前 `rng` 状态，不单独重置随机种子；
- 图形输出统一保存到 `figures/`；
- 不把生成的视频、`.mat` 和临时文件提交到 Git。
