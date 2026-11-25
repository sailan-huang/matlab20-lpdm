function fig = plot_monitor_series(results, visible)
%PLOT_MONITOR_SERIES Plot averaged concentration at virtual receptors.

if nargin < 2
    visible = true;
end

values = results.monitorConcentration * 1e6;
fig = figure("Color", "w", "Visible", on_off(visible));
plot(results.time, values, "LineWidth", 1.2);
grid on;
xlim([0, results.config.time.duration]);
xlabel("时间 / s");
ylabel("浓度 / μg/m³");
title(sprintf("虚拟监测点浓度（近 %d 分钟移动平均）", ...
    round(results.averagingWindow / 60)));
legend(results.monitorNames, "Location", "eastoutside");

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
