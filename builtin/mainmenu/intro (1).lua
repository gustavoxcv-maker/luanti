-- Abertura leve: UMA imagem do planeta deslizando devagar
-- (panorama), logo e PLAY por cima. Sem folhas de animacao.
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
	local tela = "formspec_version[6]size[" .. dim ..
		"]padding[0,0]bgcolor[#050712FF;both;#050712FF]"

	-- Imagem 16:9 preenchendo a tela (corta as laterais em pe).
	local proporcao = 2048 / 1152
	local iw, ih = largura, largura / proporcao
	if ih < 18 then ih, iw = 18, 18 * proporcao end
	local iy = (18 - ih) / 2
	-- Desliza devagar e emenda com a copia ao lado (loop).
	-- So a panoramica do planeta, deslizando bem devagar
	-- em loop infinito (duas copias emendadas).
	local ph = 18
	local pw = ph * 4.5
	local off = data.offset or 0
	data.limite = pw - largura
	local fundo = ""
	for i = 0, 1 do
		fundo = fundo .. string.format(
			"image[%.3f,%.2f;%.2f,%.2f;%s]",
			i * pw - off, 0, pw, ph,
			tex("planeta_panorama.png"))
	end
	if data.stage == 1 then
		return tela .. fundo ..
			"style[skip;border=false]button[0,0;" .. dim .. ";skip;]"
	end
	if data.stage == 3 then
		return tela .. fundo ..
			"box[" .. (largura/2-6) .. ",6;12,5;#121212FF]" ..
			"label[" .. (largura/2-2.2) .. ",7.5;Quer sair do jogo?]" ..
			"style[sim;border=false;bgcolor=#3CA52A]button[" ..
			(largura/2-5) .. ",9.5;4.5,1.2;sim;SIM]" ..
			"style[nao;border=false;bgcolor=#777777]button[" ..
			(largura/2+0.5) .. ",9.5;4.5,1.2;nao;NÃO]"
	end

	local logo = math.min(largura * 0.85, 16)
	local bw = math.min(7, largura * 0.55)
	return tela .. fundo ..
		string.format("image[%.2f,1;%.2f,%.2f;",
			(largura - logo) / 2, logo, logo / 4.146) ..
		tex("menu_header.png") .. "]" ..
		string.format(
			"style[play;border=false]image_button[%.2f,16.0;%.2f,%.2f;",
			(largura - bw) / 2, bw, bw * 386 / 1400) ..
		tex("botao_jogar.png") .. ";play;;false;false]"
end

local function open_worlds(dlg)
	dlg.data.fechado = true
	dlg:delete()
	main:set_tab("local")
end

local function buttons(dlg, fields)
	if dlg.data.stage == 1 then
		if fields.skip then dlg.data.stage = 2 ui.update() end
		return true
	end
	if dlg.data.stage == 3 then
		if fields.sim then
			if core.close then core.close() end
		elseif fields.nao then
			dlg.data.stage = 2
			ui.update()
		end
		return true
	end
	if fields.play then open_worlds(dlg) return true end
	return false
end

local function events(dlg, event)
	if event == "MenuQuit" then
		if dlg.data.stage == 1 then
			dlg.data.stage = 2 ui.update()
		elseif dlg.data.stage == 2 then
			dlg.data.stage = 3 ui.update()
		else
			dlg.data.stage = 2 ui.update()
		end
		return true
	end
	return false
end

local intro = dialog_create("intro", formspec, buttons, events)
intro.data.stage = 1
intro.data.offset = 0
intro:set_parent(main)
main:hide()
intro:show()
ui.update()

-- Logo aparece sozinho depois de 5 segundos (ou ao tocar).
if core.after then
	core.after(5, function()
		if intro.data.stage == 1 and not intro.data.fechado then
			intro.data.stage = 2
			ui.update()
		end
	end)
	-- Panorama: anda um pouquinho a cada 100 ms, bem devagar.
	local function passo()
		if intro.data.fechado then return end
		local limite = intro.data.limite or 41
		intro.data.dir = intro.data.dir or 1
		intro.data.offset = intro.data.offset + 0.003 * intro.data.dir
		if intro.data.offset >= limite then
			intro.data.offset = limite
			intro.data.dir = -1
		elseif intro.data.offset <= 0 then
			intro.data.offset = 0
			intro.data.dir = 1
		end
		intro.data.ceu = (intro.data.ceu or 1) % 3 + 1
		intro.data.angulo = ((intro.data.angulo or 0) + 1) % 360
		ui.update()
		core.after(0.45, passo)
	end
	core.after(0.45, passo)
end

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
