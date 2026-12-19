--!strict
-- Per-hour lighting grade on top of Theme's sky ramp: index 1-6 are 6 PM to 11 PM, 7 is Midnight.
-- Colours come from Theme.sky so the ramp stays the one place to change them. Presentation tweens these
-- with the hour; the static Lighting setup (tonemapper, effect instances) is in default.project.json, and
-- LightingStyle (Realistic) is set by hand in the place.
--
-- Keep the outdoor fill close to neutral grey: a dark red fill at night turns fighters near-black.
--
-- The rule from the art lock: the world and sky carry the hour; fighters, weapons and gameplay cues stay
-- bright and readable at every hour. So the grade darkens and reddens the shadows and the outdoor fill, but
-- keeps exposure up and the screen tint light.
export type Hour = {
	outdoor: number, -- OutdoorAmbient brightness, on the hour's low-sky colour
	shadowTint: number, -- how far shadow fill leans to the low-sky colour (0 = neutral)
	sunTint: number, -- ColorShift_Top strength from the low-sky colour
	contrast: number,
	saturation: number,
	screenTint: number, -- ColorCorrection tint toward the low-sky colour (keep small: it tints fighters too)
	bloom: number, -- glow on candles, flames, neon and the vortexes
	sunRays: number,
	exposure: number,
}

local function hour(t: Hour): Hour
	return table.freeze(t)
end

return table.freeze({
	hours = table.freeze({
		-- 6 PM dusk: warm, golden, sun rays low on the horizon.
		hour({
			outdoor = 0.55,
			shadowTint = 0.2,
			sunTint = 0.55,
			contrast = 0.04,
			saturation = 0.12,
			screenTint = 0.04,
			bloom = 0.45,
			sunRays = 0.08,
			exposure = 0.3,
		}),
		hour({
			outdoor = 0.52,
			shadowTint = 0.15,
			sunTint = 0.5,
			contrast = 0.04,
			saturation = 0.12,
			screenTint = 0.05,
			bloom = 0.5,
			sunRays = 0.06,
			exposure = 0.3,
		}),
		hour({
			outdoor = 0.5,
			shadowTint = 0.12,
			sunTint = 0.45,
			contrast = 0.04,
			saturation = 0.1,
			screenTint = 0.05,
			bloom = 0.55,
			sunRays = 0.03,
			exposure = 0.25,
		}),
		-- 9 PM DEMON TIME: the jump in glow sells the switch.
		hour({
			outdoor = 0.5,
			shadowTint = 0.1,
			sunTint = 0.4,
			contrast = 0.04,
			saturation = 0.14,
			screenTint = 0.06,
			bloom = 0.8,
			sunRays = 0,
			exposure = 0.25,
		}),
		hour({
			outdoor = 0.5,
			shadowTint = 0.1,
			sunTint = 0.35,
			contrast = 0.05,
			saturation = 0.12,
			screenTint = 0.06,
			bloom = 0.85,
			sunRays = 0,
			exposure = 0.35,
		}),
		hour({
			outdoor = 0.52,
			shadowTint = 0.1,
			sunTint = 0.3,
			contrast = 0.06,
			saturation = 0.1,
			screenTint = 0.06,
			bloom = 0.9,
			sunRays = 0,
			exposure = 0.5,
		}),
		-- Midnight (Sloth result only): near-black world, crimson glow.
		hour({
			outdoor = 0.48,
			shadowTint = 0.15,
			sunTint = 0.2,
			contrast = 0.08,
			saturation = 0.05,
			screenTint = 0.05,
			bloom = 1,
			sunRays = 0,
			exposure = 0.5,
		}),
	}),
	bloomSize = 12,
	bloomThreshold = 0.95,
	sunRaysSpread = 0.7,
})
