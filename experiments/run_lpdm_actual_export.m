function exportData = run_lpdm_actual_export(timeEnd)
%RUN_LPDM_ACTUAL_EXPORT Run the final particle engine without the GUI.
%
% This function mirrors the physical update in run_lpdm.m while removing only
% the UI drawing. It exports the time histories used in the final sensitivity
% figure, so the deposition curves are driven by the actual particle states,
% collisions, wet fall and mass ledger.

if nargin < 1 || isempty(timeEnd)
    timeEnd = 1200;
end

root = fileparts(fileparts(mfilename("fullpath")));
resultDir = fullfile(root, "results");
if ~exist(resultDir, "dir"), mkdir(resultDir); end

caseSpecs = [
    make_case("rain", 5,  3.5)
    make_case("rain", 25, 3.5)
    make_case("rain", 50, 3.5)
    make_case("wind", 25, 2.0)
    make_case("wind", 25, 8.0)];

caseResults = cell(size(caseSpecs));
caseTables = cell(size(caseSpecs));
for k = 1:numel(caseSpecs)
    spec = caseSpecs(k);
    fprintf("Final engine case %d/%d: %s, R=%g mm/h, U10=%g m/s\n", ...
        k, numel(caseSpecs), spec.kind, spec.rainRate, spec.windSpeed);
    caseResults{k} = simulate_case(spec.windSpeed, spec.rainRate, ...
        20261213, timeEnd);

    nRows = numel(caseResults{k}.time);
    if nRows > 0
        caseTables{k} = table( ...
            repmat(string(spec.kind), nRows, 1), ...
            repmat(spec.rainRate, nRows, 1), ...
            repmat(spec.windSpeed, nRows, 1), ...
            caseResults{k}.time(:), ...
            caseResults{k}.rainProfile(:), ...
            caseResults{k}.windProfile(:), ...
            caseResults{k}.dryLoading(:), ...
            caseResults{k}.wetLoading(:), ...
            VariableNames=["CaseKind", "RainRate_mm_h", ...
            "WindSpeed_m_s", "Time_s", "RainProfile_mm_h", ...
            "WindProfile_m_s", "DryLoading_g_m2", "WetLoading_g_m2"]);
    end
end

exportData = struct();
exportData.timeEnd = timeEnd;
exportData.caseSpecs = caseSpecs;
exportData.caseResults = caseResults;

save(fullfile(resultDir, "lpdm_actual_deposition_histories.mat"), ...
    "exportData", "-v7.3");

historyTable = vertcat(caseTables{:});
writetable(historyTable, ...
    fullfile(resultDir, "lpdm_actual_deposition_histories.csv"));

fprintf("Saved actual histories to results/.\n");
end

function spec = make_case(kind, rainRate, windSpeed)
spec = struct("kind", kind, "rainRate", rainRate, ...
    "windSpeed", windSpeed);
end

function result = simulate_case(windSpeed, rainRate, seed, timeEnd)
rng(seed, "twister");
dt = 1;

buildings = zeros(6 * 5, 6);
row = 0;
for i = 1:6
    for j = 1:5
        row = row + 1;
        x0 = 100 + (i - 1) * 100;
        y0 = 100 + (j - 1) * 100;
        buildings(row, :) = [x0, x0 + 50, y0, y0 + 50, ...
            0, 30 + 40 * rand()];
    end
end

stackPosition = [50, 300];
stackHeight = 80;
stackRadius = 4;
roadX = 160;
roadWidth = 20;
roadYMin = 80;
roadYMax = 280;
areaX = [300, 600];
areaY = [300, 550];

timeScale = [8, 8, 5];
sigma0 = [0.8, 1.5, 0.8];
rho = exp(-dt ./ timeScale);
noiseScale = sigma0 .* sqrt(1 - rho .^ 2);

