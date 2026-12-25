-- Based on nearest-postal by DevBlocky, MIT (postals/LICENSE)

Postal = {
    list = {}
}

function Postal.find(coords)
    local position = vec(coords[1], coords[2])
    local nearest, nearestDistance

    for _, postal in ipairs(Postal.list) do
        local distance = #(position - postal.coords)

        if not nearestDistance or distance < nearestDistance then
            nearest = postal
            nearestDistance = distance
        end
    end

    return nearest and { code = nearest.code, dist = nearestDistance }
end

local path = ('postals/%s'):format(Config.Postal.file)
local raw = LoadResourceFile(GetCurrentResourceName(), path)

if raw then
    for i, postal in ipairs(json.decode(raw)) do
        Postal.list[i] = {
            code = tostring(postal.code),
            coords = vec(postal.x, postal.y)
        }
    end
else
    print(('Could not load %s. Check Config.Postal.file.'):format(path))
end
