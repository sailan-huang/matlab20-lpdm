%RUN_EXTENDED_CHECKS Mathematical and integration checks beyond smoke tests.

root = fileparts(fileparts(mfilename("fullpath")));
addpath(root);
addpath(fullfile(root, "config"));
addpath(fullfile(root, "src"));

fprintf("1/6 Exact swept collision...\n");
test_collision_modes();

fprintf("2/6 Concentration mass normalization...\n");
test_concentration_normalization();

fprintf("3/6 Reproducibility...\n");
test_reproducibility();

fprintf("4/6 Time-averaged concentration and monitors...\n");
test_average_outputs();

fprintf("5/6 Mass conservation...\n");
cfg = lpdm_default_config("demo");
cfg.time.duration = 180;
cfg.time.dt = 5;
cfg.particles.count = 4000;
cfg.output.verbose = false;
result = run_simulation(cfg);
assert(abs(sum(result.finalMass) - result.initialMass) < 1e-6);

fprintf("6/6 Building footprint import...\n");
test_footprint_import();

fprintf("All extended checks passed.\n");

function test_collision_modes()
cfg = lpdm_default_config("demo");
scene = simple_collision_scene();
previous = [10, 30, 15];
proposed = [50, 30, 15];

cfg.collision.mode = "stick";
[position, info] = resolve_building_collision(previous, proposed, scene, cfg);
assert(info.hit && info.deposit);
assert(position(1) <= 20 + 1e-6);

cfg.collision.mode = "slide";
[position, info] = resolve_building_collision(previous, proposed, scene, cfg);
assert(info.hit && ~info.deposit);
assert(abs(position(2) - 30) < 1e-6);

cfg.collision.mode = "reflect";
[position, info] = resolve_building_collision(previous, proposed, scene, cfg);
assert(info.hit && ~info.deposit);
assert(position(1) < 20);

[~, info] = resolve_building_collision([10, 70, 15], [50, 70, 15], scene, cfg);
assert(~info.hit);
end

function scene = simple_collision_scene()
scene = struct();
scene.domain = struct("x", [0, 100], "y", [0, 100], "z", [0, 100]);
scene.origin = [0, 0, 0];
scene.cellSize = 10;
scene.gridSize = [10, 10, 10];
scene.buildings = struct("x0", 20, "x1", 40, "y0", 20, ...
    "y1", 40, "z0", 0, "z1", 20, "height", 20);
scene.occ = false(scene.gridSize);
scene.buildingId = zeros(scene.gridSize, "int32");
scene.occ(3:4, 3:4, 1:2) = true;
scene.buildingId(3:4, 3:4, 1:2) = 1;
end

function test_concentration_normalization()
cfg = lpdm_default_config("point_only");
cfg.grid.xEdges = 0:50:2000;
cfg.grid.yEdges = 0:50:2000;
cfg.grid.zEdges = [0, 4, 10:10:100, 120:20:200, 250:50:500];
particles = struct();
particles.state = 1;
particles.x = 25;
particles.y = 25;
particles.z = 2;
particles.mass = 3.5;
field = compute_concentration(particles, cfg);
dx = diff(cfg.grid.xEdges(1:2));
dy = diff(cfg.grid.yEdges(1:2));
dz = reshape(diff(cfg.grid.zEdges), 1, 1, []);
recoveredMass = sum(field .* (dx * dy * dz), "all");
assert(abs(recoveredMass - particles.mass) < 1e-10);
end

function test_reproducibility()
cfg = lpdm_default_config("demo");
cfg.time.duration = 120;
cfg.time.dt = 5;
cfg.particles.count = 3000;
cfg.output.sampleInterval = 60;
cfg.output.verbose = false;
first = run_simulation(cfg);
second = run_simulation(cfg);
maxDifference = max(abs([ ...
    first.finalParticles.x - second.finalParticles.x; ...
    first.finalParticles.y - second.finalParticles.y; ...
    first.finalParticles.z - second.finalParticles.z]));
assert(maxDifference == 0);
end

function test_average_outputs()
cfg = lpdm_default_config("demo");
cfg.time.duration = 180;
cfg.time.dt = 5;
cfg.particles.count = 3000;
cfg.output.sampleInterval = 30;
cfg.output.averagingWindow = 120;
cfg.output.verbose = false;
result = run_simulation(cfg);
assert(numel(result.concentration) == numel(result.time));
assert(size(result.monitorConcentration, 1) == numel(result.time));
assert(all(isfinite(result.monitorConcentration(:))));
assert(all(result.monitorConcentration(:) >= 0));
end

function test_footprint_import()
filename = string(tempname) + ".csv";
cleanup = onCleanup(@() delete(filename));
footprints = table( ...
    [100; 300], [200; 420], [100; 300], [260; 520], ...
    [0; 0], [45; 85], ...
    VariableNames=["x0", "x1", "y0", "y1", "z0", "z1"]);
writetable(footprints, filename);

cfg = lpdm_default_config("demo");
cfg.scene.mode = "footprints";
cfg.scene.footprintFile = filename;
scene = make_scene(cfg);
assert(numel(scene.buildings) == 2);
assert(abs(scene.buildings(2).height - 85) < 1e-12);
end
