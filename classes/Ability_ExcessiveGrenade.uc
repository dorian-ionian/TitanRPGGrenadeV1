class Ability_ExcessiveGrenade extends RPGAbility;

// Seconds to recharge one charge at levels 1 and 2.
var config float BaseRechargeSeconds;
// Seconds taken off the recharge for each level above 2.
var config float RechargeCutPerLevel;

simulated event PostBeginPlay()
{
	Super.PostBeginPlay();
	if (Role == ROLE_Authority)
		SetTimer(1.0, true);
}

// Sweep catches a charger granted or an ability level bought after the pawn spawned.
function Timer()
{
	if (Role == ROLE_Authority && Instigator != None)
		ApplyTo(Instigator);
}

function ModifyPawn(Pawn Other)
{
	Super.ModifyPawn(Other);

	if (Role == ROLE_Authority && Other != None)
		ApplyTo(Other);
}

// Level 2 adds a second charge. Levels 3 and up shorten the recharge of each charge.
function ApplyTo(Pawn P)
{
	local GrenadeCharger G;
	local int Charges;
	local float Recharge;

	G = GrenadeCharger(P.FindInventoryType(class'GrenadeCharger'));
	if (G == None)
		return;

	Charges = 1;
	if (AbilityLevel >= 2)
		Charges = 2;

	Recharge = BaseRechargeSeconds;
	if (AbilityLevel > 2)
		Recharge -= RechargeCutPerLevel * float(AbilityLevel - 2);
	if (Recharge < 1.0)
		Recharge = 1.0;

	if (G.MaxCharges != Charges)
		G.MaxCharges = Charges;
	if (G.RechargeSeconds != Recharge)
		G.RechargeSeconds = Recharge;
}

defaultproperties
{
	AbilityName="Excessive Grenade"
	StatName="Excessive Grenade"
	Description="Gives you a bouncing grenade, thrown with the Grenade Ability bind. Level 2 adds a second charge. Levels 3-8 cut the recharge time by 5 seconds per level."
	MaxLevel=8
	StartingCost=25
	bUseLevelCost=True
	LevelCost(0)=25
	LevelCost(1)=25
	LevelCost(2)=5
	LevelCost(3)=5
	LevelCost(4)=5
	LevelCost(5)=5
	LevelCost(6)=5
	LevelCost(7)=5
	GrantItem(0)=(Level=1,InventoryClass=class'TitanRPGGrenadeV1.GrenadeCharger')
	BaseRechargeSeconds=60.000000
	RechargeCutPerLevel=5.000000
	Category=class'AbilityCategory_Weapons'
}
