%PLOT_RAIN_WIND_DEPOSITION_FINAL Plot data exported by the final particle engine.
%
% The script loads lpdm_actual_deposition_histories.mat when it is available.
% If the repository experiment files are present, it reruns the final engine.

clear; close all; clc;

root = fileparts(mfilename("fullpath"));
historyFile = fullfile(root, "results", ...
    "lpdm_actual_deposition_histories.mat");
if ~isfile(historyFile)
    historyFile = fullfile(root, ...
        "lpdm_actual_deposition_histories.mat");
end

if ~isfile(historyFile)
    exporter = fullfile(root, "experiments", ...
        "run_lpdm_actual_export.m");
    if isfile(exporter)
        addpath(fullfile(root, "experiments"));
        run_lpdm_actual_export(1200);
    else
        error("Missing lpdm_actual_deposition_histories.mat");
    end
end

loaded = load(historyFile, "exportData");
exportData = loaded.exportData;
caseResults = exportData.caseResults;
specs = exportData.caseSpecs;
windCaseIndices = [4, 2, 5];

rainColors = [
    0.00, 0.447, 0.741;
    0.20, 0.650, 0.30;
    0.85, 0.20, 0.20];
windColors = [
    0.15, 0.65, 0.65;
    0.95, 0.50, 0.10;
    0.45, 0.25, 0.70];

fig = figure("Color", "w", "Position", [80, 80, 1250, 1150], ...
    "Visible", "off");
tiledlayout(fig, 2, 2, "Padding", "compact", "TileSpacing", "compact");

ax1 = nexttile;
hold(ax1, "on");
for k = 1:3
    plot(ax1, caseResults{k}.time, caseResults{k}.rainProfile, ...
        "Color", rainColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("R = %g mm/h", specs(k).rainRate));
end
formatSquareAxes(ax1, [0, 1200], [0, 55]);
xlabel(ax1, "时间 / s");
ylabel(ax1, "雨强 R / (mm/h)");
title(ax1, "(a) 雨强时间过程");
legend(ax1, "Location", "northwest");

ax2 = nexttile;
hold(ax2, "on");
for k = 1:3
    result = caseResults{windCaseIndices(k)};
    plot(ax2, result.time, result.windProfile, ...
        "Color", windColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("U_{10} = %g m/s", result.windProfile(1)));
end
formatSquareAxes(ax2, [0, 1200], [0, 9]);
xlabel(ax2, "时间 / s");
ylabel(ax2, "10 m 风速 / (m/s)");
title(ax2, "(b) 风速时间过程");
legend(ax2, "Location", "east");

ax3 = nexttile;
hold(ax3, "on");
for k = 1:3
    result = caseResults{windCaseIndices(k)};
    plot(ax3, result.time, movmean(result.dryLoading, 5), ...
        "Color", windColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("U_{10} = %g m/s", result.windProfile(1)));
end
formatSquareAxes(ax3, [0, 1200], [0, maxDryLimit(caseResults, windCaseIndices)]);
xlabel(ax3, "时间 / s");
ylabel(ax3, "累计干沉降浓度 / (g/m^2)");
title(ax3, "(c) 干沉降浓度（10 s 平均）");
legend(ax3, "Location", "northwest");

ax4 = nexttile;
hold(ax4, "on");
for k = 1:3
    result = caseResults{k};
    plot(ax4, result.time, movmean(result.wetLoading, 5), ...
        "Color", rainColors(k, :), "LineWidth", 2.2, ...
        "DisplayName", sprintf("R = %g mm/h", specs(k).rainRate));
end
formatSquareAxes(ax4, [0, 1200], [0, maxWetLimit(caseResults)]);
xlabel(ax4, "时间 / s");
ylabel(ax4, "累计湿沉降浓度 / (g/m^2)");
title(ax4, "(d) 湿沉降浓度（10 s 平均）");
legend(ax4, "Location", "northwest");

axesList = findall(fig, "Type", "axes");
set(axesList, "FontName", "Microsoft YaHei", "FontSize", 12, ...
    "LineWidth", 0.8, "Box", "on", "Layer", "top");

outputDir = root;
if isfolder(fullfile(root, "figures"))
    outputDir = fullfile(root, "figures");
end
pngFile = fullfile(outputDir, "rain_wind_deposition_actual.png");
pdfFile = fullfile(outputDir, "rain_wind_deposition_actual.pdf");
exportgraphics(fig, pngFile, "Resolution", 300);
exportgraphics(fig, pdfFile, "ContentType", "vector");
fprintf("Saved: %s\n", pngFile);
fprintf("Saved: %s\n", pdfFile);

function value = maxDryLimit(caseResults, indices)
peak = 0;
for k = indices
    peak = max(peak, max(caseResults{k}.dryLoading));
end
value = max(peak * 1.08, 1e-12);
end

function value = maxWetLimit(caseResults)
peak = 0;
for k = 1:3
    peak = max(peak, max(caseResults{k}.wetLoading));
end
value = max(peak * 1.08, 1e-12);
end

function formatSquareAxes(ax, xLimits, yLimits)
grid(ax, "off");
xlim(ax, xLimits);
ylim(ax, yLimits);
axis(ax, "square");
end
