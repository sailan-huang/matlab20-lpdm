function run_lpdm()
    clc; close all;
    
    % ================= 1. 构建 UI 界面 =================
    fig = uifigure('Name', '拉格朗日粒子扩散：全物理引擎交互版（修正版）', 'Position', [50 50 1400 800]);
    fig.UserData.isPaused = false;
    fig.UserData.isReset = false;
    
    % 左侧：3D 绘图区
    ax3d = uiaxes(fig, 'Position', [20 100 850 670]);
    ax3d.XLabel.String = 'x (m)'; ax3d.YLabel.String = 'y (m)'; ax3d.ZLabel.String = 'z (m)';
    view(ax3d, -35, 35); axis(ax3d, 'equal'); grid(ax3d, 'on');
    xlim(ax3d, [0 800]); ylim(ax3d, [0 600]); zlim(ax3d, [0 200]);
    colormap(ax3d, turbo);
    hold(ax3d, 'on');
    
    % 右侧：控制面板
    panel = uipanel(fig, 'Title', '交互控制', 'Position', [900 100 480 670], 'FontWeight', 'bold');
    
    % 雨强滑块
    uilabel(panel, 'Position', [20 630 200 20], 'Text', '雨强 R (mm/h)');
    sldRain = uislider(panel, 'Position', [20 610 300 3], 'Limits', [0 50], 'Value', 0);
    lblRain = uilabel(panel, 'Position', [350 600 50 20], 'Text', '0', 'FontWeight', 'bold');
    
    % 风速滑块
    uilabel(panel, 'Position', [20 550 200 20], 'Text', '风速 U10 (m/s)');
    sldWind = uislider(panel, 'Position', [20 530 300 3], 'Limits', [0.5 10], 'Value', 3.5);
    lblWind = uilabel(panel, 'Position', [350 520 50 20], 'Text', '3.5', 'FontWeight', 'bold');
    
    % ================= 【补齐2】风向滑块 =================
    uilabel(panel, 'Position', [20 470 200 20], 'Text', '风向 (度)');
    sldDir = uislider(panel, 'Position', [20 450 300 3], 'Limits', [0 360], 'Value', 0);
    lblDir = uilabel(panel, 'Position', [350 440 50 20], 'Text', '0', 'FontWeight', 'bold');
    
    % 按钮
    btnPause = uibutton(panel, 'Text', '暂停', 'Position', [20 380 120 40]);
    btnPause.ButtonPushedFcn = @(btn,event) togglePause(btn, fig);
    btnReset = uibutton(panel, 'Text', '重置', 'Position', [160 380 120 40]);
    btnReset.ButtonPushedFcn = @(btn,event) requestReset(fig);
    
    % 状态文本
    lblStatus = uilabel(panel, 'Position', [20 300 400 70], 'Text', '', 'FontSize', 12, 'FontWeight', 'bold');
    
    % ================= 【补齐5】干湿沉降分离绘图区 (保留通量输出) =================
    axSettleDry = uiaxes(panel, 'Position', [20 160 190 120]);
    title(axSettleDry, '干沉降通量'); axSettleDry.XTick = []; axSettleDry.YTick = [];
    axSettleDry.Color = 'k'; colormap(axSettleDry, hot);
    hSettleDry = imagesc(axSettleDry, zeros(30, 40)); axis(axSettleDry, 'image'); clim(axSettleDry, [0 0.01]); 
    cbDry = colorbar(axSettleDry); cbDry.Label.String = 'g/(m^2·s)';
    
    axSettleWet = uiaxes(panel, 'Position', [230 160 190 120]);
    title(axSettleWet, '湿沉降通量'); axSettleWet.XTick = []; axSettleWet.YTick = [];
    axSettleWet.Color = 'k'; colormap(axSettleWet, cool);
    hSettleWet = imagesc(axSettleWet, zeros(30, 40)); axis(axSettleWet, 'image'); clim(axSettleWet, [0 0.01]); 
    cbWet = colorbar(axSettleWet); cbWet.Label.String = 'g/(m^2·s)';
    
    % 小图 3：清除比例
    axCurve = uiaxes(panel, 'Position', [20 20 400 120]);
    title(axCurve, '清除占比 (%)'); xlabel(axCurve, 't (s)'); ylabel(axCurve, '%');
    hold(axCurve, 'on'); grid(axCurve, 'on'); xlim(axCurve, [0 1200]); ylim(axCurve, [0 100]);
    hCurveWet = plot(axCurve, nan, nan, 'b-', 'LineWidth', 2);
    hCurveDry = plot(axCurve, nan, nan, 'r-', 'LineWidth', 2);
    legend(axCurve, {'湿沉降', '干沉降'}, 'Location', 'northwest');

    % ================= 2. 物理参数与场景初始化 =================
    cfg.dt = 1.0; cfg.tEnd = 1200; % 拉长到 1200 秒
    cfg.wind.alpha = 0.25; cfg.wind.zRef = 10;
    
    % 生成建筑群
    buildings = [];
    for i=1:6
        for j=1:5
            x0 = 100 + (i-1)*100; x1 = x0 + 50;
            y0 = 100 + (j-1)*100; y1 = y0 + 50;
            buildings = [buildings; x0, x1, y0, y1, 0, 30+40*rand()];
        end
    end
    for b = 1:size(buildings,1)
        drawBuilding(ax3d, buildings(b,:));
    end
    
    % 源定义
    stack_pos = [50, 300]; stack_H = 80; stack_R = 4;
    road_x = 160; road_width = 20; road_y_min = 80; road_y_max = 280;
    area_x = [300, 600]; area_y = [300, 550];
    
    [X_cyl, Y_cyl, Z_cyl] = cylinder(stack_R, 30);
    surf(ax3d, X_cyl + stack_pos(1), Y_cyl + stack_pos(2), Z_cyl * stack_H, 'FaceColor', [0.3 0.3 0.3], 'EdgeColor', 'none');
    patch(ax3d, 'XData', [road_x-road_width/2, road_x+road_width/2, road_x+road_width/2, road_x-road_width/2], ...
          'YData', [road_y_min, road_y_min, road_y_max, road_y_max], 'ZData', [0.5 0.5 0.5 0.5], 'FaceColor', [0.4 0.4 0.4], 'EdgeColor', 'none');
    patch(ax3d, 'XData', [area_x(1), area_x(2), area_x(2), area_x(1)], 'YData', [area_y(1), area_y(1), area_y(2), area_y(2)], 'ZData', [0.5 0.5 0.5 0.5], 'FaceColor', [0.2 0.8 0.2], 'EdgeColor', 'none', 'FaceAlpha', 0.4);
    
    % Langevin
    TL = [8, 8, 5]; sigma0 = [0.8, 1.5, 0.8];
    rho = exp(-cfg.dt ./ TL); noiseScale = sigma0 .* sqrt(1 - rho.^2);
    
    % 粒子池与账本
    MaxNp = 50000;
    p.pos = zeros(MaxNp,3); p.up = zeros(MaxNp,3); p.state = zeros(MaxNp,1); 
    p.dp = zeros(MaxNp,1); p.age = zeros(MaxNp,1); p.type = zeros(MaxNp,1);
    p.mass = zeros(MaxNp,1); 
    active = 0; M_emit=0; M_dry=0; M_wet=0; M_exit=0;
    
    timeHistory = []; wetHistory = []; dryHistory = [];
    settleGrid_dry = zeros(30, 40); settleGrid_wet = zeros(30, 40); 
    
    hParticles_air = scatter3(ax3d, nan, nan, nan, 12, 'filled', 'MarkerFaceAlpha', 0.8);
    hParticles_dry = scatter3(ax3d, nan, nan, nan, 15, 'r', 'filled', 'MarkerFaceAlpha', 0.9);
    hParticles_wet = scatter3(ax3d, nan, nan, nan, 15, [0 0.6 0], 'filled', 'MarkerFaceAlpha', 0.9);
    
    lastR = -1; Lambda = 0; Vw = 4.0;
    
    % 固定降雨起止时间 (文档窗口)
    t_rain_start = 200; t_rain_end = 800;

    % ================= 3. 主循环 =================
    it = 1;
    while it <= cfg.tEnd / cfg.dt
        while fig.UserData.isPaused
            drawnow; pause(0.1);
        end
        if fig.UserData.isReset
            fig.UserData.isReset = false;
            it = 1; active = 0; M_emit=0; M_dry=0; M_wet=0; M_exit=0;
            timeHistory=[]; wetHistory=[]; dryHistory=[];
            settleGrid_dry = zeros(30,40); settleGrid_wet = zeros(30,40);
            clim(axSettleDry, [0 0.01]); clim(axSettleWet, [0 0.01]); 
            set(hParticles_air, 'XData', nan, 'YData', nan, 'ZData', nan);
            set(hParticles_dry, 'XData', nan, 'YData', nan, 'ZData', nan);
            set(hParticles_wet, 'XData', nan, 'YData', nan, 'ZData', nan);
            continue;
        end
        
        t = (it-1) * cfg.dt;
        R = sldRain.Value; U10 = sldWind.Value; windDir = sldDir.Value;
        lblRain.Text = num2str(R); lblWind.Text = num2str(U10); lblDir.Text = num2str(windDir);
        
        if R ~= lastR && R > 0
            [Lambda, Vw] = calc_rain_params_gui(R, 1.0);
            lastR = R;
        elseif R == 0
            Lambda = 0;
        end
        
        % 排放粒子 (补齐动态质量)
        n_p = 10; n_l = 15; n_a = 15; n_new = n_p + n_l + n_a;
        if active + n_new <= MaxNp
            % 【补齐1】动态质量分配：Q_j * dt / N_j
            % 假设点源强度 1 g/s, 线源 1.5 g/s, 面源 1.5 g/s
            mass_p = 1.0 * cfg.dt / n_p;
            mass_l = 1.5 * cfg.dt / n_l;
            mass_a = 1.5 * cfg.dt / n_a;
            
            % 点源
            idx1 = active+1; idx2 = active+n_p;
            ang = 2*pi*rand(n_p,1); r = stack_R * sqrt(rand(n_p,1));
            p.pos(idx1:idx2,1) = stack_pos(1) + r.*cos(ang); p.pos(idx1:idx2,2) = stack_pos(2) + r.*sin(ang); p.pos(idx1:idx2,3) = stack_H;
            p.type(idx1:idx2) = 1; p.state(idx1:idx2) = 1; p.age(idx1:idx2) = 0; p.mass(idx1:idx2) = mass_p;
            
            % 线源
            idx1 = idx2+1; idx2 = idx1+n_l-1;
            p.pos(idx1:idx2,1) = road_x + road_width*(rand(n_l,1)-0.5); 
            p.pos(idx1:idx2,2) = road_y_min + (road_y_max - road_y_min) * rand(n_l,1); 
            p.pos(idx1:idx2,3) = 1.0;
            p.type(idx1:idx2) = 2; p.state(idx1:idx2) = 1; p.age(idx1:idx2) = 0; p.mass(idx1:idx2) = mass_l;
            
            % 面源
            idx1 = idx2+1; idx2 = idx1+n_a-1;
            p.pos(idx1:idx2,1) = area_x(1) + (area_x(2)-area_x(1))*rand(n_a,1); p.pos(idx1:idx2,2) = area_y(1) + (area_y(2)-area_y(1))*rand(n_a,1); p.pos(idx1:idx2,3) = 1 + 5*rand(n_a,1);
            p.type(idx1:idx2) = 3; p.state(idx1:idx2) = 1; p.age(idx1:idx2) = 0; p.mass(idx1:idx2) = mass_a;
            
            p.dp(active+1:idx2) = 0.1 + 19.9 * rand(n_new,1); 
            M_emit = M_emit + sum(p.mass(active+1:idx2));
            active = idx2;
        end
        
        % 物理更新
        for i = 1:active
            if p.state(i) == 2 || p.state(i) == 4, continue; end
            x0 = p.pos(i,:);
            
            % 【补齐2 & 3】风场计算 + 尾流取max
            [u_mean, v_mean, sigma_enh] = calc_wind_with_buildings(x0(1), x0(2), x0(3), buildings, U10, windDir, cfg.wind.alpha);
            
            p.up(i,:) = rho .* p.up(i,:) + noiseScale .* sigma_enh .* randn(1,3);
            
            if p.state(i) == 1
                p.age(i) = p.age(i) + cfg.dt;
                dz_rise = 0;
                if p.type(i) == 1 
                    w_b0 = 5.0 * sqrt(max(0, 1 - 293 / 373));
                    dz_rise = w_b0 * 12 * exp(-p.age(i)/12) * (1 - exp(-cfg.dt/12));
                end
                Vd = 0.002 * (p.dp(i)^2) / 100; 
                U = u_mean + p.up(i,1); V = v_mean + p.up(i,2); W = p.up(i,3) + dz_rise/cfg.dt - Vd; 
                
                % 【补齐4】降雨时空窗口
                if R > 0 && t >= t_rain_start && t <= t_rain_end
                    Pcap = 1 - exp(-Lambda * cfg.dt);
                    if rand() < Pcap, p.state(i) = 3; end
                end
            elseif p.state(i) == 3
                U = u_mean; V = v_mean; W = -Vw;
            end
            
            x1 = x0 + [U, V, W] * cfg.dt;
            
            % 【补齐1&2(未使用项)】碰撞判定与滑移反射、伯努利概率
            [isHit, sBest, hitPointBest, nf] = checkCollision(x0, x1, buildings);
            
            if isHit
                % 发生碰撞时，判断是墙面还是屋面 (nf(3) == 1 代表屋面)
                p.pos(i,:) = hitPointBest;
                
                if p.state(i) == 1 % 飞行状态
                    if nf(3) == 1 % 撞屋面，100% 沉降
                        p.state(i) = 2; M_dry = M_dry + p.mass(i);
                        gridX = min(40, max(1, floor(p.pos(i,1)/20)+1)); gridY = min(30, max(1, floor(p.pos(i,2)/20)+1));
                        settleGrid_dry(gridY, gridX) = settleGrid_dry(gridY, gridX) + p.mass(i)/(400 * cfg.dt);
                    else % 撞墙面，伯努利概率 alpha_w = 0.2
                        if rand() < 0.2
                            p.state(i) = 2; M_dry = M_dry + p.mass(i);
                            gridX = min(40, max(1, floor(p.pos(i,1)/20)+1)); gridY = min(30, max(1, floor(p.pos(i,2)/20)+1));
                            settleGrid_dry(gridY, gridX) = settleGrid_dry(gridY, gridX) + p.mass(i)/(400 * cfg.dt);
                        else
                            % 未贴附，沿面滑移 (保留切向速度，法向归零)
                            V_slide = [U, V, W] - dot([U, V, W], nf) * nf;
                            p.pos(i,:) = hitPointBest + V_slide * (1-sBest) * cfg.dt;
                        end
                    end
                elseif p.state(i) == 3 % 湿沉降下落中撞墙
                    p.state(i) = 4; M_wet = M_wet + p.mass(i);
                    gridX = min(40, max(1, floor(p.pos(i,1)/20)+1)); gridY = min(30, max(1, floor(p.pos(i,2)/20)+1));
                    settleGrid_wet(gridY, gridX) = settleGrid_wet(gridY, gridX) + p.mass(i)/(400 * cfg.dt);
                end
            else
                p.pos(i,:) = x1;
            end
            
            % 落地与出界
            if p.pos(i,3) <= 0
                p.pos(i,3) = 0;
                gridX = min(40, max(1, floor(p.pos(i,1)/20)+1)); gridY = min(30, max(1, floor(p.pos(i,2)/20)+1));
                if p.state(i) == 1 
                    p.state(i) = 2; M_dry = M_dry + p.mass(i); 
                    settleGrid_dry(gridY, gridX) = settleGrid_dry(gridY, gridX) + p.mass(i)/(400 * cfg.dt);
                elseif p.state(i) == 3 
                    p.state(i) = 4; M_wet = M_wet + p.mass(i); 
                    settleGrid_wet(gridY, gridX) = settleGrid_wet(gridY, gridX) + p.mass(i)/(400 * cfg.dt);
                end
            elseif p.pos(i,1)>800 || p.pos(i,1)<0 || p.pos(i,2)>600 || p.pos(i,2)<0 || p.pos(i,3)>200
                p.state(i) = 2; M_exit = M_exit + p.mass(i);
            end
        end
        
        % UI 更新
        if mod(it, 2) == 0
            idx_air = find(p.state(1:active) == 1 | p.state(1:active) == 3);
            idx_dry = find(p.state(1:active) == 2);
            idx_wet = find(p.state(1:active) == 4);
            
            if ~isempty(idx_air), set(hParticles_air, 'XData', p.pos(idx_air,1), 'YData', p.pos(idx_air,2), 'ZData', p.pos(idx_air,3), 'CData', p.dp(idx_air));
            else, set(hParticles_air, 'XData', nan, 'YData', nan, 'ZData', nan); end
            
            if ~isempty(idx_dry), set(hParticles_dry, 'XData', p.pos(idx_dry,1), 'YData', p.pos(idx_dry,2), 'ZData', p.pos(idx_dry,3));
            else, set(hParticles_dry, 'XData', nan, 'YData', nan, 'ZData', nan); end
            
            if ~isempty(idx_wet), set(hParticles_wet, 'XData', p.pos(idx_wet,1), 'YData', p.pos(idx_wet,2), 'ZData', p.pos(idx_wet,3));
            else, set(hParticles_wet, 'XData', nan, 'YData', nan, 'ZData', nan); end
            
            % 【补齐3(未使用项)】质量守恒断言 & 警告
            M_total_now = sum(p.mass(idx_air)) + M_dry + M_wet + M_exit;
            if abs(M_total_now - M_emit) > max(1e-5, M_emit * 0.01)
                warning('质量不守恒！排放: %.4f g, 当前: %.4f g', M_emit, M_total_now);
            end

            if R > 0 && t >= t_rain_start && t <= t_rain_end
                title(ax3d, sprintf('🌧️ 正在下雨 (R = %.1f mm/h) | 质量闭合误差: %.2e g', R, M_total_now - M_emit), 'Color', [0 0.4 1], 'FontSize', 18, 'FontWeight', 'bold');
            else 
                title(ax3d, sprintf('无降雨 | 质量闭合误差: %.2e g', M_total_now - M_emit), 'Color', 'k', 'FontSize', 14);
            end
            
            lblStatus.Text = sprintf('t = %d s (雨强 %d mm/h)\n风向: %d° | 空中: %d\n湿清除: %.1f %% | 干沉降: %.1f %%', ...
                t, R, windDir, length(idx_air), M_wet/M_emit*100, M_dry/M_emit*100);
            
            maxDry = max(settleGrid_dry(:)); if maxDry > 1e-4, clim(axSettleDry, [0 maxDry]); end
            set(hSettleDry, 'CData', settleGrid_dry);
            maxWet = max(settleGrid_wet(:)); if maxWet > 1e-4, clim(axSettleWet, [0 maxWet]); end
            set(hSettleWet, 'CData', settleGrid_wet);
            
            timeHistory(end+1) = t; wetHistory(end+1) = M_wet/M_emit*100; dryHistory(end+1) = M_dry/M_emit*100;
            set(hCurveWet, 'XData', timeHistory, 'YData', wetHistory);
            set(hCurveDry, 'XData', timeHistory, 'YData', dryHistory);
            
            drawnow; pause(0.01); 
        end
        it = it + 1;
    end
