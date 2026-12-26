-- Builds the data for ox_lib:notify. type is 'inform' (default), 'success', 'warning' or 'error'.
function Notification(title, message, type)
    message = tostring(message):gsub('%^%d', '')
    local duration = math.min(20000, math.max(5000, #message * 60))
    -- ox_lib renders markdown, and messages can hold player names: escape it, but keep line breaks
    message = message:gsub('[\\`*_~<>%[%]!#|&]', '\\%0'):gsub('\n', '  \n')

    return {
        title = title,
        description = message,
        type = type or 'inform',
        position = 'top-right',
        duration = duration,
    }
end
