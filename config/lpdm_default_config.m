function cfg = lpdm_default_config(scenario)
%LPDM_DEFAULT_CONFIG Build a complete, reproducible simulation configuration.
%
%   cfg = lpdm_default_config() returns the default group demo:
%   three source types, dry weather, a synthetic 7-by-7 city block.
%
%   cfg = lpdm_default_config(scenario) selects one of:
%       "demo"             - all sources, no rain
%       "point_only"       - one elevated point source
%       "rain_all_sources" - all sources with baseline rain removal
%       "strong_wind"      - all sources with a stronger background wind
%       "no_buildings"     - open-domain debugging case

if nargin < 1 || isempty(scenario)
    scenario = "demo";
end
scenario = string(scenario);
validScenarios = ["demo", "point_only", "rain_all_sources", ...
    "strong_wind", "no_buildings"];
if ~ismember(scenario, validScenarios)
    error("LPDM:UnknownScenario", ...
        "Unknown scenario '%s'. Valid scenarios: %s", ...
        scenario, strjoin(validScenarios, ", "));
end

cfg = struct();
cfg.scenario = scenario;
cfg.seed = 20;

% Calculation domain and numerical settings.
cfg.domain.x = [0, 2000];
cfg.domain.y = [0, 2000];
cfg.domain.z = [0, 500];
cfg.time.dt = 2;
cfg.time.duration = 1200;

% Synthetic urban geometry.
cfg.scene.margin = 80;
cfg.scene.blocksX = 7;
cfg.scene.blocksY = 7;
cfg.scene.roadWidth = 58;
cfg.scene.buildingHeight = [25, 125];
cfg.scene.occupancyResolution = 10;
cfg.scene.clearZones = [1260, 1780, 1260, 1780];
cfg.scene.mode = "synthetic";             % synthetic | footprints
cfg.scene.footprintFile = "";

% Source defaults. Shares control how the fixed particle budget is allocated.
cfg.sources.point.enabled = true;
cfg.sources.point.position = [868.6, 868.6, 90];
cfg.sources.point.rate = 2.0;              % g/s, synthetic teaching scale
cfg.sources.point.startTime = 0;
cfg.sources.point.stopTime = 1200;
cfg.sources.point.share = 0.60;
cfg.sources.point.exitVelocity = 4.0;
cfg.sources.point.color = [0.85, 0.20, 0.16];

cfg.sources.line.enabled = true;
cfg.sources.line.start = [260, 1131];
cfg.sources.line.end = [1740, 1131];
cfg.sources.line.width = 18;
cfg.sources.line.height = 3;
cfg.sources.line.rate = 0.50;
cfg.sources.line.startTime = 0;
cfg.sources.line.stopTime = 1200;
cfg.sources.line.share = 0.25;
cfg.sources.line.color = [0.95, 0.55, 0.10];

cfg.sources.area.enabled = true;
cfg.sources.area.bounds = [1370, 1650; 1370, 1650];
cfg.sources.area.height = 18;
cfg.sources.area.rate = 0.20;
cfg.sources.area.startTime = 0;
cfg.sources.area.stopTime = 1200;
cfg.sources.area.share = 0.15;
cfg.sources.area.color = [0.10, 0.55, 0.75];

% Background wind. The teammate wind module can replace this baseline later.
cfg.wind.U10 = 3.0;
cfg.wind.directionDeg = 45;
cfg.wind.powerLawAlpha = 0.30;
cfg.wind.referenceHeight = 10;
cfg.wind.minimumSpeed = 0.15;

% Turbulence is modelled with a first-order autoregressive process.
cfg.turbulence.intensityHorizontal = 0.18;
cfg.turbulence.intensityVertical = 0.10;
cfg.turbulence.timeScaleHorizontal = 15;
cfg.turbulence.timeScaleVertical = 8;
cfg.turbulence.minimumVelocityScale = 0.35;

