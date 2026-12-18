--returns the first index item, otherwise the firstmost array if it does not exists.
return function(arr, i)
    if arr[i] ~= nil then
        return arr[i]
    end

    if #arr ~= 0 then
        return arr[#arr]
    end

    return nil
end