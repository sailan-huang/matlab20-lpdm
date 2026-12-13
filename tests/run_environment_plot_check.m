%RUN_ENVIRONMENT_PLOT_CHECK Validate the rain/wind deposition figure model.

root = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(root, "src"));

dry11 = deposition_mass_balance(2, 25, 1200);
dry35 = deposition_mass_balance(3.5, 25, 1200);
wet5 = deposition_mass_balance(3.5, 5, 1200);
wet50 = deposition_mass_balance(3.5, 50, 1200);

assert(all(isfinite(dry11.dryLoading)));
assert(all(dry11.dryLoading >= 0));
assert(dry11.dryLoading(end) > dry35.dryLoading(end));
assert(wet50.wetLoading(end) > wet5.wetLoading(end));
assert(all(diff(wet5.wetLoading) >= -1e-14));
assert(all(diff(wet50.wetLoading) >= -1e-14));

fprintf("Environment plot check passed.\n");
fprintf("Dry loading: U=2 -> %.6g, U=3.5 -> %.6g g/m2\n", ...
    dry11.dryLoading(end), dry35.dryLoading(end));
fprintf("Wet loading: R=5 -> %.6g, R=50 -> %.6g g/m2\n", ...
    wet5.wetLoading(end), wet50.wetLoading(end));
