%RUN_RAIN_PLOT_CHECK Validate numerical consistency of the rain sensitivity code.

root = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(root, "src"));

rates = [1, 5, 10, 25, 50];
expectedBase = [ ...
    3.9563e-4, ...
    1.6929e-3, ...
    3.0367e-3, ...
    6.3909e-3, ...
    1.1024e-2];

actualBase = arrayfun(@rain_spectrum_integral, rates);
relativeError = abs(actualBase - expectedBase) ./ expectedBase;
assert(all(relativeError < 2e-3), ...
    "Rain spectrum integral drifted from the values used by run_lpdm.");

dp = [2.5, 10, 30, 100];
lambda = rain_scavenging_coefficient(dp, rates);
residual = exp(-lambda * 5000 / 3);
assert(all(isfinite(lambda(:))) && all(lambda(:) >= 0));
assert(all(lambda(:, 2) >= lambda(:, 1)));
assert(all(residual(:) >= 0 & residual(:) <= 1 + 1e-12));

fprintf("Rain sensitivity check passed.\n");
fprintf("Base coefficient at 50 mm/h: %.6g 1/s\n", actualBase(end));
