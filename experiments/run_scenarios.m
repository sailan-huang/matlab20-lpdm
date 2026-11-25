%RUN_SCENARIOS Compare the main parameterized scenarios.
%
% This is a shorter comparison run. Increase duration and particle count after
% the group's final model is integrated.

root = fileparts(fileparts(mfilename("fullpath")));
addpath(root);
addpath(fullfile(root, "config"));
addpath(fullfile(root, "src"));

scenarioNames = ["point_only", "demo", "rain_all_sources", "strong_wind"];
scenarioLabel = strings(numel(scenarioNames), 1);
airbornePercent = zeros(numel(scenarioNames), 1);
buildingPercent = zeros(numel(scenarioNames), 1);
groundPercent = zeros(numel(scenarioNames), 1);
rainPercent = zeros(numel(scenarioNames), 1);
outPercent = zeros(numel(scenarioNames), 1);

for k = 1:numel(scenarioNames)
    cfg = lpdm_default_config(scenarioNames(k));
    cfg.time.duration = 600;
    cfg.particles.count = 10000;
    cfg.output.sampleInterval = 120;
    cfg.output.verbose = false;
    result = run_simulation(cfg);

    finalPercent = 100 * result.finalMass / result.initialMass;
    scenarioLabel(k) = string(cfg.scenario);
    airbornePercent(k) = finalPercent(2);
    buildingPercent(k) = finalPercent(3);
    groundPercent(k) = finalPercent(4);
    rainPercent(k) = finalPercent(5);
    outPercent(k) = finalPercent(6);
end

summary = table(scenarioLabel, airbornePercent, buildingPercent, ...
    groundPercent, rainPercent, outPercent, ...
    VariableNames=["Scenario", "AirbornePct", "BuildingPct", ...
    "GroundPct", "RainWashedPct", "LeftDomainPct"]);
disp(summary);

resultDir = fullfile(root, "results");
if ~exist(resultDir, "dir"), mkdir(resultDir); end
writetable(summary, fullfile(resultDir, "scenario_summary.csv"));
