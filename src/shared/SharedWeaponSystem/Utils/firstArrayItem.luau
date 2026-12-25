--[=[
    @class firstArrayItem
    Utility for retrieving an item from an array with a fallback.
]=]

--[=[
    Returns the item at the given index, or the last item in the array if that index does not exist.

    @within firstArrayItem
    @function get
    @param arr {any} -- The array to read from.
    @param i number -- The target index.
    @return any? -- The item at index `i`, the last item if `i` is nil/missing, or `nil` if the array is empty.
]=]
return function(arr, i)
    if arr[i] ~= nil then
        return arr[i]
    end

    if #arr ~= 0 then
        return arr[#arr]
    end

    return nil
end