% Particle lifecycle and sinks.
cfg.particles.count = 32000;
cfg.particles.lifeTime = 1800;
cfg.particles.dryDepositionVelocity = 0.01; % m/s

% Baseline rain removal. The rain teammate can replace this with an
% intensity-dependent capture model without changing the rest of the code.
cfg.rain.enabled = false;
cfg.rain.intensityMmPerHour = 10;
cfg.rain.captureEfficiency = 0.25;
cfg.rain.startTime = 300;
cfg.rain.stopTime = 900;
cfg.rain.maxClearanceRate = 0.005;          % 1/s at maximum forcing

% Concentration output grid.
cfg.grid.xEdges = 0:50:2000;
cfg.grid.yEdges = 0:50:2000;
cfg.grid.zEdges = [0, 4, 10:10:100, 120:20:200, 250:50:500];
cfg.grid.smoothingSigmaCells = [0.65, 0.65, 0.35];

cfg.numerics.maxSubstepDistance = 4.5;
cfg.collision.mode = "mixed";             % stick | slide | reflect | mixed
cfg.collision.depositProbability = 0.35;
cfg.collision.slideProbability = 0.45;    % used only by the mixed mode
cfg.collision.restitution = 0.15;
cfg.collision.skinDistance = 1e-4;
cfg.output.sampleInterval = 60;
cfg.output.averagingWindow = 600;
cfg.output.verbose = true;
cfg.output.figureVisible = true;
cfg.output.monitorPositions = [
    1400, 1400, 2;
    1600, 1600, 2;
    1800, 1800, 2;
    1600, 1400, 10;
    1450, 1450, 30];
cfg.output.monitorNames = ["下风向近地面 1", "下风向近地面 2", ...
    "下风向近地面 3", "10 m 高度", "30 m 高度"];
cfg.output.verticalSectionY = 1450;

% Integration switches. Teammates can add a function with the matching
% signature and change only the function name in a scenario configuration.
cfg.modules.windField = "baseline_wind_field";
cfg.modules.rainClearance = "baseline_rain_clearance";
cfg.modules.collision = "resolve_building_collision";

switch scenario
    case "point_only"
        cfg.sources.line.enabled = false;
        cfg.sources.area.enabled = false;
        cfg.sources.point.share = 1.0;
    case "rain_all_sources"
        cfg.rain.enabled = true;
        cfg.rain.intensityMmPerHour = 25;
    case "strong_wind"
        cfg.wind.U10 = 8.0;
        cfg.turbulence.intensityHorizontal = 0.25;
    case "no_buildings"
        cfg.scene.mode = "synthetic";
        cfg.scene.blocksX = 0;
        cfg.scene.blocksY = 0;
        cfg.scene.clearZones = zeros(0, 4);
end

cfg = validate_config(cfg);
end

function cfg = validate_config(cfg)
requiredPositive = [cfg.time.dt, cfg.time.duration, cfg.particles.count, ...
    cfg.wind.U10, cfg.turbulence.timeScaleHorizontal, ...
    cfg.turbulence.timeScaleVertical, cfg.output.sampleInterval, ...
    cfg.output.averagingWindow, cfg.turbulence.minimumVelocityScale];
if any(~isfinite(requiredPositive)) || any(requiredPositive <= 0)
    error("LPDM:InvalidConfig", ...
        "Time step, duration, particle count, wind and time scales must be positive.");
end
if cfg.domain.z(2) <= cfg.domain.z(1)
    error("LPDM:InvalidConfig", "Vertical domain must have positive height.");
end
probabilities = [cfg.collision.depositProbability, ...
    cfg.collision.slideProbability, cfg.collision.restitution];
if any(probabilities < 0 | probabilities > 1)
    error("LPDM:InvalidConfig", ...
        "Collision probabilities and restitution must lie in [0, 1].");
end
if any(cfg.grid.smoothingSigmaCells < 0)
    error("LPDM:InvalidConfig", "Concentration smoothing widths must be non-negative.");
end
end
