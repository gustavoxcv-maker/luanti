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
		string.format("style[play;border=false]image_button[%.2f,13;12,%.2f;", (largura - 12) / 2, 12 * 194 / 612) ..
		tex("botao_jogar.png") .. ";play;;false;false]"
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

-- Configurações: tela cheia, interruptores e sem botões "Definir"
local criar_config = create_settings_dlg
if criar_config then
	create_settings_dlg = function(...)
		local dlg = criar_config(...)
		local original = dlg.formspec
		local tratar = dlg.buttonhandler
		local chaves, campos = {}, {}

		dlg.formspec = function(...)
			chaves, campos = {}, {}
			local fs = original(...)
			fs = fs:gsub("\\%]", "\1"):gsub("\\;", "\2")
			fs = fs:gsub("padding%[[^%]]*%]", ""):gsub("bgcolor%[[^%]]*%]", "")
			fs = fs:gsub("(size%[[^%]]*%])",
				"%1padding[0.01,0.01]bgcolor[#1E1E1EFF;both;#121212FF]", 1)

			fs = fs:gsub("checkbox%[([^,;]+),([^;]+);([^;%]]+);([^;%]]*);?([^%]]*)%]",
				function(x, y, nome, texto, marcado)
					local ligado = marcado == "true"
					chaves[nome] = ligado
					x, y = tonumber(x), tonumber(y)
					return string.format(
						"style[%s;bgcolor=%s]button[%f,%f;1.1,0.5;%s;%s]label[%f,%f;%s]",
						nome, ligado and "#3CA52A" or "#777777", x, y - 0.25, nome,
						ligado and "SIM" or "NÃO", x + 1.25, y, texto)
				end)

			fs = fs:gsub("button%[[^;%]]+;[^;%]]+;set_([^;%]]+);[^%]]*%]", function(nome)
				campos[nome] = false
				return ""
			end)
			for nome in pairs(campos) do
				local padrao = nome:gsub("%p", "%%%0")
				campos[nome] = fs:match("field%[[^;]+;[^;]+;" .. padrao .. ";[^;]*;([^%]]*)%]")
			end
			return (fs:gsub("\1", "\\]"):gsub("\2", "\\;"))
		end

		dlg.buttonhandler = function(this, fields)
			for nome, ligado in pairs(chaves) do
				if fields[nome] then
					fields[nome] = tostring(not ligado)
				end
			end
			-- salva o valor digitado sem precisar de "Definir"
			for nome, antes in pairs(campos) do
				if antes and fields[nome] and core.formspec_escape(fields[nome]) ~= antes then
					fields["set_" .. nome] = true
					break
				end
			end
			return tratar(this, fields)
		end
		return dlg
	end
end
