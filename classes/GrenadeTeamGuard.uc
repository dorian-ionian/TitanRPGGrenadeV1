class GrenadeTeamGuard extends GameRules;

// Zeroes grenade splash damage dealt to teammates of the thrower. Other damage passes through unchanged.
function int NetDamage(int OriginalDamage, int Damage, pawn injured, pawn instigatedBy, vector HitLocation, out vector Momentum, class<DamageType> DamageType)
{
	if (ClassIsChildOf(DamageType, class'DamTypeExcessiveGrenade') && IsTeamkill(injured, instigatedBy))
		Damage = 0;

	return Super.NetDamage(OriginalDamage, Damage, injured, instigatedBy, HitLocation, Momentum, DamageType);
}

// True when Victim is a different pawn on the same team as Attacker in a team game.
static function bool IsTeamkill(Pawn Victim, Pawn Attacker)
{
	if (Victim == None || Attacker == None || Victim == Attacker || Attacker.Level == None || !Attacker.Level.Game.bTeamGame)
		return false;

	return Victim.GetTeamNum() != 255 && Victim.GetTeamNum() == Attacker.GetTeamNum();
}

defaultproperties
{
}