maxParticles = 50000;
particles.pos = zeros(maxParticles, 3);
particles.up = zeros(maxParticles, 3);
particles.state = zeros(maxParticles, 1);
particles.dp = zeros(maxParticles, 1);
particles.age = zeros(maxParticles, 1);
particles.type = zeros(maxParticles, 1);
particles.mass = zeros(maxParticles, 1);

active = 0;
mEmit = 0;
mDry = 0;
mWet = 0;
mExit = 0;
rainStart = 200;
rainEnd = 800;
groundArea = 800 * 600;

timeHistory = 0;
dryHistory = 0;
wetHistory = 0;
rainHistory = 0;
windHistory = windSpeed;

if rainRate > 0
    [lambda, wetFallSpeed] = calc_rain_params(rainRate, 1.0);
else
    lambda = 0;
    wetFallSpeed = 4.0;
end

for it = 2:timeEnd / dt
    t = (it - 1) * dt;

    nPoint = 10;
    nLine = 15;
    nArea = 15;
    nNew = nPoint + nLine + nArea;
    if active + nNew <= maxParticles
        massPoint = 1.0 * dt / nPoint;
        massLine = 1.5 * dt / nLine;
        massArea = 1.5 * dt / nArea;

        first = active + 1;
        last = active + nPoint;
        angle = 2 * pi * rand(nPoint, 1);
        radius = stackRadius * sqrt(rand(nPoint, 1));
        particles.pos(first:last, 1) = ...
            stackPosition(1) + radius .* cos(angle);
        particles.pos(first:last, 2) = ...
            stackPosition(2) + radius .* sin(angle);
        particles.pos(first:last, 3) = stackHeight;
        particles.type(first:last) = 1;
        particles.state(first:last) = 1;
        particles.mass(first:last) = massPoint;

        first = last + 1;
        last = first + nLine - 1;
        particles.pos(first:last, 1) = roadX + ...
            roadWidth * (rand(nLine, 1) - 0.5);
        particles.pos(first:last, 2) = roadYMin + ...
            (roadYMax - roadYMin) * rand(nLine, 1);
        particles.pos(first:last, 3) = 1.0;
        particles.type(first:last) = 2;
        particles.state(first:last) = 1;
        particles.mass(first:last) = massLine;

        first = last + 1;
        last = first + nArea - 1;
        particles.pos(first:last, 1) = areaX(1) + ...
            diff(areaX) * rand(nArea, 1);
        particles.pos(first:last, 2) = areaY(1) + ...
            diff(areaY) * rand(nArea, 1);
        particles.pos(first:last, 3) = 1 + 5 * rand(nArea, 1);
        particles.type(first:last) = 3;
        particles.state(first:last) = 1;
        particles.mass(first:last) = massArea;

        newIndices = active + 1:last;
        particles.dp(newIndices) = 0.1 + 19.9 * rand(nNew, 1);
        mEmit = mEmit + sum(particles.mass(newIndices));
        active = last;
    end

    for i = 1:active
        if particles.state(i) == 2 || particles.state(i) == 4
            continue;
        end
        x0 = particles.pos(i, :);

        [uMean, vMean, sigmaEnhancement] = calc_wind( ...
            x0(1), x0(2), x0(3), buildings, windSpeed, 0, 0.25);
        particles.up(i, :) = rho .* particles.up(i, :) + ...
            noiseScale .* sigmaEnhancement .* randn(1, 3);

        if particles.state(i) == 1
            particles.age(i) = particles.age(i) + dt;
            dzRise = 0;
            if particles.type(i) == 1
                verticalVelocity0 = 5.0 * sqrt(max(0, 1 - 293 / 373));
                dzRise = verticalVelocity0 * 12 * ...
                    exp(-particles.age(i) / 12) * (1 - exp(-dt / 12));
            end
            dryVelocity = 0.002 * particles.dp(i) ^ 2 / 100;
            uVelocity = uMean + particles.up(i, 1);
            vVelocity = vMean + particles.up(i, 2);
            wVelocity = particles.up(i, 3) + dzRise / dt - dryVelocity;

            if rainRate > 0 && t >= rainStart && t <= rainEnd
                captureProbability = 1 - exp(-lambda * dt);
                if rand() < captureProbability
                    particles.state(i) = 3;
                end
            end
        elseif particles.state(i) == 3
            uVelocity = uMean;
            vVelocity = vMean;
            wVelocity = -wetFallSpeed;
        end

        x1 = x0 + [uVelocity, vVelocity, wVelocity] * dt;
        [isHit, sBest, hitPoint, faceNormal] = check_collision( ...
            x0, x1, buildings);

        if isHit
            particles.pos(i, :) = hitPoint;
            if particles.state(i) == 1
                if faceNormal(3) == 1 || rand() < 0.2
                    particles.state(i) = 2;
                    mDry = mDry + particles.mass(i);
                else
                    slideVelocity = [uVelocity, vVelocity, wVelocity] - ...
                        dot([uVelocity, vVelocity, wVelocity], faceNormal) ...
                        * faceNormal;
                    particles.pos(i, :) = hitPoint + ...
                        slideVelocity * (1 - sBest) * dt;
                end
            elseif particles.state(i) == 3
                particles.state(i) = 4;
                mWet = mWet + particles.mass(i);
            end
        else
            particles.pos(i, :) = x1;
        end

        if particles.pos(i, 3) <= 0
            particles.pos(i, 3) = 0;
            if particles.state(i) == 1
                particles.state(i) = 2;
                mDry = mDry + particles.mass(i);
            elseif particles.state(i) == 3
                particles.state(i) = 4;
                mWet = mWet + particles.mass(i);
            end
        elseif particles.pos(i, 1) > 800 || particles.pos(i, 1) < 0 || ...
                particles.pos(i, 2) > 600 || particles.pos(i, 2) < 0 || ...
                particles.pos(i, 3) > 200
            particles.state(i) = 2;
            mExit = mExit + particles.mass(i);
        end
    end

    if mod(it, 2) == 0
        timeHistory(end + 1, 1) = t;
        dryHistory(end + 1, 1) = mDry / groundArea;
        wetHistory(end + 1, 1) = mWet / groundArea;
        rainHistory(end + 1, 1) = rainRate * ...
            (t >= rainStart && t <= rainEnd);
        windHistory(end + 1, 1) = windSpeed;
    end
