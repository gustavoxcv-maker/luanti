-- Abertura leve: ceu preto estrelado em loop e o planeta girando
-- bem devagar (quadros ja girados, animados pelo motor), logo e
-- PLAY por cima. Sem redesenhar a tela a cada passo.
-- Configuracao so no inicio, pela engrenagem: no menu principal
-- nao tem Settings; pra voltar ao inicio e apertar voltar.
local main = ui.find_by_name("maintab")
if not main then return end

local function tex(nome)
	return core.formspec_escape(defaulttexturedir .. nome)
end

-- Opacidade separada, pra usar em qualquer imagem:
-- fade("arquivo.png", 0) invisivel, fade("arquivo.png", 255) visivel.
local function fade(nome, opacidade)
	return core.formspec_escape(defaulttexturedir ..
		string.format("%s^[opacity:%d]", nome, opacidade or 255))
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

	-- Ceu: folha com 3 quadros, troca a cada 900 ms (loop).
	-- Planeta: folha com 12 quadros ja girados, 1 quadro a cada
	-- 1350 ms = 1 grau a cada 5,4 segundos, ida e volta.
	local folhas = {"planeta_ida_a.png", "planeta_ida_b.png",
		"planeta_volta_a.png", "planeta_volta_b.png"}
	local folha = folhas[data.folha or 1]
	local cap_h = largura * 0.306
	local fundo = string.format(
		"animated_image[0,0;%.2f,18;ceu;%s;3;900;1]", largura,
		tex("ceu_anim.jpg")) ..
		string.format(
		"animated_image[0,%.2f;%.2f,%.2f;planeta;%s;12;1350;1]",
		18 - cap_h, largura, cap_h, tex(folha))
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
	local bw = math.min(6, largura * 0.47)
	-- Nome/logo aparece devagar, so no codigo, aumentando
	-- a opacidade de 0 ate 255.
	local logo_fs = string.format("image[%.2f,1;%.2f,%.2f;",
		(largura - logo) / 2, logo, logo / 4.146) ..
fade("menu_header.png", data.opacidade or 0) .. "]"
	return tela .. fundo .. logo_fs ..
		string.format(
			"style[play;border=false]image_button[%.2f,16.0;%.2f,%.2f;",
			(largura - bw) / 2, bw, bw * 409 / 1371) ..
fade("botao_jogar.png", data.opacidade_play or 0) ..
		";play;;false;false]" ..
		string.format(
			"style[config;border=false]image_button[%.2f,16.2;1.1,1.1;",
			largura - 1.7) ..
fade("engrenagem.png", data.opacidade_play or 0) ..
		";config;;false;false]"
end

local function open_worlds(dlg)
	dlg.data.fechado = true
	dlg:delete()
	main:set_tab("local")
end

local function fade_logo(dlg)
	-- Logo primeiro, PLAY depois: opacidade aumentando no codigo.
	dlg.data.opacidade = 0
	dlg.data.opacidade_play = 0
	local function passo_play()
		if dlg.data.fechado then return end
		dlg.data.opacidade_play =
			math.min(255, (dlg.data.opacidade_play or 0) + 16)
		ui.update()
		if dlg.data.opacidade_play < 255 then
			core.after(0.12, passo_play)
		end
	end
	local function passo()
		if dlg.data.fechado then return end
		dlg.data.opacidade = math.min(255, (dlg.data.opacidade or 0) + 16)
		ui.update()
		if dlg.data.opacidade < 255 then
			core.after(0.12, passo)
		else
			core.after(0.3, passo_play)
		end
	end
	core.after(0.12, passo)
end

local function buttons(dlg, fields)
	if dlg.data.stage == 1 then
		if fields.skip then
			dlg.data.stage = 2
			if core.after then fade_logo(dlg) end
			ui.update()
		end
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
	if fields.config then
		dlg.data.fechado = true
		dlg:delete()
		main:set_tab("settings")
		return true
	end
	if fields.quit then
		dlg.data.stage = 3 ui.update()
		return true
	end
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
			fade_logo(intro)
			ui.update()
		end
	end)
	-- Troca a folha do planeta so quando ela termina:
	-- 12 quadros x 1,35 s = 16,2 s por folha, ida e volta.
	local function passo()
		if intro.data.fechado then return end
		intro.data.folha = ((intro.data.folha or 1) % 4) + 1
		ui.update()
		core.after(16.2, passo)
	end
	core.after(16.2, passo)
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
