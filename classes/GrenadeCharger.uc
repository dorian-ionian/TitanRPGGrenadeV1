class GrenadeCharger extends Inventory;

// Set by Ability_ExcessiveGrenade from the player's ability level.
var int MaxCharges;
var float RechargeSeconds;

// Seconds left until each charge slot is ready again. 0 means ready. Fixed-size so it replicates.
var float SlotRecharge[8];
var bool bHudAdded;
var bool bConfigured;

replication
{
	reliable if (bNetDirty && Role == ROLE_Authority)
		SlotRecharge, MaxCharges, RechargeSeconds;
}

function PostBeginPlay()
{
	local int i;

	Super.PostBeginPlay();

	if (MaxCharges < 1)
		MaxCharges = 1;
	if (MaxCharges > 8)
		MaxCharges = 8;

	for (i = 0; i < 8; i++)
		SlotRecharge[i] = 0;
	SetTimer(1.0, true);
}

// Adds the HUD bar on the client that owns this pawn. Retried each tick because Owner is not
// set yet at spawn, and PostNetBeginPlay never runs for a host's own locally created charger.
simulated function Tick(float DeltaTime)
{
	if (!bHudAdded)
		TryAddHud();
}

simulated function TryAddHud()
{
	local PlayerController PC;
	local int i;

	if (Level.NetMode == NM_DedicatedServer || Pawn(Owner) == None || !Pawn(Owner).IsLocallyControlled())
		return;

	PC = Level.GetLocalPlayerController();
	if (PC == None || PC.Player == None || PC.Player.InteractionMaster == None)
		return;

	bHudAdded = true;
	for (i = 0; i < PC.Player.LocalInteractions.Length; i++)
		if (PC.Player.LocalInteractions[i] != None && PC.Player.LocalInteractions[i].Class == class'GrenadeBarInteraction')
			return;

	PC.Player.InteractionMaster.AddInteraction("TitanRPGGrenadeV1.GrenadeBarInteraction", PC.Player);
}

// Recharge runs on the server only; the client gets SlotRecharge by replication.
// Each slot counts down on its own, so charges come back independently.
function Timer()
{
	local int i;

	if (Role != ROLE_Authority)
		return;

	for (i = 0; i < MaxCharges; i++)
	{
		if (SlotRecharge[i] > 0)
		{
			SlotRecharge[i] -= 1.0;
			if (SlotRecharge[i] < 0)
				SlotRecharge[i] = 0;
		}
	}
}

// 1.0 when the slot is ready, otherwise the fraction of its recharge that is done.
simulated function float GetSlotFill(int i)
{
	if (i < 0 || i >= MaxCharges || SlotRecharge[i] <= 0)
		return 1.0;
	if (RechargeSeconds <= 0)
		return 1.0;
	return 1.0 - (SlotRecharge[i] / RechargeSeconds);
}

function bool TrySpend()
{
	local int i;

	for (i = 0; i < MaxCharges; i++)
	{
		if (SlotRecharge[i] <= 0)
		{
			SlotRecharge[i] = RechargeSeconds;
			return true;
		}
	}
	return false;
}

// Called by the ability with the current charge count and recharge time. A charge that is new to the
// charger starts recharging rather than ready, so a grant or a level-2 charge is not usable at once.
function Configure(int Charges, float Recharge)
{
	local int i;

	Charges = Clamp(Charges, 1, 8);

	if (!bConfigured)
	{
		bConfigured = true;
		for (i = 0; i < Charges; i++)
			SlotRecharge[i] = Recharge;
	}
	else
		for (i = MaxCharges; i < Charges; i++)
			SlotRecharge[i] = Recharge;

	MaxCharges = Charges;
	RechargeSeconds = Recharge;
}


// Used when a grenade fails to spawn, so the charge is not lost. Frees the slot that was spent most recently.
function Refund()
{
	local int i, best;

	best = -1;
	for (i = 0; i < MaxCharges; i++)
		if (SlotRecharge[i] > 0 && (best < 0 || SlotRecharge[i] > SlotRecharge[best]))
			best = i;

	if (best >= 0)
		SlotRecharge[best] = 0;
}

defaultproperties
{
	MaxCharges=1
	RechargeSeconds=60.000000
	ItemName="Excessive Grenade"
	bOnlyRelevantToOwner=True
}