end

result = struct();
result.time = timeHistory;
result.dryLoading = dryHistory;
result.wetLoading = wetHistory;
result.rainProfile = rainHistory;
result.windProfile = windHistory;
result.mEmit = mEmit;
result.mDry = mDry;
result.mWet = mWet;
result.mExit = mExit;
end

function [lambda, fallSpeed] = calc_rain_params(rainRate, efficiency)
diameterMm = linspace(0, 12, 10000);
diameterM = diameterMm * 1e-3;
dropDensity = 8000 * exp(-(4.1 * rainRate ^ (-0.21)) * diameterMm);
terminalVelocity = 9.65 - 10.3 * exp(-0.6 * diameterMm);
terminalVelocity(diameterMm < 0.6) = 0;
integrandLambda = (pi / 4) * diameterM .^ 2 .* ...
    terminalVelocity .* dropDensity;
lambda = efficiency * trapz(diameterMm, integrandLambda);
integrandFall = (pi / 4) * diameterM .^ 2 .* ...
    terminalVelocity .^ 2 .* dropDensity;
fallSpeed = trapz(diameterMm, integrandFall) / ...
    trapz(diameterMm, integrandLambda);
end

function [uVelocity, vVelocity, sigmaEnhancement] = calc_wind( ...
    x, y, z, buildings, windSpeed, windDirectionDeg, alpha)
z = max(z, 1);
theta = deg2rad(windDirectionDeg);
streamwise = [cos(theta), sin(theta)];
crosswise = [-sin(theta), cos(theta)];
s = x * streamwise(1) + y * streamwise(2);
q = x * crosswise(1) + y * crosswise(2);

