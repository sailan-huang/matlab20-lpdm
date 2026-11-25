function results = run_simulation(cfg)
%RUN_SIMULATION Run the reproducible baseline LPDM case.

startedAt = tic;
previousRng = rng;
rngCleanup = onCleanup(@() rng(previousRng));
rng(cfg.seed, "twister");

scene = make_scene(cfg);
sources = make_sources(cfg);
particles = init_particles(cfg, sources);
initialMass = sum(particles.mass);

nSteps = ceil(cfg.time.duration / cfg.time.dt);
sampleTimes = 0:cfg.output.sampleInterval:cfg.time.duration;
if sampleTimes(end) < cfg.time.duration
    sampleTimes(end + 1) = cfg.time.duration;
end

results = struct();
results.scenario = cfg.scenario;
results.config = cfg;
results.scene = scene;
results.sources = sources;
results.time = [];
results.concentration = {};
results.instantaneousConcentration = {};
results.rawAveragedConcentration = {};
results.massHistory = zeros(0, 6);
results.massColumnLabels = ["unborn", "airborne", "building", ...
    "ground", "rain_washed", "left_domain"];
results.initialMass = initialMass;
results.averagingWindow = cfg.output.averagingWindow;
results.monitorPositions = cfg.output.monitorPositions;
results.monitorNames = cfg.output.monitorNames;
results.monitorConcentration = zeros(0, size(cfg.output.monitorPositions, 1));

results.time(end + 1) = 0;
results.massHistory(end + 1, :) = record_mass(particles);
initialConcentration = compute_concentration(particles, cfg);
results.instantaneousConcentration{end + 1} = initialConcentration;
rawAverage = initialConcentration;
results.rawAveragedConcentration{end + 1} = rawAverage;
results.concentration{end + 1} = smooth_concentration_field( ...
    rawAverage, cfg.grid.smoothingSigmaCells);
results.monitorConcentration(end + 1, :) = sample_concentration_at_points( ...
    results.concentration{end}, cfg, cfg.output.monitorPositions);
sampleIndex = 2;

lastReportedDecile = 0;
previousTime = 0;
for step = 1:nSteps
    t = min(step * cfg.time.dt, cfg.time.duration);
    actualDt = t - previousTime;
    newlyBorn = particles.state == 0 & particles.birthTime <= t;
    particles.state(newlyBorn) = 1;
    particles = step_particles(particles, scene, sources, cfg, t, actualDt);
    previousTime = t;

    if sampleIndex <= numel(sampleTimes) && t >= sampleTimes(sampleIndex)
        instantaneous = compute_concentration(particles, cfg);
        averaged = append_and_average(results, instantaneous, t, cfg);
        results.time(end + 1) = t;
        results.massHistory(end + 1, :) = record_mass(particles);
        results.instantaneousConcentration{end + 1} = instantaneous;
        results.rawAveragedConcentration{end + 1} = averaged;
        results.concentration{end + 1} = smooth_concentration_field( ...
            averaged, cfg.grid.smoothingSigmaCells);
        results.monitorConcentration(end + 1, :) = ...
            sample_concentration_at_points( ...
            results.concentration{end}, cfg, cfg.output.monitorPositions);
        while sampleIndex <= numel(sampleTimes) && ...
                sampleTimes(sampleIndex) <= t
            sampleIndex = sampleIndex + 1;
        end
    end

    if cfg.output.verbose
        decile = floor(10 * step / nSteps);
        if decile > lastReportedDecile
            lastReportedDecile = decile;
            fprintf("LPDM progress: %3d%%\n", decile * 10);
        end
    end
end

results.finalParticles = particles;
results.finalMass = record_mass(particles);
results.massError = sum(results.finalMass) - initialMass;
results.runTimeSeconds = toc(startedAt);
end

function averaged = append_and_average(results, instantaneous, t, cfg)
% Average raw concentration snapshots over a moving 10-minute window.
keep = results.time >= t - cfg.output.averagingWindow;
fields = results.instantaneousConcentration(keep);
fields{end + 1} = instantaneous;
stacked = cat(4, fields{:});
averaged = mean(stacked, 4, "omitnan");
end
