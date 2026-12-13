function lambda = rain_scavenging_coefficient(particleDiameterMicron, rainRate)
%RAIN_SCAVENGING_COEFFICIENT Particle-size-dependent washout coefficient.
%
% lambda has units 1/s. The rain-only integral comes directly from the final
% simulation's Marshall-Palmer spectrum; rain_capture_efficiency supplies the
% particle-size closure used in the diagnostic figure.

lambda = zeros(size(particleDiameterMicron));
for k = 1:numel(rainRate)
    baseLambda = rain_spectrum_integral(rainRate(k));
    efficiency = rain_capture_efficiency( ...
        particleDiameterMicron, rainRate(k));
    lambda(k, :) = baseLambda .* efficiency;
end
end
