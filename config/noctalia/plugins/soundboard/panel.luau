--!nonstrict
local volume = { call = 0, you = 0 }
-- The sliders stay off until sound-volume has answered, so a drag can't save
-- the zeros above over the other slider's real volume.
local loaded = false

local function run(argv, onDone)
	noctalia.runAsync(argv, function(result)
		if result.exitCode ~= 0 then
			noctalia.notifyError("Soundboard", argv[1] .. " failed: " .. result.stderr)
		elseif onDone then
			onDone(result.stdout)
		end
	end)
end

local render

local function slider(key, title, glyph)
	return ui.column({ gap = 6 }, {
		ui.label({ text = title, fontSize = 13 }),
		ui.row({ align = "center", gap = 10 }, {
			ui.glyph({ name = glyph, size = 20 }),
			ui.slider({
				key = key,
				min = 0,
				max = 100,
				step = 1,
				value = volume[key],
				enabled = loaded,
				flexGrow = 1,
				onChange = function(value)
					volume[key] = math.round(tonumber(value) or volume[key])
					render()
				end,
				-- Fires on release, and after each wheel or arrow key step.
				onDragEnd = function()
					run({ "sound-volume", tostring(volume.call), tostring(volume.you) })
				end,
			}),
			ui.label({ text = loaded and volume[key] .. "%" or "", fontSize = 13, width = 40, textAlign = "end" }),
		}),
	})
end

function render()
	panel.render(ui.column({ gap = 14 }, {
		ui.column({ gap = 2 }, {
			ui.label({ text = "Soundboard", fontSize = 18, fontWeight = "bold" }),
			ui.label({ text = "Volume of sound-pick's clips", fontSize = 12, color = "on_surface_variant" }),
		}),
		slider("call", "In the call", "speakerphone"),
		slider("you", "For you", "headphones"),
		ui.row({}, {
			ui.button({
				text = "Stop playing",
				glyph = "player-stop",
				variant = "primary",
				onClick = function()
					run({ "sound-stop" })
				end,
			}),
		}),
	}))
end

function onOpen()
	render()
	-- Read on every open: sound-volume also runs from a terminal.
	run({ "sound-volume" }, function(out)
		local call, you = out:match("call (%d+)%%, you (%d+)%%")
		if call then
			volume.call, volume.you = tonumber(call), tonumber(you)
			loaded = true
			render()
		end
	end)
end
