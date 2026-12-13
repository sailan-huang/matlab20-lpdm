function result = deposition_mass_balance(windSpeed, rainRate, timeEnd)
%DEPOSITION_MASS_BALANCE Reduced-order deposition model from run_lpdm.
%
% This one-box mass balance keeps the input quantities used by the final GUI:
% rain intensity, 10 m wind speed, dry deposition velocity and wet scavenging.
% It is intended for sensitivity figures, not as a replacement for the 3-D
% particle simulation.
%
% Representative settings:
%   particle diameter = 10 um, giving Vd = 0.002*(10^2)/100 m/s;
%   mixing height = 200 m;
%   effective downwind length = 600 m;
%   source strength = 1.0 + 1.5 + 1.5 = 4 g/s;
%   rain window = 200-800 s, matching run_lpdm.

if nargin < 3 || isempty(timeEnd)
    timeEnd = 1200;
end

time = (0:1:timeEnd).';
rainProfile = rainRate .* (time >= 200 & time <= 800);
windProfile = windSpeed * ones(size(time));

particleDiameter = 10; % um, representative value for run_lpdm
dryVelocity = 0.002 * particleDiameter ^ 2 / 100;
mixingHeight = 200;
downwindLength = 600;
sourceRate = 4.0;
groundArea = 800 * 600;

dryLossRate = dryVelocity / mixingHeight;
exitLossRate = windSpeed / downwindLength;

airMass = 0;
dryMass = 0;
wetMass = 0;
exitMass = 0;
emittedMass = 0;

dryLoading = zeros(size(time));
wetLoading = zeros(size(time));
massHistory = zeros(numel(time), 4);
massHistory(1, :) = [airMass, dryMass, wetMass, exitMass];

for k = 1:numel(time)-1
    dt = time(k + 1) - time(k);
    rainRateNow = rainProfile(k);
    if rainRateNow > 0
        wetLossRate = rain_spectrum_integral(rainRateNow);
    else
        wetLossRate = 0;
    end

    totalLossRate = dryLossRate + wetLossRate + exitLossRate;
    emittedStep = sourceRate * dt;
    steadyMass = emittedStep / max(totalLossRate * dt, eps);
    airMassNext = steadyMass + ...
        (airMass - steadyMass) * exp(-totalLossRate * dt);
    massChange = airMassNext - airMass;

    dryIncrement = dryLossRate * (emittedStep - massChange) / totalLossRate;
    wetIncrement = wetLossRate * (emittedStep - massChange) / totalLossRate;
    exitIncrement = exitLossRate * (emittedStep - massChange) / totalLossRate;

    if rainRateNow == 0
        wetIncrement = 0;
        totalWithoutWet = dryLossRate + exitLossRate;
        dryIncrement = dryLossRate * (emittedStep - massChange) / totalWithoutWet;
        exitIncrement = exitLossRate * (emittedStep - massChange) / totalWithoutWet;
    end

    airMass = airMassNext;
    dryMass = dryMass + dryIncrement;
    wetMass = wetMass + wetIncrement;
    exitMass = exitMass + exitIncrement;
    emittedMass = emittedMass + emittedStep;

    dryLoading(k + 1) = dryMass / groundArea;
    wetLoading(k + 1) = wetMass / groundArea;
    massHistory(k + 1, :) = [airMass, dryMass, wetMass, exitMass];
end

result = struct();
result.time = time;
result.rainProfile = rainProfile;
result.windProfile = windProfile;
result.dryLoading = dryLoading;
result.wetLoading = wetLoading;
result.massHistory = massHistory;
result.emittedMass = emittedMass;
result.groundArea = groundArea;
result.particleDiameter = particleDiameter;
result.dryVelocity = dryVelocity;
result.wetLossRateAtRain = rain_spectrum_integral(rainRate);
end
