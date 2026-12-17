class MutGrenadeAbility extends Mutator;

// Usage: mutate grenade (bound to the Grenade Ability key in DorianServerInteractions)
function Mutate(string MutateString, PlayerController Sender)
{
	if (MutateString ~= "grenade")
		ThrowGrenade(Sender);
	else
		Super.Mutate(MutateString, Sender);
}

function ThrowGrenade(PlayerController PC)
{
	local Pawn P;
	local GrenadeCharger G;
	local GrenadeProjectile Gr;
	local vector Start;
	local rotator Dir;

	if (PC == None || PC.Pawn == None)
		return;

	P = PC.Pawn;
	G = GrenadeCharger(P.FindInventoryType(class'GrenadeCharger'));
	if (G == None || !G.TrySpend())
		return;

	Dir = PC.Rotation;
	// EyePosition() is an offset from the pawn, so add the pawn's location to get a world position.
	Start = P.Location + P.EyePosition() + 40.0 * vector(Dir);

	// Spawn does not set Instigator from the owner in this engine, so set it here. PostBeginPlay has already run by now,
	// so ThrowerController is set here too. Without these the teamkill check and the kill credit see no thrower.
	Gr = Spawn(class'GrenadeProjectile', P,, Start, Dir);
	if (Gr == None)
	{
		G.Refund();
		return;
	}
	Gr.Instigator = P;
	Gr.ThrowerController = PC;
}

defaultproperties
{
	GroupName="TitanRPGGrenadeV1"
	FriendlyName="Excessive Grenade (TitanRPG)"
	Description="Throws the Excessive Grenade ability's bouncing grenade with 'mutate grenade'. Requires the Excessive Grenade ability in TitanRPG."
}
