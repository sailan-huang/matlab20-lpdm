function particles = step_particles(particles, scene, sources, cfg, t, dt)
%STEP_PARTICLES Advance every active particle by one time step.
%
% The update order is deliberately explicit:
%   1. background wind and turbulence,
%   2. point-source buoyancy,
%   3. dry deposition,
%   4. small sub-steps with building and boundary checks,
%   5. rain removal and lifetime removal.

particles.age = max(t - particles.birthTime, 0);
active = particles.state == 1;
if ~any(active)
    return;
end

windFunction = str2func(char(cfg.modules.windField));
[uMean, vMean, wMean] = windFunction( ...
    particles.x, particles.y, particles.z, cfg);

rhoH = exp(-dt / cfg.turbulence.timeScaleHorizontal);
rhoV = exp(-dt / cfg.turbulence.timeScaleVertical);
horizontalSpeed = hypot(uMean, vMean);
sigmaH = cfg.turbulence.intensityHorizontal .* ...
    max(horizontalSpeed, cfg.wind.minimumSpeed);
sigmaV = cfg.turbulence.intensityVertical .* ...
    max(horizontalSpeed, cfg.wind.minimumSpeed);

particles.turbU = rhoH * particles.turbU + ...
    sigmaH .* sqrt(max(1 - rhoH ^ 2, 0)) .* randn(size(particles.turbU));
particles.turbV = rhoH * particles.turbV + ...
    sigmaH .* sqrt(max(1 - rhoH ^ 2, 0)) .* randn(size(particles.turbV));
particles.turbW = rhoV * particles.turbW + ...
    sigmaV .* sqrt(max(1 - rhoV ^ 2, 0)) .* randn(size(particles.turbW));

u = uMean + particles.turbU;
v = vMean + particles.turbV;
w = wMean + particles.turbW - cfg.particles.dryDepositionVelocity;

% Add a short, decaying initial plume rise for elevated point sources.
for k = 1:numel(sources)
    source = sources(k);
    if source.type ~= "point"
        continue;
    end
    mask = active & particles.sourceId == source.index;
    buoyancyDuration = max(20, source.exitVelocity * 10);
    w(mask) = w(mask) + source.exitVelocity .* ...
        exp(-particles.age(mask) / buoyancyDuration);
end

maxDisplacement = max(hypot(hypot(u(active), v(active)), w(active))) * dt;
nSubsteps = ceil(maxDisplacement / cfg.numerics.maxSubstepDistance);
nSubsteps = max(1, min(nSubsteps, 12));
subDt = dt / nSubsteps;

for sub = 1:nSubsteps
    active = particles.state == 1;
    if ~any(active)
        break;
    end

    previous = [particles.x(active), particles.y(active), particles.z(active)];
    moved = previous;
    moved(:, 1) = moved(:, 1) + u(active) * subDt;
    moved(:, 2) = moved(:, 2) + v(active) * subDt;
    moved(:, 3) = moved(:, 3) + w(active) * subDt;

    hitBuilding = occupancy_at(scene, moved(:, 1), moved(:, 2), moved(:, 3));
    if any(hitBuilding)
        moved(hitBuilding, :) = previous(hitBuilding, :);
    end

    hitGround = moved(:, 3) <= cfg.domain.z(1);
    moved(hitGround, 3) = cfg.domain.z(1);

    outside = moved(:, 1) < cfg.domain.x(1) | ...
        moved(:, 1) > cfg.domain.x(2) | ...
        moved(:, 2) < cfg.domain.y(1) | ...
        moved(:, 2) > cfg.domain.y(2) | ...
        moved(:, 3) > cfg.domain.z(2);

    particles.x(active) = moved(:, 1);
    particles.y(active) = moved(:, 2);
    particles.z(active) = moved(:, 3);

    activeIdx = find(active);
    particles.state(activeIdx(hitBuilding)) = 2;
    particles.state(activeIdx(hitGround)) = 3;
    particles.state(activeIdx(outside)) = 5;
end

rainFunction = str2func(char(cfg.modules.rainClearance));
clearanceRate = rainFunction(t, cfg);
if clearanceRate > 0
    wetProbability = 1 - exp(-clearanceRate * dt);
    airborne = particles.state == 1;
    washed = airborne & rand(size(particles.state)) < wetProbability;
    particles.state(washed) = 4;
end

expired = particles.state == 1 & particles.age > cfg.particles.lifeTime;
particles.state(expired) = 5;
end

function inside = occupancy_at(scene, x, y, z)
inside = false(size(x));
valid = x >= scene.domain.x(1) & x < scene.domain.x(2) & ...
    y >= scene.domain.y(1) & y < scene.domain.y(2) & ...
    z >= scene.domain.z(1) & z < scene.domain.z(2);
if ~any(valid)
    return;
end

ix = floor((x(valid) - scene.origin(1)) / scene.cellSize) + 1;
iy = floor((y(valid) - scene.origin(2)) / scene.cellSize) + 1;
iz = floor((z(valid) - scene.origin(3)) / scene.cellSize) + 1;
ix = max(1, min(scene.gridSize(1), ix));
iy = max(1, min(scene.gridSize(2), iy));
iz = max(1, min(scene.gridSize(3), iz));
linearIndex = sub2ind(scene.gridSize, ix, iy, iz);
inside(valid) = scene.occ(linearIndex);
end
