function buildings = load_building_footprints(filename, cfg)
%LOAD_BUILDING_FOOTPRINTS Load axis-aligned building boxes from CSV.
%
% Required columns:
%   x0, x1, y0, y1
% Optional columns:
%   z0 (default 0), z1, height
%
% Coordinates are metres. This importer is intentionally limited to
% axis-aligned footprints so the occupancy grid and collision solver remain
% transparent. Rotated or polygon buildings should be converted to small
% axis-aligned boxes, or integrated with a matching collision module.

if strlength(string(filename)) == 0 || ~isfile(filename)
    error("LPDM:FootprintFile", ...
        "cfg.scene.footprintFile must point to an existing CSV file.");
end

data = readtable(filename, "Delimiter", ",");
required = ["x0", "x1", "y0", "y1"];
missing = required(~ismember(required, string(data.Properties.VariableNames)));
if ~isempty(missing)
    error("LPDM:FootprintColumns", ...
        "Footprint file is missing columns: %s", strjoin(missing, ", "));
end

n = height(data);
if ~any(strcmpi(data.Properties.VariableNames, "z0"))
    data.z0 = zeros(n, 1);
end
if any(strcmpi(data.Properties.VariableNames, "z1"))
    z1 = data.z1;
elseif any(strcmpi(data.Properties.VariableNames, "height"))
    z1 = data.z0 + data.height;
else
    error("LPDM:FootprintColumns", ...
        "Provide either a z1 column or a height column.");
end

template = struct("x0", 0, "x1", 0, "y0", 0, "y1", 0, ...
    "z0", 0, "z1", 0, "height", 0);
buildings = repmat(template, 1, n);

for k = 1:n
    b = struct("x0", data.x0(k), "x1", data.x1(k), ...
        "y0", data.y0(k), "y1", data.y1(k), ...
        "z0", data.z0(k), "z1", z1(k), "height", z1(k) - data.z0(k));
    if b.x1 <= b.x0 || b.y1 <= b.y0 || b.z1 <= b.z0
        error("LPDM:FootprintGeometry", ...
            "Building row %d has non-positive dimensions.", k);
    end
    b.x0 = max(b.x0, cfg.domain.x(1));
    b.x1 = min(b.x1, cfg.domain.x(2));
    b.y0 = max(b.y0, cfg.domain.y(1));
    b.y1 = min(b.y1, cfg.domain.y(2));
    b.z0 = max(b.z0, cfg.domain.z(1));
    b.z1 = min(b.z1, cfg.domain.z(2));
    b.height = b.z1 - b.z0;
    if b.x1 <= b.x0 || b.y1 <= b.y0 || b.z1 <= b.z0
        error("LPDM:FootprintGeometry", ...
            "Building row %d lies outside the calculation domain.", k);
    end
    buildings(k) = b;
end
end
