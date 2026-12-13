function efficiency = rain_capture_efficiency(particleDiameterMicron, rainRate)
%RAIN_CAPTURE_EFFICIENCY Equivalent aerosol collection efficiency.
%
% The final GUI computes a rain-only coefficient with collection efficiency
% E = 1. This closure introduces the observed Greenfield-gap behaviour so that
% the report can examine sensitivity to particle diameter:
%
%   - fine particles: Brownian/interception branch, weak and slowly varying;
%   - intermediate particles: collection minimum in the Greenfield gap;
%   - large particles: inertial impaction approaches unity.
%
% It is a smooth teaching approximation, not a fitted experimental efficiency.

particleDiameterMicron = max(particleDiameterMicron, 0.01);
rainRate = max(rainRate, eps);

% Very-fine-particle branch. The Marshall-Palmer spectrum already supplies the
% increase in liquid water with rain rate; this weak size dependence mainly
% represents Brownian collection and interception.
veryFineEfficiency = 0.0025 .* ...
    (particleDiameterMicron ./ 0.1) .^ (-0.2) .* ...
    rainRate .^ (-0.74);

% Greenfield-gap closure. At a fixed diameter near 2.5 micrometres the
% equivalent efficiency decreases with rain rate because high-intensity
% spectra are shifted toward smaller mean droplets.
logDistanceFromGap = log2(particleDiameterMicron ./ 2.5);
gapEfficiency = 0.015 .* rainRate .^ (-1.4) .* ...
    exp(-0.5 * (logDistanceFromGap ./ 1.6) .^ 2);
fineEfficiency = veryFineEfficiency + gapEfficiency;

% Inertial-impaction branch. Collection rises rapidly after the gap.
gapOnsetMicron = 2.0;
impactWidthMicron = 9.0;
impactCoordinate = max(particleDiameterMicron - gapOnsetMicron, 0) ...
    ./ impactWidthMicron;
impactEfficiency = 1 - exp(-impactCoordinate .^ 2);

% Combine mechanisms as independent capture opportunities.
efficiency = 1 - (1 - fineEfficiency) .* (1 - impactEfficiency);
efficiency = min(max(efficiency, 0), 1);
end