end

%% ================= 按钮回调函数 =================
function togglePause(btn, fig)
    fig.UserData.isPaused = ~fig.UserData.isPaused;
    if fig.UserData.isPaused, btn.Text = '继续'; else, btn.Text = '暂停'; end
end

function requestReset(fig)
    fig.UserData.isReset = true;
    fig.UserData.isPaused = false; 
end

%% ================= 核心物理引擎函数 =================
function drawBuilding(ax, box)
    x0=box(1); x1=box(2); y0=box(3); y1=box(4); z0=box(5); z1=box(6);
    V = [x0 y0 z0; x1 y0 z0; x1 y1 z0; x0 y1 z0; x0 y0 z1; x1 y0 z1; x1 y1 z1; x0 y1 z1];
    F = [1 2 3 4; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8];
    patch(ax, 'Vertices', V, 'Faces', F, 'FaceColor', [0.6 0.6 0.6], 'EdgeColor', 'k', 'FaceAlpha', 1.0);
end

function [Lambda, Vw] = calc_rain_params_gui(R, E)
    D_mm = linspace(0, 12, 10000); D_m = D_mm * 1e-3;
    N_D = 8000 * exp(-(4.1 * R^(-0.21)) * D_mm);
    Vt = 9.65 - 10.3 * exp(-0.6 * D_mm);
    
    % 【补齐4(未使用项)】执行小滴截断条件 D < 0.6 mm，Vt = 0
    Vt(D_mm < 0.6) = 0; 
    
    integrand_L = (pi/4) * D_m.^2 .* Vt .* N_D;        
    Lambda = E * trapz(D_mm, integrand_L); 
    integrand_V = (pi/4) * D_m.^2 .* (Vt.^2) .* N_D;   
    Vw = trapz(D_mm, integrand_V) / trapz(D_mm, integrand_L);
