function baseLambda = rain_spectrum_integral(rainRate)
%RAIN_SPECTRUM_INTEGRAL Rain-only washout coefficient from the final model.
%
% This function reproduces the Marshall-Palmer spectrum and terminal-velocity
% calculation used by calc_rain_params_gui in run_lpdm:
%
%   N(D)  = 8000 exp(-4.1 R^(-0.21) D)
%   Vt(D) = 9.65 - 10.3 exp(-0.6 D)
%
% D is expressed in millimetres in the empirical equations. Rain droplets
% smaller than 0.6 mm are assigned zero terminal velocity, matching the final
% simulation code.

if rainRate <= 0
    baseLambda = 0;
    return;
end

dMm = linspace(0, 12, 20000);
dM = dMm * 1e-3;
intercept = 4.1 * rainRate ^ (-0.21);
dropDensity = 8000 * exp(-intercept * dMm);
terminalVelocity = 9.65 - 10.3 * exp(-0.6 * dMm);
terminalVelocity(dMm < 0.6) = 0;

geometricCrossSection = (pi / 4) * dM .^ 2;
baseLambda = trapz( ...
    dMm, geometricCrossSection .* terminalVelocity .* dropDensity);
end
