function Notification(title, message, type)
    message = tostring(message):gsub('%^%d', '')
    local duration = math.min(20000, math.max(5000, #message * 60))
    -- ox_lib renders markdown, so escape it but keep line breaks
    message = message:gsub('[\\`*_~<>%[%]!#|&]', '\\%0'):gsub('\n', '  \n')

    return {
        title = title,
        description = message,
        type = type or 'inform',
        position = 'top-right',
        duration = duration,
    }
end