end

function [u, v, sigma_enh] = calc_wind_with_buildings(x, y, z, buildings, U10, windDirDeg, alpha)
    z = max(z, 1); 
    
    % 任意风向角度旋转矩阵 e_s, e_q
    theta = deg2rad(windDirDeg);
    es = [cos(theta), sin(theta)]; eq = [-sin(theta), cos(theta)];
    
    % 投影到顺风向和横风向坐标系
    s = x * es(1) + y * es(2);
    q = x * eq(1) + y * eq(2);
    
    u_s = U10 * (z / 10)^alpha; 
    u_q = 0; 
    
    % 【修改 2】严格对齐文档常数
    kb = 0.9;    % 绕流增益
    kd = 0.65;   % 尾流减速损失
    ksigma = 0.8;% 尾流湍流增强
    sigma_enh = 1.0;
    
    max_wake = 0; 
    max_bypass = 0;
    max_sigma = 0;
    
    for b = 1:size(buildings,1)
        box = buildings(b,:); H = box(6)-box(5); W = box(4)-box(3); 
        
        xb_in = box(1); xb_out = box(2); yc = (box(3)+box(4))/2;
        sb = [xb_in, xb_out] * es(1) + [yc, yc] * es(2);
        sb_in = min(sb); sb_out = max(sb);
        qc = xb_in * eq(1) + yc * eq(2);
        
        % 迎风面绕流 (Bypass)
        if s < sb_in && s > sb_in - 2*H && abs(q - qc) < W
            eta = (q - qc) / (W/2);
            val = kb * (1 - z/H) * exp(-(sb_in - s)/H) * eta * exp(-0.5*eta^2);
            
            % 【修改 1】删除 abs(val) 用于比较，保留带正负号的 val 直接赋值
            % 取绝对值最大的一项，但保留原本的符号（体现向两侧绕流）
            if abs(val) > abs(max_bypass)
                max_bypass = val; 
            end
        end
        
        % 背风面尾流 (Wake)
        if s >= sb_out && s < sb_out + 6*H && abs(q - qc) < W/2 + 5 && z <= box(6)
            dist = s - sb_out;
            wake_val = (1 - z/H) * exp(-dist/(3*H));
            if wake_val > max_wake, max_wake = wake_val; end
            
            sig_val = ksigma * exp(-dist/(3*H));
            if sig_val > max_sigma, max_sigma = sig_val; end
        end
    end
    
    % 应用风场修正
    u_s = u_s * (1 - kd * max_wake);
    u_q = u_q + u_s * max_bypass; % 这里的 max_bypass 带有正负号，正确体现左右绕流
    sigma_enh = 1 + max_sigma;
    
    % 转回全局 XY 坐标系
    u = u_s * es(1) + u_q * eq(1);
    v = u_s * es(2) + u_q * eq(2);
