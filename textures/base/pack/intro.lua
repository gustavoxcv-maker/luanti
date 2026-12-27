-- Abertura: animação de carregamento -> botão JOGAR -> lista de mundos
local main = ui.find_by_name("maintab")
if not main then return end

local function formspec(data)
	if data.stage == 1 then
		return "formspec_version[6]size[16,9]bgcolor[#000000FF;true]" ..
			"animated_image[0,0;16,9;anim;" ..
			core.formspec_escape(defaulttexturedir .. "intro.png") ..
			";14;270]" ..
			"style[skip;border=false]button[0,0;16,9;skip;]"
	end
	return "formspec_version[6]size[8,3]bgcolor[#00000000]" ..
		"style[play;bgcolor=#e8641a;textcolor=#ffffff;font=bold;font_size=*2]" ..
		"button[1,0.7;6,1.6;play;JOGAR]"
end

local function next_stage(dlg)
	if dlg.data.stage == 1 then
		dlg.data.stage = 2
		mm_game_theme.set_engine() -- mostra o logotipo no topo
		ui.update()
	end
end

local function open_worlds(dlg)
	dlg:delete()
	main:set_tab("local")
end

local function buttons(dlg, fields)
	if dlg.data.stage == 1 then
		if fields.skip then next_stage(dlg) end
		return true
	end
	if fields.play then
		open_worlds(dlg)
		return true
	end
	return false
end

local function events(dlg, event)
	if event == "MenuQuit" then -- botão "voltar" do celular
		if dlg.data.stage == 1 then next_stage(dlg) else open_worlds(dlg) end
		return true
	end
	return false
end

local intro = dialog_create("intro", formspec, buttons, events)
intro.data.stage = 1
intro:set_parent(main)
main:hide()
intro:show()
ui.update()

-- espera uns 4 segundos em segundo plano e avança sozinho
core.handle_async(function()
	local fim = os.time() + 4
	while os.time() < fim do end
	return true
end, {}, function()
	next_stage(intro)
end)
