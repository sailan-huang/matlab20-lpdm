function fig = plot_concentration_panel(results, frameIndex, visible)
%PLOT_CONCENTRATION_PANEL Four horizontal concentration layers.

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
targetHeights = [2, 10, 30, 60];
field = results.concentration{frameIndex} * 1e6;

globalUpper = positive_percentile(field, 0.99);
fig = figure("Color", "w", "Visible", on_off(visible), ...
    "Position", [100, 100, 1080, 900]);
tiledlayout(fig, 2, 2, "Padding", "compact", "TileSpacing", "compact");

for k = 1:numel(targetHeights)
    [~, layer] = min(abs(zCenters - targetHeights(k)));
    nexttile;
    imagesc(xCenters, yCenters, squeeze(field(:, :, layer)).');
    set(gca, "YDir", "normal");
    axis image;
    clim([0, globalUpper]);
    colorbar;
    xlabel("x / m");
    ylabel("y / m");
    title(sprintf("z ≈ %.0f m", zCenters(layer)));
    colormap(parula(256));
end

sgtitle(sprintf("近 %d 分钟平均浓度 | t = %.0f s | μg/m³", ...
    round(results.averagingWindow / 60), results.time(frameIndex)));

if ~visible
    set(fig, "Visible", "off");
end
end

function value = positive_percentile(field, fraction)
positiveValues = sort(field(field > 0));
if isempty(positiveValues)
    value = 1;
else
    value = max(eps, positiveValues(max(1, ceil(fraction * numel(positiveValues)))));
end
end

function value = on_off(tf)
if tf
    value = "on";
else
    value = "off";
end
end
