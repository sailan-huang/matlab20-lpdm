function [positions, info] = resolve_building_collision( ...
    previousPositions, proposedPositions, scene, cfg)
%RESOLVE_BUILDING_COLLISION Swept segment collision against building boxes.
%
% Replaceable module contract:
%   [positions, info] = module(previousPositions, proposedPositions, scene, cfg)
%
% Optional outputs:
%   info.hit        N-by-1 logical, any building contact
%   info.deposit    N-by-1 logical, particle becomes surface deposit
%   info.hitTime    N-by-1 fraction of the step at first contact
%   info.normal     N-by-3 outward normal at first contact
%   info.buildingId N-by-1 building index, zero when no hit
%
% Modes:
%   "stick"   - always attach
%   "slide"   - remove the normal component and continue along the wall
%   "reflect" - reverse the normal component with a restitution coefficient
%   "mixed"   - probabilistically deposit, slide or reflect

if size(previousPositions, 1) ~= size(proposedPositions, 1)
    error("LPDM:CollisionInput", ...
        "Previous and proposed position arrays must have the same row count.");
end

nParticles = size(previousPositions, 1);
positions = proposedPositions;
hit = false(nParticles, 1);
deposit = false(nParticles, 1);
hitTime = inf(nParticles, 1);
normal = zeros(nParticles, 3);
buildingId = zeros(nParticles, 1, "int32");

% Sub-step lengths are below half a grid cell. Sampling the swept segment
% therefore supplies a small, reliable candidate set; the actual test below
% is still an exact segment/AABB intersection.
candidateIds = zeros(nParticles, 5, "int32");
fractions = [0, 0.25, 0.5, 0.75, 1];
for sampleIndex = 1:numel(fractions)
    samplePoint = previousPositions + ...
        fractions(sampleIndex) * (proposedPositions - previousPositions);
    candidateIds(:, sampleIndex) = building_id_at(scene, samplePoint);
end

for slot = 1:size(candidateIds, 2)
    ids = candidateIds(:, slot);
    testMask = ids > 0;
    if ~any(testMask)
        continue;
    end
    rows = find(testMask);
    for k = 1:numel(rows)
        row = rows(k);
        id = double(ids(row));
        [doesHit, tEntry, entryNormal] = segment_box_intersection( ...
            previousPositions(row, :), proposedPositions(row, :), ...
            scene.buildings(id));
        if doesHit && tEntry < hitTime(row)
            hit(row) = true;
            hitTime(row) = tEntry;
            normal(row, :) = entryNormal;
            buildingId(row) = id;
        end
    end
end

for row = find(hit).'
    travel = proposedPositions(row, :) - previousPositions(row, :);
    contact = previousPositions(row, :) + hitTime(row) * travel;
    wallNormal = normal(row, :);
    if norm(wallNormal) < 0.5
        wallNormal = nearest_face_normal(contact, scene.buildings(double(buildingId(row))));
        normal(row, :) = wallNormal;
    end

    switch lower(string(cfg.collision.mode))
        case "stick"
            shouldDeposit = true;
            shouldSlide = false;
        case "slide"
            shouldDeposit = false;
            shouldSlide = true;
        case "reflect"
            shouldDeposit = false;
            shouldSlide = false;
        case "mixed"
            shouldDeposit = rand() < cfg.collision.depositProbability;
            shouldSlide = ~shouldDeposit && ...
                rand() < cfg.collision.slideProbability;
        otherwise
            error("LPDM:CollisionMode", ...
                "Unknown collision mode '%s'.", cfg.collision.mode);
    end

    if shouldDeposit
        deposit(row) = true;
        positions(row, :) = contact + cfg.collision.skinDistance * wallNormal;
        continue;
    end

    remaining = (1 - hitTime(row)) * travel;
    normalComponent = dot(remaining, wallNormal);
    tangent = remaining - normalComponent * wallNormal;
    if shouldSlide
        correctedRemaining = tangent;
    else
        correctedRemaining = tangent - ...
            cfg.collision.restitution * normalComponent * wallNormal;
    end
    positions(row, :) = contact + correctedRemaining + ...
        cfg.collision.skinDistance * wallNormal;
end

info = struct();
info.hit = hit;
info.deposit = deposit;
info.hitTime = hitTime;
info.normal = normal;
info.buildingId = buildingId;
end

function ids = building_id_at(scene, points)
ids = zeros(size(points, 1), 1, "int32");
valid = points(:, 1) >= scene.domain.x(1) & points(:, 1) < scene.domain.x(2) & ...
    points(:, 2) >= scene.domain.y(1) & points(:, 2) < scene.domain.y(2) & ...
    points(:, 3) >= scene.domain.z(1) & points(:, 3) < scene.domain.z(2);
if ~any(valid)
    return;
end
ix = floor((points(valid, 1) - scene.origin(1)) / scene.cellSize) + 1;
iy = floor((points(valid, 2) - scene.origin(2)) / scene.cellSize) + 1;
iz = floor((points(valid, 3) - scene.origin(3)) / scene.cellSize) + 1;
ix = max(1, min(scene.gridSize(1), ix));
iy = max(1, min(scene.gridSize(2), iy));
iz = max(1, min(scene.gridSize(3), iz));
linearIndex = sub2ind(scene.gridSize, ix, iy, iz);
ids(valid) = scene.buildingId(linearIndex);
end

function [hit, tEntry, entryNormal] = segment_box_intersection(origin, target, box)
% Exact slab test for one axis-aligned bounding box.
delta = target - origin;
tEntry = 0;
tExit = 1;
entryNormal = zeros(1, 3);
lower = [box.x0, box.y0, box.z0];
upper = [box.x1, box.y1, box.z1];

for axis = 1:3
    if abs(delta(axis)) < 1e-12
        if origin(axis) < lower(axis) || origin(axis) > upper(axis)
            hit = false;
            return;
        end
        continue;
    end

    first = (lower(axis) - origin(axis)) / delta(axis);
    second = (upper(axis) - origin(axis)) / delta(axis);
    if first <= second
        entryCandidate = first;
        exitCandidate = second;
        candidateNormal = -unit_axis(axis);
    else
        entryCandidate = second;
        exitCandidate = first;
        candidateNormal = unit_axis(axis);
    end

    if entryCandidate > tEntry
        tEntry = entryCandidate;
        entryNormal = candidateNormal;
    end
    tExit = min(tExit, exitCandidate);
    if tEntry > tExit
        hit = false;
        return;
    end
end

hit = tExit >= 0 && tEntry <= 1;
tEntry = max(tEntry, 0);
end

function normal = nearest_face_normal(point, box)
distances = [
    abs(point(1) - box.x0), abs(point(1) - box.x1), ...
    abs(point(2) - box.y0), abs(point(2) - box.y1), ...
    abs(point(3) - box.z0), abs(point(3) - box.z1)];
[~, face] = min(distances);
normals = [
    -1, 0, 0;
     1, 0, 0;
     0, -1, 0;
     0, 1, 0;
     0, 0, -1;
     0, 0, 1];
normal = normals(face, :);
end

function value = unit_axis(axis)
value = zeros(1, 3);
value(axis) = 1;
end
