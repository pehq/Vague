--Returns the item at the given index, or the last item in the array if that index does not exist.
return function(arr, i)
    if arr[i] ~= nil then
        return arr[i]
    end

    if #arr ~= 0 then
        return arr[#arr]
    end

    return nil
end
