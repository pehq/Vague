
return function(registry)
    registry:RegisterHook("BeforeRun", function(context)

        -- if context.Group == "Admin" then
        --     if context.Executor.UserId ~= 2792735635 then
        --         return "You don't have permission to run this command!"
        --     end
        -- end

    end)
end
