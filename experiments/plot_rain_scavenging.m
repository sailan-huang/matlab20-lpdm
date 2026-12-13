%PLOT_RAIN_SCAVENGING Reproduce the three-panel rain washout sensitivity plot.
%
% The rain spectrum and terminal velocity are taken from the final run_lpdm
% model. The particle-size collection efficiency closure is documented in
% src/rain_capture_efficiency.m.

clear; close all; clc;

root = fileparts(fileparts(mfilename("fullpath")));
addpath(root);
addpath(fullfile(root, "src"));

rainRates = [1, 5, 10, 25, 50];
particleDiameter = logspace(-2, 2, 240);
transportDistance = 5000;
windSpeed = 3;

lambda = rain_scavenging_coefficient(particleDiameter, rainRates);
residualRatio = exp(-lambda * transportDistance / windSpeed);

colors = [
    0.00, 0.447, 0.741;
    0.15, 0.650, 0.650;
    0.20, 0.650, 0.30;
    0.95, 0.50, 0.10;
    0.85, 0.20, 0.20];

fig = figure("Color", "w", "Position", [80, 80, 1950, 720]);
tiledlayout(fig, 1, 3, "Padding", "compact", "TileSpacing", "compact");

% (a) Washout coefficient versus particle diameter.
ax1 = nexttile;
hold(ax1, "on");
grid(ax1, "off");
shadeGreenfieldGap(ax1);
for k = 1:numel(rainRates)
    plot(ax1, particleDiameter, lambda(k, :), ...
        "Color", colors(k, :), "LineWidth", 2.0, ...
        "DisplayName", sprintf("R = %g mm/h", rainRates(k)));
end
set(ax1, "XScale", "log", "YScale", "log");
xlim(ax1, [0.01, 100]);
ylim(ax1, [1e-8, 2e-2]);
axis(ax1, "square");
xlabel(ax1, "粒子直径  d_p (\mum)");
ylabel(ax1, "冲刷系数  \Lambda (1/s)");
title(ax1, "(a) 冲刷系数随粒径的变化");
legend(ax1, "Location", "northwest");

% (b) Residual concentration ratio after 5 km transport.
ax2 = nexttile;
hold(ax2, "on");
grid(ax2, "off");
for k = 1:numel(rainRates)
    plot(ax2, particleDiameter, residualRatio(k, :), ...
        "Color", colors(k, :), "LineWidth", 2.0, ...
        "DisplayName", sprintf("R = %g mm/h", rainRates(k)));
end
set(ax2, "XScale", "log");
xlim(ax2, [0.01, 100]);
ylim(ax2, [0, 1.05]);
axis(ax2, "square");
xlabel(ax2, "粒子直径  d_p (\mum)");
ylabel(ax2, "残留浓度比  C/C_0");
title(ax2, "(b) 5 km 处的残留浓度比");
text(ax2, 0.015, 0.08, ...
    "U = 3 m/s，仅计冲刷去除", "FontSize", 10);

% (c) Washout coefficient versus rain rate.
ax3 = nexttile;
hold(ax3, "on");
grid(ax3, "off");
rainSweep = logspace(0, log10(50), 100);
selectedDiameters = [2.5, 10, 30];
selectedColors = colors([2, 3, 5], :);
for k = 1:numel(selectedDiameters)
    curve = rain_scavenging_coefficient( ...
        selectedDiameters(k), rainSweep);
    plot(ax3, rainSweep, curve, ...
        "Color", selectedColors(k, :), "LineWidth", 2.0, ...
        "DisplayName", sprintf("d_p = %g \\mum", selectedDiameters(k)));
end
set(ax3, "XScale", "log", "YScale", "log");
xlim(ax3, [1, 50]);
xticks(ax3, [1, 5, 10, 25, 50]);
xticklabels(ax3, {"1", "5", "10", "25", "50"});
ylim(ax3, [1e-8, 2e-2]);
axis(ax3, "square");
xlabel(ax3, "雨强  R (mm/h)");
ylabel(ax3, "冲刷系数  \Lambda (1/s)");
title(ax3, "(c) 冲刷系数随雨强的变化");
legend(ax3, "Location", "southwest");

applyTypography(fig);

figureDir = fullfile(root, "figures");
resultDir = fullfile(root, "results");
if ~exist(figureDir, "dir"), mkdir(figureDir); end
if ~exist(resultDir, "dir"), mkdir(resultDir); end

pngFile = fullfile(figureDir, "rain_scavenging_coefficients.png");
pdfFile = fullfile(figureDir, "rain_scavenging_coefficients.pdf");
exportgraphics(fig, pngFile, "Resolution", 300);
exportgraphics(fig, pdfFile, "ContentType", "vector");

raingrid = repmat(rainRates(:), numel(particleDiameter), 1);
dpgrid = repmat(particleDiameter(:), 1, numel(rainRates));
summary = table( ...
    raingrid(:), dpgrid(:), lambda(:), residualRatio(:), ...
    VariableNames=["RainRate_mm_h", "ParticleDiameter_um", ...
    "ScavengingCoefficient_1_s", "ResidualRatio_5km"]);
writetable(summary, fullfile(resultDir, "rain_scavenging_curves.csv"));

fprintf("Saved: %s\n", pngFile);
fprintf("Saved: %s\n", pdfFile);
fprintf("Saved: %s\n", fullfile(resultDir, "rain_scavenging_curves.csv"));

function shadeGreenfieldGap(ax)
yl = [1e-8, 2e-2];
patch(ax, [0.05, 1, 1, 0.05], ...
    [yl(1), yl(1), yl(2), yl(2)], ...
    [1.00, 0.91, 0.75], ...
    "FaceAlpha", 0.35, "EdgeColor", "none", ...
    "HandleVisibility", "off");
text(ax, 0.10, yl(1) * 1.5, "Greenfield gap", ...
    "Color", [0.45, 0.30, 0.15], "FontSize", 10);
end

function applyTypography(fig)
axesList = findall(fig, "Type", "axes");
set(axesList, "FontName", "Microsoft YaHei", "FontSize", 12, ...
    "LineWidth", 0.8, "Box", "on", "Layer", "top");
end
