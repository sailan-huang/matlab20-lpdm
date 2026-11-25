function [uMean, vMean, wMean] = baseline_wind_field(~, ~, z, cfg)
%BASELINE_WIND_FIELD Simple power-law background wind.
%
% This is an integration fallback, not the final wind-field model. The group's
% wind-field module should preserve this input/output contract:
%
%   [uMean, vMean, wMean] = module(x, y, z, cfg)
%
% x, y and z are equally sized numeric arrays in metres; the returned velocity
% components are in metres per second.

referenceHeight = cfg.wind.referenceHeight;
height = max(z, referenceHeight);
speed = cfg.wind.U10 .* (height / referenceHeight) .^ cfg.wind.powerLawAlpha;
speed = max(speed, cfg.wind.minimumSpeed);

% Meteorological direction: 0 degrees points north, 90 degrees points east.
theta = deg2rad(cfg.wind.directionDeg);
uMean = speed .* sin(theta);
vMean = speed .* cos(theta);
wMean = zeros(size(uMean));
end
