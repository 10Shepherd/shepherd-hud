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

local resource = GetCurrentResourceName()
local path = ('postals/%s'):format(GetResourceMetadata(resource, 'postal_map', 0))
local raw = LoadResourceFile(resource, path)

if raw then
    for i, postal in ipairs(json.decode(raw)) do
        Postal.list[i] = {
            code = tostring(postal.code),
            coords = vec(postal.x, postal.y)
        }
    end
else
    print(('Could not load %s. Check postalMap in fxmanifest.lua.'):format(path))
end