uStreamwise = windSpeed * (z / 10) ^ alpha;
uCrosswise = 0;
maxWake = 0;
maxBypass = 0;
maxSigma = 0;

for b = 1:size(buildings, 1)
    box = buildings(b, :);
    height = box(6) - box(5);
    width = box(4) - box(3);
    centerY = (box(3) + box(4)) / 2;
    boundaries = [box(1), box(2)] .* streamwise(1) + ...
        [centerY, centerY] * streamwise(2);
    sIn = min(boundaries);
    sOut = max(boundaries);
    qCenter = box(1) * crosswise(1) + centerY * crosswise(2);

    if s < sIn && s > sIn - 2 * height && abs(q - qCenter) < width
        eta = (q - qCenter) / (width / 2);
        bypass = 0.9 * (1 - z / height) * exp(-(sIn - s) / height) ...
            * eta * exp(-0.5 * eta ^ 2);
        if abs(bypass) > abs(maxBypass), maxBypass = bypass; end
    end

    if s >= sOut && s < sOut + 6 * height && ...
            abs(q - qCenter) < width / 2 + 5 && z <= box(6)
        distance = s - sOut;
        wake = (1 - z / height) * exp(-distance / (3 * height));
        if wake > maxWake, maxWake = wake; end
        sigma = 0.8 * exp(-distance / (3 * height));
        if sigma > maxSigma, maxSigma = sigma; end
    end
end

uStreamwise = uStreamwise * (1 - 0.65 * maxWake);
uCrosswise = uCrosswise + uStreamwise * maxBypass;
sigmaEnhancement = 1 + maxSigma;
uVelocity = uStreamwise * streamwise(1) + uCrosswise * crosswise(1);
vVelocity = uStreamwise * streamwise(2) + uCrosswise * crosswise(2);
end

function [hit, bestS, hitPoint, faceNormal] = check_collision( ...
    startPoint, endPoint, buildings)
faceNormals = [1 0 0; -1 0 0; 0 1 0; 0 -1 0; 0 0 1; 0 0 -1];
bestS = inf;
hitPoint = [];
faceNormal = [0 0 0];
delta = endPoint - startPoint;

for b = 1:size(buildings, 1)
    box = buildings(b, :);
    facePoints = [
        box(2), box(3), box(5);
        box(1), box(3), box(5);
        box(1), box(4), box(5);
        box(1), box(3), box(5);
        box(1), box(3), box(6);
        box(1), box(3), box(5)];
    for f = 1:6
        normal = faceNormals(f, :);
        s0 = (startPoint - facePoints(f, :)) * normal.';
        s1 = (endPoint - facePoints(f, :)) * normal.';
        if s0 >= 0 && s1 < 0
            denominator = delta * normal.';
            if abs(denominator) < 1e-12, continue; end
            s = ((facePoints(f, :) - startPoint) * normal.') / denominator;
            if s >= 0 && s <= 1
                crossing = startPoint + s * delta;
                if is_inside_face(crossing, f, box, 1e-9) && s < bestS
                    bestS = s;
                    hitPoint = crossing;
                    faceNormal = normal;
                end
            end
        end
    end
end
hit = isfinite(bestS);
end

function inside = is_inside_face(point, face, box, tolerance)
switch face
    case {1, 2}
        inside = point(2) >= box(3) - tolerance && ...
            point(2) <= box(4) + tolerance && ...
            point(3) >= box(5) - tolerance && ...
            point(3) <= box(6) + tolerance;
    case {3, 4}
        inside = point(1) >= box(1) - tolerance && ...
            point(1) <= box(2) + tolerance && ...
            point(3) >= box(5) - tolerance && ...
            point(3) <= box(6) + tolerance;
    case {5, 6}
        inside = point(1) >= box(1) - tolerance && ...
            point(1) <= box(2) + tolerance && ...
            point(2) >= box(3) - tolerance && ...
            point(2) <= box(4) + tolerance;
    otherwise
        inside = false;
end
end
