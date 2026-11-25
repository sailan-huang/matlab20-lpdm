function particles = init_particles(cfg, sources)
%INIT_PARTICLES Create a fixed-budget particle population.
%
% Each source receives a configurable share of the particle budget. Particle
% birth times are sampled across the source release window, and particle mass
% is assigned from the source rate so mass can be audited later.

N = round(cfg.particles.count);
counts = floor([sources.share] * N);
counts(end) = N - sum(counts(1:end - 1));
if any(counts < 1)
    error("LPDM:ParticleBudget", ...
        "The particle budget is too small for the enabled sources.");
end

particles = struct();
particles.x = zeros(N, 1);
particles.y = zeros(N, 1);
particles.z = zeros(N, 1);
particles.u = zeros(N, 1);
particles.v = zeros(N, 1);
particles.w = zeros(N, 1);
particles.turbU = zeros(N, 1);
particles.turbV = zeros(N, 1);
particles.turbW = zeros(N, 1);
particles.birthTime = zeros(N, 1);
particles.age = zeros(N, 1);
particles.mass = zeros(N, 1);
particles.sourceId = zeros(N, 1);
particles.state = zeros(N, 1); % 0 unborn, 1 airborne, 2 building,
                               % 3 ground, 4 rain-washed, 5 left domain

offset = 0;
for k = 1:numel(sources)
    n = counts(k);
    idx = offset + (1:n);
    source = sources(k);
    positions = sample_source_positions(source, n);
    particles.x(idx) = positions(:, 1);
    particles.y(idx) = positions(:, 2);
    particles.z(idx) = positions(:, 3);
    particles.sourceId(idx) = source.index;
    particles.birthTime(idx) = source.startTime + ...
        rand(n, 1) * (source.stopTime - source.startTime);
    emittedMass = source.rate * (source.stopTime - source.startTime);
    particles.mass(idx) = emittedMass / n;
    if source.type == "point"
        particles.w(idx) = source.exitVelocity;
    end
    offset = offset + n;
end

% Mix particles from different sources so plotting/rendering does not depend
% on source order.
order = randperm(N);
fields = fieldnames(particles);
for k = 1:numel(fields)
    value = particles.(fields{k});
    particles.(fields{k}) = value(order);
end
end

function positions = sample_source_positions(source, n)
switch source.type
    case "point"
        positions = repmat(source.position, n, 1);
        positions(:, 1:2) = positions(:, 1:2) + 0.5 * randn(n, 2);

    case "line"
        t = rand(n, 1);
        positions = source.start + t .* (source.end - source.start);
        direction = source.end - source.start;
        direction = direction / max(norm(direction), eps);
        normal = [-direction(2), direction(1)];
        positions = positions + (rand(n, 1) - 0.5) * source.width * normal;
        positions = [positions, source.height + 0.5 * rand(n, 1)];

    case "area"
        positions = [ ...
            source.bounds(1, 1) + rand(n, 1) * diff(source.bounds(1, :)), ...
            source.bounds(2, 1) + rand(n, 1) * diff(source.bounds(2, :)), ...
            source.height + 2 * rand(n, 1)];

    otherwise
        error("LPDM:UnknownSourceType", ...
            "Unknown source type '%s'.", source.type);
end
end
