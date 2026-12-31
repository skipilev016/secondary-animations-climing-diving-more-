-- Everything you are most likely to change. Distances are in studs.
return {
	-- Keys for hiding against a wall. Vault, dive and pull up use the normal jump button.
	CoverKey = Enum.KeyCode.Q,
	CoverButton = Enum.KeyCode.ButtonB,

	VaultMin = 1.5, -- lowest wall that is vaulted, measured from your feet
	VaultMax = 4.6, -- highest wall that is vaulted, and highest window sill for a dive
	VaultDeep = 3.2, -- walls thicker than this are not vaulted
	ClimbMax = 8, -- highest ledge you can pull yourself up to
	Opening = 2.3, -- smallest height of a window for a dive

	CoverTall = 5, -- walls this high: hide standing
	CoverLow = 3, -- walls this high: hide sitting
	CoverSpeed = 4.4, -- studs per second along the wall, standing
	CoverSpeedLow = 2.6, -- and sitting
	CameraLean = 1.7, -- how far the camera moves along when you lean round a corner (0 = off)

	-- Give a part or model this attribute (true) and none of the moves use it
	SkipAttribute = "NoParkour",
	-- Give the player this attribute (true) to switch all moves off, for example in a cutscene
	OffAttribute = "WallMovementOff",
	-- Give NPCs or other things this CollectionService tag and the moves look straight through them
	IgnoreTag = "WallMovementIgnore",
}
