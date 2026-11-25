%MAIN Run one end-to-end LPDM scenario and save visual outputs.
%
% Usage from the project folder:
%   main
%
% Optional non-interactive scenario selection:
%   setenv("LPDM_SCENARIO", "rain_all_sources")
%   main

clear; clc;
root = fileparts(mfilename("fullpath"));
addpath(root);
addpath(fullfile(root, "config"));
addpath(fullfile(root, "src"));

scenario = getenv("LPDM_SCENARIO");
if isempty(scenario)
    scenario = "demo";
end

cfg = lpdm_default_config(scenario);
batchMode = ~usejava("desktop");
cfg.output.figureVisible = ~batchMode;

fprintf("Running scenario: %s\n", cfg.scenario);
results = run_simulation(cfg);

figureDir = fullfile(root, "figures");
resultsDir = fullfile(root, "results");
if ~exist(figureDir, "dir"), mkdir(figureDir); end
if ~exist(resultsDir, "dir"), mkdir(resultsDir); end

figScene = visualize_scene(results, [], false);
sceneFile = fullfile(figureDir, sprintf("%s_scene.png", cfg.scenario));
exportgraphics(figScene, sceneFile, "Resolution", 180);

figSlice = plot_concentration_slice(results, 2, [], false);
sliceFile = fullfile(figureDir, sprintf("%s_z2_concentration.png", cfg.scenario));
exportgraphics(figSlice, sliceFile, "Resolution", 180);

figPanel = plot_concentration_panel(results, [], false);
panelFile = fullfile(figureDir, sprintf("%s_z_panels.png", cfg.scenario));
exportgraphics(figPanel, panelFile, "Resolution", 180);

figVertical = plot_vertical_section(results, [], false);
verticalFile = fullfile(figureDir, sprintf("%s_vertical_section.png", cfg.scenario));
exportgraphics(figVertical, verticalFile, "Resolution", 180);

figMonitors = plot_monitor_series(results, false);
monitorFile = fullfile(figureDir, sprintf("%s_monitors.png", cfg.scenario));
exportgraphics(figMonitors, monitorFile, "Resolution", 180);

figMass = plot_mass_balance(results, false);
massFile = fullfile(figureDir, sprintf("%s_mass_balance.png", cfg.scenario));
exportgraphics(figMass, massFile, "Resolution", 180);

save(fullfile(resultsDir, "latest_result.mat"), "results", "-v7.3");

airborneMass = results.finalMass(2);
fprintf("\nRun complete in %.2f s\n", results.runTimeSeconds);
fprintf("Initial mass: %.6g g\n", results.initialMass);
fprintf("Final airborne mass: %.6g g\n", airborneMass);
fprintf("Mass audit error: %.6g g\n", sum(results.finalMass) - results.initialMass);
fprintf("Scene: %s\n", sceneFile);
fprintf("Concentration: %s\n", sliceFile);
fprintf("Height panels: %s\n", panelFile);
fprintf("Vertical section: %s\n", verticalFile);
fprintf("Monitors: %s\n", monitorFile);
fprintf("Mass balance: %s\n", massFile);

if batchMode
    close(figScene);
    close(figSlice);
    close(figPanel);
    close(figVertical);
    close(figMonitors);
    close(figMass);
end
