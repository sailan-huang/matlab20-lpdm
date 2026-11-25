function scene = make_scene(cfg)
%MAKE_SCENE Create a synthetic 3D urban scene and occupancy grid.
%
% The scene is deliberately geometry-based and deterministic. This keeps the
% first version reproducible while leaving room for a real building footprint
% model later.

domain = cfg.domain;
maxHeight = domain.z(2);
blocksX = cfg.scene.blocksX;
blocksY = cfg.scene.blocksY;
margin = cfg.scene.margin;
roadWidth = cfg.scene.roadWidth;
pitchX = (domain.x(2) - domain.x(1) - 2 * margin) / max(blocksX, 1);
pitchY = (domain.y(2) - domain.y(1) - 2 * margin) / max(blocksY, 1);
buildingWidthX = max(pitchX - roadWidth, 10);
buildingWidthY = max(pitchY - roadWidth, 10);

emptyBuilding = struct("x0", 0, "x1", 0, "y0", 0, "y1", 0, ...
    "z0", 0, "z1", 0, "height", 0);
switch lower(string(cfg.scene.mode))
    case "synthetic"
        buildings = repmat(emptyBuilding, 1, blocksX * blocksY);
        buildingCount = 0;
        for i = 1:blocksX
            x0 = domain.x(1) + margin + (i - 1) * pitchX + roadWidth / 2;
            x1 = x0 + buildingWidthX;
            for j = 1:blocksY
                y0 = domain.y(1) + margin + (j - 1) * pitchY + roadWidth / 2;
                y1 = y0 + buildingWidthY;

                center = [mean([x0, x1]), mean([y0, y1])];
                if is_in_clear_zone(center, cfg.scene.clearZones)
                    continue;
                end

                heightFraction = mod(i * 7 + j * 11, 13) / 12;
                height = cfg.scene.buildingHeight(1) + ...
                    diff(cfg.scene.buildingHeight) * heightFraction;
                if is_tower_block(i, j, blocksX, blocksY)
                    height = min(maxHeight - 20, height * 1.55);
                end
                buildingCount = buildingCount + 1;
                buildings(buildingCount) = struct( ...
                    "x0", x0, "x1", x1, "y0", y0, "y1", y1, ...
                    "z0", 0, "z1", height, "height", height);
            end
        end
        buildings = buildings(1:buildingCount);

    case "footprints"
        buildings = load_building_footprints(cfg.scene.footprintFile, cfg);

    otherwise
        error("LPDM:SceneMode", ...
            "Unknown scene mode '%s'. Use 'synthetic' or 'footprints'.", ...
            cfg.scene.mode);
end

if isempty(buildings)
    buildings = repmat(emptyBuilding, 1, 0);
end

scene = struct();
scene.domain = domain;
scene.buildings = buildings;
scene.cellSize = cfg.scene.occupancyResolution;
scene.origin = [domain.x(1), domain.y(1), domain.z(1)];
scene.gridSize = [
    ceil(diff(domain.x) / scene.cellSize), ...
    ceil(diff(domain.y) / scene.cellSize), ...
    ceil(diff(domain.z) / scene.cellSize)];
scene.occ = false(scene.gridSize);
scene.buildingId = zeros(scene.gridSize, "int32");

for k = 1:numel(buildings)
    b = buildings(k);
    ix = grid_indices(b.x0, b.x1, domain.x(1), scene.cellSize, scene.gridSize(1));
    iy = grid_indices(b.y0, b.y1, domain.y(1), scene.cellSize, scene.gridSize(2));
    iz = grid_indices(b.z0, b.z1, domain.z(1), scene.cellSize, scene.gridSize(3));
    scene.occ(ix, iy, iz) = true;
    scene.buildingId(ix, iy, iz) = k;
end

[scene.mesh.vertices, scene.mesh.faces] = build_box_mesh(buildings);
end

function tf = is_in_clear_zone(point, zones)
tf = false;
for k = 1:size(zones, 1)
    z = zones(k, :);
    if point(1) >= z(1) && point(1) <= z(2) && ...
            point(2) >= z(3) && point(2) <= z(4)
        tf = true;
        return;
    end
end
end

function tf = is_tower_block(i, j, nx, ny)
targets = [2, 2; 2, nx - 1; ny - 1, 3; ny - 2, nx - 2];
tf = any(targets(:, 1) == i & targets(:, 2) == j);
end

function idx = grid_indices(lo, hi, origin, cellSize, n)
idx = floor((lo - origin) / cellSize) + 1;
idx = max(1, min(n, idx));
last = floor((hi - origin - eps(max(abs(hi), 1))) / cellSize) + 1;
last = max(idx, min(n, last));
idx = idx:last;
end

function [vertices, faces] = build_box_mesh(buildings)
vertices = zeros(0, 3);
faces = zeros(0, 4);
for k = 1:numel(buildings)
    b = buildings(k);
    base = size(vertices, 1);
    vertices = [vertices; ...
        b.x0, b.y0, b.z0; ...
        b.x1, b.y0, b.z0; ...
        b.x1, b.y1, b.z0; ...
        b.x0, b.y1, b.z0; ...
        b.x0, b.y0, b.z1; ...
        b.x1, b.y0, b.z1; ...
        b.x1, b.y1, b.z1; ...
        b.x0, b.y1, b.z1]; %#ok<AGROW>
    localFaces = [ ...
        1, 4, 3, 2; ...
        5, 6, 7, 8; ...
        1, 2, 6, 5; ...
        2, 3, 7, 6; ...
        3, 4, 8, 7; ...
        4, 1, 5, 8];
    faces = [faces; localFaces + base]; %#ok<AGROW>
end
end
