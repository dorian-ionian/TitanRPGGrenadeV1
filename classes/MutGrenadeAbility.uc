class MutGrenadeAbility extends Mutator;

// Usage: mutate grenade (bound to the Grenade Ability key in DorianServerInteractions)
function PostBeginPlay()
{
	Super.PostBeginPlay();

	// Registers the teamkill guard once per match, so grenade splash can't hurt teammates.
	if (Level.Game != None)
		Level.Game.AddGameModifier(Spawn(class'GrenadeTeamGuard'));
}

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

	// The pawn is the owner so the projectile's instigator is set before its PostBeginPlay.
	Gr = Spawn(class'GrenadeProjectile', P,, Start, Dir);
	if (Gr == None)
		G.Refund();
}

defaultproperties
{
	GroupName="TitanRPGGrenadeV1"
	FriendlyName="Excessive Grenade (TitanRPG)"
	Description="Throws the Excessive Grenade ability's bouncing grenade with 'mutate grenade'. Requires the Excessive Grenade ability in TitanRPG."
}
