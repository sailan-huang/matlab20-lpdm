function fig = plot_concentration_slice(results, targetZ, frameIndex, visible)
%PLOT_CONCENTRATION_SLICE Plot a horizontal concentration layer.

if nargin < 2 || isempty(targetZ)
    targetZ = 2;
end
if nargin < 3 || isempty(frameIndex)
    frameIndex = numel(results.concentration);
end
if nargin < 4
    visible = true;
end

cfg = results.config;
xEdges = cfg.grid.xEdges;
yEdges = cfg.grid.yEdges;
zEdges = cfg.grid.zEdges;
zCenters = 0.5 * (zEdges(1:end - 1) + zEdges(2:end));
[~, layer] = min(abs(zCenters - targetZ));

field = results.concentration{frameIndex}(:, :, layer) * 1e6; % g/m3 -> ug/m3
xCenters = 0.5 * (xEdges(1:end - 1) + xEdges(2:end));
yCenters = 0.5 * (yEdges(1:end - 1) + yEdges(2:end));

fig = figure("Color", "w", "Visible", on_off(visible));
ax = axes(fig);
imagesc(ax, xCenters, yCenters, field.');
set(ax, "YDir", "normal");
axis(ax, "image");
colormap(ax, parula(256));

positiveValues = sort(field(field > 0));
if isempty(positiveValues)
    upperLimit = 1;
else
    upperLimit = positiveValues(max(1, ceil(0.99 * numel(positiveValues))));
    upperLimit = max(upperLimit, eps);
end
clim(ax, [0, upperLimit]);
colorbar(ax);
xlabel(ax, "x / m");
ylabel(ax, "y / m");
title(ax, sprintf("z ≈ %.0f m 高度浓度 | 近 %d 分钟平均 | t = %.0f s", ...
    zCenters(layer), round(results.averagingWindow / 60), ...
    results.time(frameIndex)));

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
