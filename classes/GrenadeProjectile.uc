class GrenadeProjectile extends ONSAVRiLRocket config(TitanRPG);

var config float GrenadeSpeed;
var config float GrenadeLifeSpan;
var config float GrenadeDamage;
var config float GrenadeDamageRadius;
var config float GrenadeMomentum;
var config float FuseSeconds;
var config int MaxBounces;
var config float BounceDampen;
var config float BounceDampenParallel;

var int BounceCount;
// The controller of whoever threw this grenade, kept after the thrower's pawn dies (Instigator is cleared then).
var Controller ThrowerController;
// Stock grenade bounce sound (XWeapons/Grenade.uc ImpactSound).
var sound BounceSound;

simulated function PostBeginPlay()
{
	// Set before Super: the engine projectile setup reads Speed to build the launch velocity.
	Speed = GrenadeSpeed;
	MaxSpeed = GrenadeSpeed;
	LifeSpan = GrenadeLifeSpan;
	Damage = GrenadeDamage;
	DamageRadius = GrenadeDamageRadius;
	MomentumTransfer = GrenadeMomentum;

	Super.PostBeginPlay();

	// The Avril base sets a homing acceleration here; a grenade does not home.
	Acceleration = vect(0,0,0);

	if (Instigator != None)
		ThrowerController = Instigator.Controller;

	if (Role == ROLE_Authority)
		SetTimer(FuseSeconds, false);
}

// Runs the blast with the thrower's controller registered on the team guard, so teammates take no splash.
simulated function BlowUp(vector HitLocation)
{
	local GameRules G;
	local GrenadeTeamGuard Guard;

	if (Instigator != None)
		ThrowerController = Instigator.Controller;

	for (G = Level.Game.GameRulesModifiers; G != None; G = G.NextGameRules)
	{
		Guard = GrenadeTeamGuard(G);
		if (Guard != None)
			break;
	}

	if (Guard != None)
		Guard.ActiveThrower = ThrowerController;

	Super.BlowUp(HitLocation);

	if (Guard != None)
		Guard.ActiveThrower = None;
}

// A teammate of the thrower is passed through without detonating. Enemies and the thrower's own contact use the stock path.
simulated function ProcessTouch(Actor Other, Vector HitLocation)
{
	if (IsTeamkillPawn(Pawn(Other)))
		return;

	Super.ProcessTouch(Other, HitLocation);
}

simulated function bool IsTeamkillPawn(Pawn P)
{
	return class'GrenadeTeamGuard'.static.IsTeamkill(P, Instigator, MyDamageType);
}

// Replaces the Avril homing timer, so the fuse is the only timer.
simulated function Timer()
{
	if (Role == ROLE_Authority)
		Explode(Location, vect(0,0,1));
}

// Replaces the Avril acceleration, so the grenade falls under gravity at its thrown speed.
simulated function Tick(float DeltaTime)
{
}

simulated function Landed(vector HitNormal)
{
	HitWall(HitNormal, None);
}

simulated function HitWall(vector HitNormal, actor Wall)
{
	local vector VNorm;

	if (Pawn(Wall) != None || Vehicle(Wall) != None)
	{
		Explode(Location, HitNormal);
		return;
	}

	BounceCount++;
	if (BounceCount > MaxBounces)
	{
		Explode(Location, HitNormal);
		return;
	}

	// Same reflection as the stock grenade: damp the normal part, keep most of the parallel part.
	VNorm = (Velocity dot HitNormal) * HitNormal;
	Velocity = -VNorm * BounceDampen + (Velocity - VNorm) * BounceDampenParallel;
	Speed = VSize(Velocity);
	PlaySound(BounceSound, SLOT_Misc);
}

// Spawns only GrenadeExplosion, which carries the blast sound. The stock BExplosion3 sound is skipped so it isn't doubled.
simulated function Destroyed()
{
	if (SmokeTrail != None)
		SmokeTrail.Kill();

	if (Corona != None)
		Corona.Destroy();

	if (!bNoFX && EffectIsRelevant(Location, false))
		spawn(class'GrenadeExplosion',,, Location, rotator(vect(0,0,1)));
	if (Instigator != None && Instigator.IsLocallyControlled() && Instigator.Weapon != None && !Instigator.Weapon.HasAmmo())
		Instigator.Weapon.DoAutoSwitch();

	Super(Projectile).Destroyed();
}

defaultproperties
{
	GrenadeSpeed=900.000000
	GrenadeLifeSpan=10.000000
	GrenadeDamage=500.000000
	GrenadeDamageRadius=500.000000
	GrenadeMomentum=200000.000000
	Speed=900.000000
	MaxSpeed=900.000000
	Physics=PHYS_Falling
	bBounce=True
	FuseSeconds=5.000000
	MaxBounces=3
	BounceDampen=0.500000
	BounceDampenParallel=0.800000
	BounceSound=ProceduralSound'WeaponSounds.PGrenFloor1.P1GrenFloor1'
	MyDamageType=Class'TitanRPGGrenadeV1.DamTypeExcessiveGrenade'
}
