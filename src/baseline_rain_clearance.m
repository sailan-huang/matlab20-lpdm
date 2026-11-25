function clearanceRate = baseline_rain_clearance(t, cfg)
%BASELINE_RAIN_CLEARANCE Clearance coefficient used by the baseline model.
%
% The rain teammate can replace this function with a more detailed model while
% keeping the simulation interface unchanged. The returned value is 1/s.

if ~cfg.rain.enabled || t < cfg.rain.startTime || t > cfg.rain.stopTime
    clearanceRate = 0;
    return;
end

relativeIntensity = min(max(cfg.rain.intensityMmPerHour / 50, 0), 1);
clearanceRate = cfg.rain.maxClearanceRate * ...
    cfg.rain.captureEfficiency * relativeIntensity;
end
