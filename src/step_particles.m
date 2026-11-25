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
validate_wind_output(uMean, vMean, wMean, numel(particles.x));

rhoH = exp(-dt / cfg.turbulence.timeScaleHorizontal);
rhoV = exp(-dt / cfg.turbulence.timeScaleVertical);
horizontalSpeed = hypot(uMean, vMean);
sigmaH = cfg.turbulence.intensityHorizontal .* ...
    max(horizontalSpeed, cfg.turbulence.minimumVelocityScale);
sigmaV = cfg.turbulence.intensityVertical .* ...
    max(horizontalSpeed, cfg.turbulence.minimumVelocityScale);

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

    collisionFunction = str2func(char(cfg.modules.collision));
    [moved, collisionInfo] = collisionFunction(previous, moved, scene, cfg);
    validate_collision_output(moved, collisionInfo, size(previous));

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
    particles.state(activeIdx(collisionInfo.deposit)) = 2;
    particles.state(activeIdx(hitGround)) = 3;
    particles.state(activeIdx(outside)) = 5;
end

rainFunction = str2func(char(cfg.modules.rainClearance));
clearanceRate = rainFunction(t, cfg);
if ~isscalar(clearanceRate) || ~isfinite(clearanceRate) || clearanceRate < 0
    error("LPDM:RainModuleOutput", ...
        "Rain clearance must return one finite, non-negative scalar.");
end
if clearanceRate > 0
    wetProbability = 1 - exp(-clearanceRate * dt);
    airborne = particles.state == 1;
    washed = airborne & rand(size(particles.state)) < wetProbability;
    particles.state(washed) = 4;
end

expired = particles.state == 1 & particles.age > cfg.particles.lifeTime;
particles.state(expired) = 5;
end

function validate_wind_output(uMean, vMean, wMean, n)
outputs = {uMean, vMean, wMean};
names = ["uMean", "vMean", "wMean"];
for k = 1:numel(outputs)
    value = outputs{k};
    if ~isnumeric(value) || numel(value) ~= n || any(~isfinite(value(:)))
        error("LPDM:WindModuleOutput", ...
            "%s must be a finite numeric array with %d entries.", names(k), n);
    end
end
end

function validate_collision_output(positions, info, expectedSize)
requiredFields = ["hit", "deposit", "hitTime", "normal", "buildingId"];
if ~isequal(size(positions), expectedSize)
    error("LPDM:CollisionModuleOutput", ...
        "Collision positions must preserve the input array size.");
end
for field = requiredFields
    if ~isfield(info, field)
        error("LPDM:CollisionModuleOutput", ...
            "Collision output is missing field '%s'.", field);
    end
end
if ~isequal(size(info.hit), [expectedSize(1), 1]) || ...
        ~isequal(size(info.deposit), [expectedSize(1), 1]) || ...
        ~isequal(size(info.hitTime), [expectedSize(1), 1]) || ...
        ~isequal(size(info.normal), [expectedSize(1), 3]) || ...
        ~isequal(size(info.buildingId), [expectedSize(1), 1])
    error("LPDM:CollisionModuleOutput", ...
        "Collision output arrays have inconsistent sizes.");
end
end
