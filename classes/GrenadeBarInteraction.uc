class GrenadeBarInteraction extends Interaction;

// Draws one recharge row per grenade charge, just left of the weapon bar, only while the pawn owns a GrenadeCharger.
function PostRender(Canvas Canvas)
{
	local Pawn P;
	local GrenadeCharger G;
	local float W, H, X, Y, Gap, RowH, RowY, Fill, Red, Green;
	local int Count, i;

	if (ViewportOwner == None || ViewportOwner.Actor == None)
		return;

	P = ViewportOwner.Actor.Pawn;
	if (P == None)
		return;

	G = GrenadeCharger(P.FindInventoryType(class'GrenadeCharger'));
	if (G == None)
		return;

	// Fractions of the canvas, measured from the first weapon slot in the game screenshot.
	// The HUD class is not reliably HudBDeathMatch, so the stock HUD layout isn't used here.
	W = 0.037 * Canvas.ClipX;
	H = 0.065 * Canvas.ClipY;
	X = 0.236 * Canvas.ClipX - 0.003 * Canvas.ClipX - W;
	Y = 0.931 * Canvas.ClipY;

	// One horizontal row per max charge, stacked top to bottom. Each row recharges on its own.
	Count = G.MaxCharges;
	if (Count < 1)
		Count = 1;
	Gap = 0.003 * Canvas.ClipY;
	RowH = (H - Gap * (Count - 1)) / Count;

	for (i = 0; i < Count; i++)
	{
		RowY = Y + i * (RowH + Gap);
		Fill = G.GetSlotFill(i);

		Canvas.SetPos(X, RowY);
		Canvas.SetDrawColor(40, 40, 40, 200);
		Canvas.DrawTile(Texture'Engine.WhiteSquareTexture', W, RowH, 0, 0, 2, 2);

		if (Fill > 0.0)
		{
			// Red when empty, blending to green when ready.
			Red = 255.0 * (1.0 - Fill);
			Green = 255.0 * Fill;
			Canvas.SetPos(X, RowY);
			// A full charge pulses its brightness so a ready grenade stands out. Canvas ignores alpha here, so brightness is what changes.
			if (Fill >= 0.999)
				Green = Green * (0.25 + 0.75 * (0.5 + 0.5 * Sin(ViewportOwner.Actor.Level.TimeSeconds * 6.0)));
			Canvas.SetDrawColor(int(Red), int(Green), 0, 230);
			Canvas.DrawTile(Texture'Engine.WhiteSquareTexture', W * Fill, RowH, 0, 0, 2, 2);
		}
	}
}

defaultproperties
{
	bVisible=True
}
