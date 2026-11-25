%RUN_CONVERGENCE_STUDY Particle-count sensitivity for global metrics and plume.

root = fileparts(fileparts(mfilename("fullpath")));
addpath(root);
addpath(fullfile(root, "config"));
addpath(fullfile(root, "src"));

particleCounts = [4000, 8000, 16000, 32000];
rows = numel(particleCounts);
particleCount = particleCounts(:);
airbornePct = zeros(rows, 1);
buildingPct = zeros(rows, 1);
groundPct = zeros(rows, 1);
leftPct = zeros(rows, 1);
plumeCentroidX = zeros(rows, 1);
plumeCentroidY = zeros(rows, 1);
relativeL1Pct = zeros(rows, 1);
referenceField = [];
normalizedFields = cell(rows, 1);

for k = 1:rows
    cfg = lpdm_default_config("demo");
    cfg.time.duration = 600;
    cfg.particles.count = particleCounts(k);
    cfg.output.verbose = false;
    result = run_simulation(cfg);
    percentages = 100 * result.finalMass / result.initialMass;
    airbornePct(k) = percentages(2);
    buildingPct(k) = percentages(3);
    groundPct(k) = percentages(4);
    leftPct(k) = percentages(6);

    airborne = result.finalParticles.state == 1;
    plumeCentroidX(k) = mean(result.finalParticles.x(airborne));
    plumeCentroidY(k) = mean(result.finalParticles.y(airborne));

    field = result.concentration{end} / max(sum(result.concentration{end}, "all"), eps);
    normalizedFields{k} = field;
    if k == rows
        referenceField = field;
    end
end

for k = 1:rows
    relativeL1Pct(k) = 100 * 0.5 * ...
        sum(abs(normalizedFields{k}(:) - referenceField(:)));
end

summary = table(particleCount, airbornePct, buildingPct, groundPct, ...
    leftPct, plumeCentroidX, plumeCentroidY, relativeL1Pct);
disp(summary);

resultDir = fullfile(root, "results");
if ~exist(resultDir, "dir"), mkdir(resultDir); end
writetable(summary, fullfile(resultDir, "particle_convergence.csv"));
