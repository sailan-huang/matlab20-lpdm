function fig = visualize_scene(results, frameIndex, visible)
%VISUALIZE_SCENE Draw buildings, sources and airborne particles in 3D.

if nargin < 2 || isempty(frameIndex)
    frameIndex = numel(results.concentration);
end
if nargin < 3
    visible = true;
end

scene = results.scene;
sources = results.sources;
particles = results.finalParticles;
cfg = results.config;

fig = figure("Color", "w", "Visible", on_off(visible));
ax = axes(fig);
hold(ax, "on");

patch(ax, "Vertices", scene.mesh.vertices, "Faces", scene.mesh.faces, ...
    "FaceColor", [0.62, 0.68, 0.73], "FaceAlpha", 0.72, ...
    "EdgeColor", [0.28, 0.34, 0.39], "LineWidth", 0.4, ...
    "DisplayName", "建筑物");

for k = 1:numel(sources)
    source = sources(k);
    mask = particles.state == 1 & particles.sourceId == source.index;
    indices = find(mask);
    if numel(indices) > 4500
        indices = indices(round(linspace(1, numel(indices), 4500)));
    end
    if ~isempty(indices)
        scatter3(ax, particles.x(indices), particles.y(indices), ...
            particles.z(indices), 4, source.color, "filled", ...
            "MarkerFaceAlpha", 0.38, "MarkerEdgeAlpha", 0.20, ...
            "DisplayName", source.name);
    end

    draw_source_symbol(ax, source);
end

grid(ax, "on");
box(ax, "on");
view(ax, 38, 25);
axis(ax, "tight");
pbaspect(ax, [1, 1, 0.38]);
xlim(ax, cfg.domain.x);
ylim(ax, cfg.domain.y);
zlim(ax, cfg.domain.z);
xlabel(ax, "x / m");
ylabel(ax, "y / m");
zlabel(ax, "z / m");
title(ax, sprintf("20组 LPDM 三维场景 | %s | t = %.0f s", ...
    cfg.scenario, results.time(frameIndex)));
legendHandle = legend(ax, "Location", "northeastoutside");
legendHandle.Interpreter = "none";

if ~visible
    set(fig, "Visible", "off");
end
end

function draw_source_symbol(ax, source)
switch source.type
    case "point"
        plot3(ax, source.position(1), source.position(2), source.position(3), ...
            "^", "MarkerSize", 8, "MarkerFaceColor", source.color, ...
            "MarkerEdgeColor", "k", "HandleVisibility", "off");
    case "line"
        plot3(ax, [source.start(1), source.end(1)], ...
            [source.start(2), source.end(2)], ...
            [source.height, source.height], "-", "Color", source.color, ...
            "LineWidth", 4, "HandleVisibility", "off");
    case "area"
        b = source.bounds;
        fill3(ax, [b(1, 1), b(1, 2), b(1, 2), b(1, 1)], ...
            [b(2, 1), b(2, 1), b(2, 2), b(2, 2)], ...
            repmat(source.height, 1, 4), source.color, ...
            "FaceAlpha", 0.20, "EdgeColor", source.color, ...
            "HandleVisibility", "off");
end
end

function value = on_off(tf)
if tf
    value = "on";
else
    value = "off";
end
end
