function concentration = compute_concentration(particles, cfg)
%COMPUTE_CONCENTRATION Bin airborne particle mass into a regular 3D grid.
%
% Returned units are grams per cubic metre. Only airborne particles
% (state == 1) contribute to the snapshot concentration.

xEdges = cfg.grid.xEdges;
yEdges = cfg.grid.yEdges;
zEdges = cfg.grid.zEdges;
nx = numel(xEdges) - 1;
ny = numel(yEdges) - 1;
nz = numel(zEdges) - 1;

airborne = particles.state == 1;
x = particles.x(airborne);
y = particles.y(airborne);
z = particles.z(airborne);
mass = particles.mass(airborne);

ix = floor((x - xEdges(1)) ./ diff(xEdges(1:2))) + 1;
iy = floor((y - yEdges(1)) ./ diff(yEdges(1:2))) + 1;
iz = zeros(size(z));
for k = 1:nz
    iz(z >= zEdges(k) & z < zEdges(k + 1)) = k;
end

valid = ix >= 1 & ix <= nx & iy >= 1 & iy <= ny & iz >= 1 & iz <= nz;
gridMass = zeros(nx, ny, nz);
if any(valid)
    linearIndex = sub2ind([nx, ny, nz], ix(valid), iy(valid), iz(valid));
    gridMass = accumarray(linearIndex, mass(valid), [nx * ny * nz, 1]);
    gridMass = reshape(gridMass, [nx, ny, nz]);
end

dx = diff(xEdges(1:2));
dy = diff(yEdges(1:2));
dz = reshape(diff(zEdges), 1, 1, []);
cellVolume = dx * dy * dz;
concentration = gridMass ./ cellVolume;
end
