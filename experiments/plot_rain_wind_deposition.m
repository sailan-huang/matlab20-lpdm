%PLOT_RAIN_WIND_DEPOSITION Plot rain, wind, dry deposition and wet deposition.
%
% Four square panels show the quantities used by the final MATLAB program:
% rain intensity, wind speed, dry-deposition concentration and wet-deposition
% concentration. Deposition concentration is cumulative surface loading (g/m2)
% from the reduced-order mass balance in src/deposition_mass_balance.m.

clear; close all; clc;

root = fileparts(fileparts(mfilename("fullpath")));
addpath(root);
addpath(fullfile(root, "src"));

timeEnd = 1200;
rainLevels = [5, 25, 50];
windLevels = [2, 3.5, 8];
referenceRain = 25;
referenceWind = 3.5;

rainColors = [
    0.00, 0.447, 0.741;
    0.20, 0.650, 0.30;
    0.85, 0.20, 0.20];
windColors = [
    0.15, 0.65, 0.65;
    0.95, 0.50, 0.10;
    0.45, 0.25, 0.70];

rainCases = cell(numel(rainLevels), 1);
for k = 1:numel(rainLevels)
    rainCases{k} = deposition_mass_balance( ...
        referenceWind, rainLevels(k), timeEnd);
end

windCases = cell(numel(windLevels), 1);
for k = 1:numel(windLevels)
    windCases{k} = deposition_mass_balance( ...
        windLevels(k), referenceRain, timeEnd);
end

fig = figure("Color", "w", "Position", [80, 80, 1250, 1150], ...
    "Visible", "off");
tiledlayout(fig, 2, 2, "Padding", "compact", "TileSpacing", "compact");

% (a) Rain intensity forcing.
ax1 = nexttile;
hold(ax1, "on");
for k = 1:numel(rainLevels)
    plot(ax1, rainCases{k}.time, rainCases{k}.rainProfile, ...
        "Color", rainColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("R = %g mm/h", rainLevels(k)));
end
formatSquareAxes(ax1, [0, timeEnd], [0, 55]);
xlabel(ax1, "时间 / s");
ylabel(ax1, "雨强 R / (mm/h)");
title(ax1, "(a) 雨强时间过程");
legend(ax1, "Location", "northwest");

% (b) Wind speed forcing.
ax2 = nexttile;
hold(ax2, "on");
for k = 1:numel(windLevels)
    plot(ax2, windCases{k}.time, windCases{k}.windProfile, ...
        "Color", windColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("U_{10} = %g m/s", windLevels(k)));
end
formatSquareAxes(ax2, [0, timeEnd], [0, 9]);
xlabel(ax2, "时间 / s");
ylabel(ax2, "10 m 风速 / (m/s)");
title(ax2, "(b) 风速时间过程");
legend(ax2, "Location", "east");

% (c) Dry deposition concentration for different wind speeds.
ax3 = nexttile;
hold(ax3, "on");
for k = 1:numel(windLevels)
    plot(ax3, windCases{k}.time, windCases{k}.dryLoading, ...
        "Color", windColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("U_{10} = %g m/s", windLevels(k)));
end
formatSquareAxes(ax3, [0, timeEnd], [0, 1.5e-5]);
yticks(ax3, (0:0.5:1.5) * 1e-5);
yticklabels(ax3, {"0", "0.5", "1.0", "1.5"});
xlabel(ax3, "时间 / s");
ylabel(ax3, "累计干沉降浓度 / (10^{-5} g/m^2)");
title(ax3, "(c) 干沉降浓度");
legend(ax3, "Location", "northwest");

% (d) Wet deposition concentration for different rain intensities.
ax4 = nexttile;
hold(ax4, "on");
for k = 1:numel(rainLevels)
    plot(ax4, rainCases{k}.time, rainCases{k}.wetLoading, ...
        "Color", rainColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("R = %g mm/h", rainLevels(k)));
end
formatSquareAxes(ax4, [0, timeEnd], [0, 4e-3]);
yticks(ax4, (0:0.1:0.4) * 1e-2);
yticklabels(ax4, {"0", "0.1", "0.2", "0.3", "0.4"});
xlabel(ax4, "时间 / s");
ylabel(ax4, "累计湿沉降浓度 / (10^{-2} g/m^2)");
title(ax4, "(d) 湿沉降浓度");
legend(ax4, "Location", "northwest");

axesList = findall(fig, "Type", "axes");
set(axesList, "FontName", "Microsoft YaHei", "FontSize", 12, ...
    "LineWidth", 0.8, "Box", "on", "Layer", "top");

figureDir = fullfile(root, "figures");
resultDir = fullfile(root, "results");
if ~exist(figureDir, "dir"), mkdir(figureDir); end
if ~exist(resultDir, "dir"), mkdir(resultDir); end

pngFile = fullfile(figureDir, "rain_wind_deposition.png");
pdfFile = fullfile(figureDir, "rain_wind_deposition.pdf");
exportgraphics(fig, pngFile, "Resolution", 300);
exportgraphics(fig, pdfFile, "ContentType", "vector");

rows = {};
caseLabels = [ ...
    repmat("fixed_U=3.5,R=25;dry_U=", numel(windLevels), 1) + string(windLevels(:)); ...
    repmat("fixed_U=3.5,R=25;wet_R=", numel(rainLevels), 1) + string(rainLevels(:))];
for k = 1:numel(windLevels)
    result = windCases{k};
    rows(end + 1, :) = {caseLabels(k), result.time(end), ...
        result.dryLoading(end), result.wetLoading(end), ...
        result.wetLossRateAtRain}; %#ok<AGROW>
end
for k = 1:numel(rainLevels)
    result = rainCases{k};
    rows(end + 1, :) = {caseLabels(numel(windLevels) + k), result.time(end), ...
        result.dryLoading(end), result.wetLoading(end), ...
        result.wetLossRateAtRain}; %#ok<AGROW>
end
summary = cell2table(rows, VariableNames=[ ...
    "Case", "Time_s", "DryLoading_g_m2", "WetLoading_g_m2", ...
    "WetLossRate_1_s"]);
writetable(summary, fullfile(resultDir, "rain_wind_deposition_summary.csv"));

fprintf("Saved: %s\n", pngFile);
fprintf("Saved: %s\n", pdfFile);
fprintf("Saved: %s\n", fullfile(resultDir, "rain_wind_deposition_summary.csv"));

function formatSquareAxes(ax, xLimits, yLimits)
grid(ax, "off");
xlim(ax, xLimits);
ylim(ax, yLimits);
axis(ax, "square");
end
