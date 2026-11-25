function sources = make_sources(cfg)
%MAKE_SOURCES Return a struct array describing point, line and area sources.

template = struct( ...
    "index", [], "name", "", "type", "", "rate", [], ...
    "startTime", [], "stopTime", [], "share", [], "color", [], ...
    "position", [], "start", [], "end", [], "width", [], ...
    "height", [], "bounds", [], "exitVelocity", []);
sources = repmat(template, 1, 0);

if cfg.sources.point.enabled
    s = cfg.sources.point;
    sources(end + 1) = make_source(template, s, "工业点源", "point", ...
        [s.position, 0]);
    sources(end).position = s.position;
    sources(end).exitVelocity = s.exitVelocity;
end

if cfg.sources.line.enabled
    s = cfg.sources.line;
    sources(end + 1) = make_source(template, s, "道路交通线源", "line", ...
        [mean([s.start; s.end], 1), s.height]);
    sources(end).start = s.start;
    sources(end).end = s.end;
    sources(end).width = s.width;
    sources(end).height = s.height;
end

if cfg.sources.area.enabled
    s = cfg.sources.area;
    center = [mean(s.bounds(1, :)), mean(s.bounds(2, :)), s.height];
    sources(end + 1) = make_source(template, s, "居民区面源", "area", center);
    sources(end).bounds = s.bounds;
    sources(end).height = s.height;
end

if isempty(sources)
    error("LPDM:NoSources", "At least one pollution source must be enabled.");
end

shareSum = sum([sources.share]);
if shareSum <= 0
    error("LPDM:InvalidSourceShare", "At least one source share must be positive.");
end
for k = 1:numel(sources)
    sources(k).index = k;
    sources(k).share = sources(k).share / shareSum;
    sources(k).startTime = min(sources(k).startTime, cfg.time.duration);
    sources(k).stopTime = min(sources(k).stopTime, cfg.time.duration);
    if sources(k).stopTime <= sources(k).startTime
        error("LPDM:InvalidSourceWindow", ...
            "Source '%s' must emit for a positive duration.", sources(k).name);
    end
end
end

function source = make_source(template, cfgSource, name, type, position)
source = template;
source.name = string(name);
source.type = string(type);
source.position = position;
source.rate = cfgSource.rate;
source.startTime = cfgSource.startTime;
source.stopTime = cfgSource.stopTime;
source.share = cfgSource.share;
source.color = cfgSource.color;
end