end

% 【补齐1&2】碰撞检测返回面法向量
function [hit, sBest, hitPoint, nf] = checkCollision(x0, x1, buildings)
    nFaces = [1 0 0; -1 0 0; 0 1 0; 0 -1 0; 0 0 1; 0 0 -1];
    sBest = inf; hitPoint = []; nf = [0 0 0]; 
    d = x1 - x0;
    for b = 1:size(buildings,1)
        box = buildings(b,:);
        Pfaces = [box(2) box(3) box(5); box(1) box(3) box(5); box(1) box(4) box(5); box(1) box(3) box(5); box(1) box(3) box(6); box(1) box(3) box(5)];
        for f = 1:6
            n_f = nFaces(f,:); s0 = (x0 - Pfaces(f,:)) * n_f'; s1 = (x1 - Pfaces(f,:)) * n_f';
            if s0 >= 0 && s1 < 0
                denom = d * n_f';
                if abs(denom) < 1e-12, continue; end
                s = ((Pfaces(f,:) - x0) * n_f') / denom;
                if s >= 0 && s <= 1
                    xh = x0 + s * d;
                    if isInsideFace(xh, f, box, 1e-9) && s < sBest
                        sBest = s; hitPoint = xh; nf = n_f;
                    end
                end
            end
        end
    end
    hit = isfinite(sBest); 
end

function ok = isInsideFace(xh, f, box, tol)
    switch f
        case {1,2}, ok = xh(2)>=box(3)-tol && xh(2)<=box(4)+tol && xh(3)>=box(5)-tol && xh(3)<=box(6)+tol;
        case {3,4}, ok = xh(1)>=box(1)-tol && xh(1)<=box(2)+tol && xh(3)>=box(5)-tol && xh(3)<=box(6)+tol;
        case {5,6}, ok = xh(1)>=box(1)-tol && xh(1)<=box(2)+tol && xh(2)>=box(3)-tol && xh(2)<=box(4)+tol;
        otherwise, ok = false;
    end
end