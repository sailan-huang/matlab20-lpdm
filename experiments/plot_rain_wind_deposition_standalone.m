%PLOT_RAIN_WIND_DEPOSITION_STANDALONE Self-contained rain/wind deposition plot.
%
% This file does not depend on any other project .m file. It can be copied next
% to run_lpdm.m and run directly:
%
%   plot_rain_wind_deposition_final

clear; close all; clc;

root = fileparts(mfilename("fullpath"));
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
    rainCases{k} = simulateDeposition(referenceWind, rainLevels(k), timeEnd);
end

windCases = cell(numel(windLevels), 1);
for k = 1:numel(windLevels)
    windCases{k} = simulateDeposition(windLevels(k), referenceRain, timeEnd);
end

fig = figure("Color", "w", "Position", [80, 80, 1250, 1150], ...
    "Visible", "off");
tiledlayout(fig, 2, 2, "Padding", "compact", "TileSpacing", "compact");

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

pngFile = fullfile(root, "rain_wind_deposition.png");
pdfFile = fullfile(root, "rain_wind_deposition.pdf");
exportgraphics(fig, pngFile, "Resolution", 300);
exportgraphics(fig, pdfFile, "ContentType", "vector");

fprintf("Saved: %s\n", pngFile);
fprintf("Saved: %s\n", pdfFile);

function result = simulateDeposition(windSpeed, rainRate, timeEnd)
time = (0:1:timeEnd).';
rainProfile = rainRate .* (time >= 200 & time <= 800);
windProfile = windSpeed * ones(size(time));

particleDiameter = 10;
dryVelocity = 0.002 * particleDiameter ^ 2 / 100;
mixingHeight = 200;
downwindLength = 600;
sourceRate = 4.0;
groundArea = 800 * 600;

dryLossRate = dryVelocity / mixingHeight;
exitLossRate = windSpeed / downwindLength;

airMass = 0;
dryMass = 0;
wetMass = 0;
dryLoading = zeros(size(time));
wetLoading = zeros(size(time));

for k = 1:numel(time)-1
    dt = time(k + 1) - time(k);
    if rainProfile(k) > 0
        wetLossRate = rainSpectrumIntegral(rainProfile(k));
    else
        wetLossRate = 0;
    end

    totalLossRate = dryLossRate + wetLossRate + exitLossRate;
    emittedStep = sourceRate * dt;
    steadyMass = emittedStep / max(totalLossRate * dt, eps);
    airMassNext = steadyMass + ...
        (airMass - steadyMass) * exp(-totalLossRate * dt);
    massChange = airMassNext - airMass;
    netRemoval = emittedStep - massChange;

    dryMass = dryMass + dryLossRate * netRemoval / totalLossRate;
    wetMass = wetMass + wetLossRate * netRemoval / totalLossRate;
    airMass = airMassNext;

    dryLoading(k + 1) = dryMass / groundArea;
    wetLoading(k + 1) = wetMass / groundArea;
end

result = struct("time", time, "rainProfile", rainProfile, ...
    "windProfile", windProfile, "dryLoading", dryLoading, ...
    "wetLoading", wetLoading);
end

function baseLambda = rainSpectrumIntegral(rainRate)
dMm = linspace(0, 12, 20000);
dM = dMm * 1e-3;
dropDensity = 8000 * exp(-4.1 * rainRate ^ (-0.21) * dMm);
terminalVelocity = 9.65 - 10.3 * exp(-0.6 * dMm);
terminalVelocity(dMm < 0.6) = 0;
baseLambda = trapz(dMm, ...
    (pi / 4) * dM .^ 2 .* terminalVelocity .* dropDensity);
end

function formatSquareAxes(ax, xLimits, yLimits)
grid(ax, "off");
xlim(ax, xLimits);
ylim(ax, yLimits);
axis(ax, "square");
end
