function fig = plot_vertical_section(results, frameIndex, visible)
%PLOT_VERTICAL_SECTION Plot x-z concentration at a fixed y position.

if nargin < 2 || isempty(frameIndex)
    frameIndex = numel(results.concentration);
end
if nargin < 3
    visible = true;
end

cfg = results.config;
xEdges = cfg.grid.xEdges;
yEdges = cfg.grid.yEdges;
zEdges = cfg.grid.zEdges;
xCenters = 0.5 * (xEdges(1:end - 1) + xEdges(2:end));
yCenters = 0.5 * (yEdges(1:end - 1) + yEdges(2:end));
zCenters = 0.5 * (zEdges(1:end - 1) + zEdges(2:end));
[~, layerY] = min(abs(yCenters - cfg.output.verticalSectionY));
field = results.concentration{frameIndex} * 1e6;
slice = squeeze(field(:, layerY, :));

fig = figure("Color", "w", "Visible", on_off(visible));
imagesc(xCenters, zCenters, slice.');
set(gca, "YDir", "normal");
axis tight;
positiveValues = sort(slice(slice > 0));
if isempty(positiveValues)
    upper = 1;
else
    upper = positiveValues(max(1, ceil(0.99 * numel(positiveValues))));
    upper = max(upper, eps);
end
clim([0, upper]);
colormap(parula(256));
colorbar;
xlabel("x / m");
ylabel("z / m");
title(sprintf("y ≈ %.0f m 垂直剖面 | 近 %d 分钟平均 | μg/m³", ...
    yCenters(layerY), round(results.averagingWindow / 60)));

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
