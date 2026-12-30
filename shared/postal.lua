-- Based on nearest-postal by DevBlocky, MIT (postals/LICENSE)

Postal = {
    list = {},
    byCode = {}, -- [upper-case code] = postal
}

local CELL_SIZE = 250.0 -- metres
local MAX_RINGS = 6 -- beyond this, checking every postal is quicker

local cells = {}

local function cellKey(column, row)
    return column * 100000 + row
end

local function closest(list, position, nearest, nearestDistance)
    for i = 1, #list do
        local postal = list[i]
        local distance = #(position - postal.coords)

        if not nearestDistance or distance < nearestDistance then
            nearest = postal
            nearestDistance = distance
        end
    end

    return nearest, nearestDistance
end

local function findNearest(position)
    local column, row = position.x // CELL_SIZE, position.y // CELL_SIZE
    local nearest, nearestDistance

    -- Everything beyond ring n is more than n cells away.
    for ring = 0, MAX_RINGS do
        for x = -ring, ring do
            local isEdge = x == -ring or x == ring

            for y = -ring, ring, (isEdge or ring == 0) and 1 or ring * 2 do
                local cell = cells[cellKey(column + x, row + y)]

                if cell then
                    nearest, nearestDistance = closest(cell, position, nearest, nearestDistance)
                end
            end
        end

        if nearestDistance and nearestDistance <= ring * CELL_SIZE then
            return nearest, nearestDistance
        end
    end

    return closest(Postal.list, position)
end

function Postal.find(coords)
    local nearest, distance = findNearest(vec(coords[1], coords[2]))

    return nearest and { code = nearest.code, dist = distance }
end

local function add(postal)
    local code = postal.code:upper()
    local key = cellKey(postal.coords.x // CELL_SIZE, postal.coords.y // CELL_SIZE)

    cells[key] = cells[key] or {}
    table.insert(cells[key], postal)
    table.insert(Postal.list, postal)
    Postal.byCode[code] = Postal.byCode[code] or postal
end

local resource = GetCurrentResourceName()
local path = ('postals/%s'):format(GetResourceMetadata(resource, 'postal_map', 0))
local raw = LoadResourceFile(resource, path)

if raw then
    for _, postal in ipairs(json.decode(raw)) do
        add({
            code = tostring(postal.code),
            coords = vec(postal.x, postal.y),
        })
    end
else
    print(('Could not load %s. Check postalMap in fxmanifest.lua.'):format(path))
end
