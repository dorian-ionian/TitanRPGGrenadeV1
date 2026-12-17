class DamTypeExcessiveGrenade extends RPGDamageType;

// Own damage type so the teamkill guard can tell grenade damage apart from Avril damage.
// RPGDamageType with bNoWeaponCredit: the held weapon earns no proficiency from grenade hits or kills.

defaultproperties
{
	bNoWeaponCredit=True
	bDelayedDamage=True
	VehicleDamageScaling=1.600000
	DeathString="%k blew %o away with an Excessive Grenade."
	FemaleSuicide="%o blew herself up with an Excessive Grenade."
	MaleSuicide="%o blew himself up with an Excessive Grenade."
	ThemSuicide="%o blew themselves up with an Excessive Grenade."
}
