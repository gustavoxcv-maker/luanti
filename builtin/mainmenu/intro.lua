-- Abertura: animação -> botão JOGAR -> lista de mundos
local main = ui.find_by_name("maintab")
if not main then return end

local function tex(nome)
	return core.formspec_escape(defaulttexturedir .. nome)
end

local function formspec(data)
	local info = core.get_window_info and core.get_window_info()
	local largura = 32
	if info and info.size and info.size.y > 0 then
		largura = 18 * info.size.x / info.size.y
	end
	local dim = string.format("%.2f,18", largura)
	local tela = "formspec_version[6]size[" .. dim .. "]padding[0,0]bgcolor[#050712FF;both;#050712FF]"

	if data.stage == 1 then
		return tela ..
			"animated_image[0,0;" .. dim .. ";anim;" .. tex("intro.png") .. ";14;300]" ..
			"style[skip;border=false]button[0,0;" .. dim .. ";skip;]"
	end

	local logo = largura * 0.5
	return tela ..
		"image[0,0;" .. dim .. ";" .. tex("intro_fundo.png") .. "]" ..
		string.format("image[%.2f,1;%.2f,%.2f;", (largura - logo) / 2, logo, logo / 4.146) ..
		tex("menu_header.png") .. "]" ..
		"style[play;bgcolor=#e8641a;textcolor=#ffffff;font=bold;font_size=*2]" ..
		string.format("button[%.2f,13.8;10,2.4;play;JOGAR]", (largura - 10) / 2)
end

local function next_stage(dlg)
	if dlg.data.stage == 1 then
		dlg.data.stage = 2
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
	if event == "MenuQuit" then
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

-- espera a animação terminar e avança sozinho
core.handle_async(function()
	if core.get_us_time then
		local fim = core.get_us_time() + 4150000
		while core.get_us_time() < fim do end
	else
		local fim = os.time() + 5
		while os.time() < fim do end
	end
	return true
end, {}, function()
	next_stage(intro)
end)
