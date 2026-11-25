function values = sample_concentration_at_points(concentration, cfg, points)
%SAMPLE_CONCENTRATION_AT_POINTS Interpolate concentration at receptor points.

xCenters = 0.5 * (cfg.grid.xEdges(1:end - 1) + cfg.grid.xEdges(2:end));
yCenters = 0.5 * (cfg.grid.yEdges(1:end - 1) + cfg.grid.yEdges(2:end));
zCenters = 0.5 * (cfg.grid.zEdges(1:end - 1) + cfg.grid.zEdges(2:end));
[X, Y, Z] = meshgrid(xCenters, yCenters, zCenters);
values = interp3(X, Y, Z, permute(concentration, [2, 1, 3]), ...
    points(:, 1), points(:, 2), points(:, 3), "linear", 0);
values = reshape(values, 1, []);
end
