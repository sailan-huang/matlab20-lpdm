function smoothed = smooth_concentration_field(field, sigmaCells)
%SMOOTH_CONCENTRATION_FIELD Normalized separable Gaussian kernel smoothing.
%
% This is a visualization/statistical estimator. Particle mass accounting is
% performed before smoothing and is therefore unaffected.

smoothed = field;
if nargin < 2 || isempty(sigmaCells) || all(sigmaCells <= 0)
    return;
end

for axis = 1:3
    sigma = sigmaCells(axis);
    if sigma <= 0
        continue;
    end
    halfWidth = max(1, ceil(3 * sigma));
    coordinates = -halfWidth:halfWidth;
    kernel = exp(-0.5 * (coordinates / sigma) .^ 2);
    kernel = kernel / sum(kernel);
    shape = ones(1, 3);
    shape(axis) = numel(kernel);
    smoothed = convn(smoothed, reshape(kernel, shape), "same");
end
end
