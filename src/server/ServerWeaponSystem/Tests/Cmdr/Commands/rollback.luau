return {
	Name = "rollback",
	Aliases = {},
	Description = "Turns lag compensation on or off, to compare hit registration with and without it",
	Group = "Admin",
	Args = {
		{
			Type = "boolean",
			Name = "enabled",
			Description = "true turns lag compensation on, false turns it off",
		},
	},
}
