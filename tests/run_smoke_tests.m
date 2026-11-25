%RUN_SMOKE_TESTS Fast checks for scene, source and particle-integration code.

root = fileparts(fileparts(mfilename("fullpath")));
addpath(root);
addpath(fullfile(root, "config"));
addpath(fullfile(root, "src"));

fprintf("1/5 Building scene...\n");
cfg = lpdm_default_config("demo");
scene = make_scene(cfg);
assert(numel(scene.buildings) > 10);
assert(any(scene.occ(:)));
assert(size(scene.mesh.vertices, 1) == 8 * numel(scene.buildings));

fprintf("2/5 Sources and particle budget...\n");
sources = make_sources(cfg);
assert(numel(sources) == 3);
assert(abs(sum([sources.share]) - 1) < 1e-12);
particles = init_particles(cfg, sources);
assert(numel(unique(particles.sourceId)) == 3);
assert(all(particles.mass > 0));
assert(abs(sum(particles.mass) - ...
    sum(arrayfun(@(s) s.rate * (s.stopTime - s.startTime), sources))) < 1e-8);

fprintf("3/5 Short dry run and mass audit...\n");
cfg = lpdm_default_config("demo");
cfg.time.duration = 120;
cfg.time.dt = 5;
cfg.particles.count = 4000;
cfg.output.sampleInterval = 30;
cfg.output.verbose = false;
dry = run_simulation(cfg);
assert(numel(dry.concentration) >= 2);
assert(all(isfinite(dry.finalParticles.x)));
assert(all(isfinite(dry.finalParticles.y)));
assert(all(isfinite(dry.finalParticles.z)));
assert(abs(sum(dry.finalMass) - dry.initialMass) < 1e-6);

fprintf("4/5 Rain scenario...\n");
cfg = lpdm_default_config("rain_all_sources");
cfg.time.duration = 120;
cfg.time.dt = 5;
cfg.particles.count = 4000;
cfg.output.sampleInterval = 30;
cfg.output.verbose = false;
rain = run_simulation(cfg);
assert(rain.config.rain.enabled);
assert(abs(sum(rain.finalMass) - rain.initialMass) < 1e-6);

fprintf("5/5 Point-only parameterization...\n");
cfg = lpdm_default_config("point_only");
pointSources = make_sources(cfg);
assert(isscalar(pointSources));
assert(strcmp(pointSources.type, "point"));

positive = dry.concentration{end}(dry.concentration{end} > 0);
assert(~isempty(positive));
assert(all(isfinite(positive)));

fprintf("All smoke tests passed.\n");
