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
results.massHistory = zeros(0, 6);
results.massColumnLabels = ["unborn", "airborne", "building", ...
    "ground", "rain_washed", "left_domain"];
results.initialMass = initialMass;

results.time(end + 1) = 0;
results.massHistory(end + 1, :) = record_mass(particles);
results.concentration{end + 1} = compute_concentration(particles, cfg);
sampleIndex = 2;

lastReportedDecile = 0;
for step = 1:nSteps
    t = step * cfg.time.dt;
    newlyBorn = particles.state == 0 & particles.birthTime <= t;
    particles.state(newlyBorn) = 1;
    particles = step_particles(particles, scene, sources, cfg, t, cfg.time.dt);

    if sampleIndex <= numel(sampleTimes) && t >= sampleTimes(sampleIndex)
        results.time(end + 1) = t;
        results.massHistory(end + 1, :) = record_mass(particles);
        results.concentration{end + 1} = ...
            compute_concentration(particles, cfg);
        sampleIndex = sampleIndex + 1;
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
