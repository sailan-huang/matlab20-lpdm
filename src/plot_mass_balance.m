function fig = plot_mass_balance(results, visible)
%PLOT_MASS_BALANCE Plot every particle mass category as a percentage.

if nargin < 2
    visible = true;
end

massPercent = 100 * results.massHistory / results.initialMass;
labels = ["未释放", "空中", "建筑表面", "地面沉降", "降雨清除", "离开计算域"];

fig = figure("Color", "w", "Visible", on_off(visible));
ax = axes(fig);
area(ax, results.time, massPercent, "LineWidth", 0.8);
ylim(ax, [0, 100]);
xlim(ax, [0, results.config.time.duration]);
grid(ax, "on");
xlabel(ax, "时间 / s");
ylabel(ax, "质量占比 / %");
title(ax, "粒子质量守恒与去向");
legend(ax, labels, "Location", "eastoutside");

if ~visible
    set(fig, "Visible", "off");
end
end

function value = on_off(tf)
if tf
    value = "on";
else
    value = "off";
end
end
