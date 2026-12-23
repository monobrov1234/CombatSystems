local assets = game:GetService("ReplicatedStorage").CombatSystemsShared.MovementSystem.Assets

return {
	Enabled = true,

	SprintKey = Enum.KeyCode.F,
	CrouchKey = Enum.KeyCode.C,

	SprintAnimation = assets.SprintAnim :: Animation?,
	CrouchAnimation = assets.CrouchAnim :: Animation?,

	DefaultWalkSpeed = 16,
	SprintWalkSpeed = 24,
	CrouchWalkSpeed = 8,
	CrouchHipHeight = -1.1,
}
