class GrenadeTeamGuard extends GameRules;

// Zeroes grenade splash damage dealt to teammates of the thrower. Other damage passes through unchanged.
function int NetDamage(int OriginalDamage, int Damage, pawn injured, pawn instigatedBy, vector HitLocation, out vector Momentum, class<DamageType> DamageType)
{
	if (ClassIsChildOf(DamageType, class'DamTypeExcessiveGrenade') && IsTeamkill(injured, instigatedBy, DamageType))
		Damage = 0;

	return Super.NetDamage(OriginalDamage, Damage, injured, instigatedBy, HitLocation, Momentum, DamageType);
}

// True when Victim is a different pawn on the same team as Attacker in a team game.
// Delayed damage (the Avril-based grenade) can arrive with no instigator pawn, so the attacker controller
// is taken from the victim's DelayedDamageInstigatorController, as stock TeamGame.ReduceDamage does.
static function bool IsTeamkill(Pawn Victim, Pawn Attacker, optional class<DamageType> DamageType)
{
	local Controller AttackerController;
	local int VictimTeam, AttackerTeam;

	if (Victim == None || Victim.Level == None || !Victim.Level.Game.bTeamGame)
		return false;

	if (Attacker != None)
		AttackerController = Attacker.Controller;
	else if (DamageType != None && DamageType.default.bDelayedDamage)
		AttackerController = Victim.DelayedDamageInstigatorController;

	if (AttackerController == None || AttackerController == Victim.Controller)
		return false;

	VictimTeam = Victim.GetTeamNum();
	AttackerTeam = AttackerController.GetTeamNum();
	return VictimTeam != 255 && AttackerTeam != 255 && VictimTeam == AttackerTeam;
}


defaultproperties
{
}
