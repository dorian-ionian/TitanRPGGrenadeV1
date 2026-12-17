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
// Logs every splash hit (thrower, victim, victim health). Off by default.
var config bool bDebugLog;

var int BounceCount;
// Set on the first Explode so a re-entrant call (stock TakeDamage -> Explode) cannot blow up the grenade twice.
var bool bExploded;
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

simulated function Explode(vector HitLocation, vector HitNormal)
{
	if (bExploded)
		return;
	bExploded = true;
	BlowUp(HitLocation);
	Destroy();
}

// Splash damage is applied here instead of by the native HurtRadius, so teammates are skipped and every hit
// is credited to the thrower's controller, even after the thrower's pawn has died.
simulated function BlowUp(vector HitLocation)
{
	local Actor A;
	local float Scale, Dmg;
	local vector Dir;

	if (Instigator != None)
		ThrowerController = Instigator.Controller;

	if (Role == ROLE_Authority)
	{
		foreach CollidingActors(class'Actor', A, DamageRadius, HitLocation)
		{
			// Skip self: stock ONSAVRiLRocket.TakeDamage explodes on any damage, which would re-enter BlowUp.
			if (A == self || IsTeamkillActor(A))
				continue;

			Dir = A.Location - HitLocation;
			Scale = 1.0 - VSize(Dir) / DamageRadius;
			if (Scale <= 0.0)
				continue;

			if (Pawn(A) != None)
				Pawn(A).SetDelayedDamageInstigatorController(ThrowerController);

			Dmg = Damage * Scale;
			if (bDebugLog)
				LogSplashHit(A, Dmg, 'before');
			A.TakeDamage(int(Dmg), Instigator, HitLocation, MomentumTransfer * Scale * Normal(Dir), MyDamageType);
			if (bDebugLog)
				LogSplashHit(A, Dmg, 'after');
		}
	}

	MakeNoise(1.0);
}

// Debug output for the death-credit investigation. Logs the thrower, the victim and the victim's health around the hit.
simulated function LogSplashHit(Actor A, float Dmg, name Stage)
{
	local Pawn P;

	P = Pawn(A);
	Log("GrenadeDebug" @ Stage @ "thrower=" $ Instigator @ "throwerCtrl=" $ ThrowerController
		@ "victim=" $ A @ "dmg=" $ Dmg, 'TitanRPGGrenadeV1');
	if (P != None)
		Log("GrenadeDebug" @ Stage @ "victimCtrl=" $ P.Controller @ "victimHealth=" $ P.Health, 'TitanRPGGrenadeV1');
}

// A teammate of the thrower is passed through without detonating. Enemies and the thrower's own contact use the stock path.
simulated function ProcessTouch(Actor Other, Vector HitLocation)
{
	if (IsTeamkillActor(Other))
		return;

	Super.ProcessTouch(Other, HitLocation);
}

// A teammate pawn, or a vehicle carrying one, is not hurt by the splash. Stock vehicle damage is passed to its occupants.
simulated function bool IsTeamkillActor(Actor A)
{
	local ONSVehicle V;
	local int i;

	if (Pawn(A) != None)
		return IsTeamkillPawn(Pawn(A));

	V = ONSVehicle(A);
	if (V == None)
		return false;
	if (IsTeamkillPawn(V.Driver))
		return true;
	for (i = 0; i < V.WeaponPawns.Length; i++)
		if (IsTeamkillPawn(V.WeaponPawns[i]))
			return true;
	return false;
}

// True when P is a different pawn on the thrower's team. The team comes from the replicated thrower pawn when it is alive,
// otherwise from the thrower's controller (server only).
simulated function bool IsTeamkillPawn(Pawn P)
{
	local int VictimTeam, ThrowerTeam;

	if (P == None || Level.GRI == None || !Level.GRI.bTeamGame)
		return false;
	if (P == Instigator || (ThrowerController != None && P.Controller == ThrowerController))
		return false;

	if (Instigator != None)
		ThrowerTeam = Instigator.GetTeamNum();
	else if (ThrowerController != None)
		ThrowerTeam = ThrowerController.GetTeamNum();
	else
		return false;

	VictimTeam = P.GetTeamNum();
	return VictimTeam != 255 && ThrowerTeam != 255 && VictimTeam == ThrowerTeam;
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
