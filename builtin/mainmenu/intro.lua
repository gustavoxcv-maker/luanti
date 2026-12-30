-- Abertura das estacoes: paisagem de cerejeira mudando de clima
-- em loop de 54 quadros (108 segundos, 2 s por quadro), logo e
-- PLAY por cima. Sem folhas caindo e sem comando de opacidade.
-- Configuracao so no inicio, pela engrenagem: no menu principal
-- nao tem Settings; pra voltar ao inicio e apertar voltar.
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

	-- Fundo: 8 folhas de quadros das estacoes (a-g com 7 quadros,
	-- h com 5 = 54 quadros). O motor anima cada folha; o codigo
	-- troca de folha no fim de cada uma e volta pra primeira.
	local folhas = {"a", "b", "c", "d", "e", "f", "g", "h"}
	local quadros = {7, 7, 7, 7, 7, 7, 7, 5}
	local folha = data.folha or 1
	local fundo = string.format(
		"animated_image[0,0;%.2f,18;estacoes;%s;%d;2000;1]",
		largura, tex("climas_anim_" .. folhas[folha] .. ".jpg"),
		quadros[folha])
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
	-- sem opacidade: no aparelho virou retangulo cinza.
	local logo_fs
	if data.logo_pronto then
		logo_fs = string.format("image[%.2f,1;%.2f,%.2f;",
			(largura - logo) / 2, logo, logo / 4.146) ..
			tex("menu_header.png") .. "]"
	else
		logo_fs = string.format(
			"animated_image[%.2f,1;%.2f,%.2f;logo;%s;8;200;1]",
			(largura - logo) / 2, logo, logo / 4.146,
			tex("logo_anim.png"))
	end
	local play_fs
	if data.play_pronto then
		play_fs = string.format(
			"style[play;border=false]image_button[%.2f,16.0;%.2f,%.2f;",
			(largura - bw) / 2, bw, bw * 409 / 1371) ..
			tex("botao_jogar.png") .. ";play;;false;false]"
	elseif data.logo_pronto then
		play_fs = string.format(
			"animated_image[%.2f,16.0;%.2f,%.2f;playanim;%s;8;200;1]",
			(largura - bw) / 2, bw, bw * 409 / 1371,
			tex("play_anim.png")) ..
			string.format(
				"style[play;border=false]button[%.2f,16.0;%.2f,%.2f;play;]",
				(largura - bw) / 2, bw, bw * 409 / 1371)
	else
		play_fs = ""
	end
	return tela .. fundo .. logo_fs .. play_fs ..
		(data.play_pronto and string.format(
			"style[config;border=false]image_button[%.2f,16.2;1.1,1.1;",
			largura - 1.7) ..
			tex("engrenagem.png") .. ";config;;false;false]" or "")
end

local function open_worlds(dlg)
	dlg.data.fechado = true
	dlg:delete()
	main:set_tab("local")
end

local function mostrar(dlg)
	if not core.after then
		dlg.data.logo_pronto = true
		dlg.data.play_pronto = true
		return
	end
	core.after(1.7, function()
		if dlg.data.fechado then return end
		dlg.data.logo_pronto = true
		ui.update()
		core.after(1.7, function()
			if dlg.data.fechado then return end
			dlg.data.play_pronto = true
			ui.update()
		end)
	end)
end

local function buttons(dlg, fields)
	if dlg.data.stage == 1 then
		if fields.skip then
			dlg.data.stage = 2
			mostrar(dlg)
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
intro.data.folha = 1

-- Troca a folha das estacoes no fim de cada uma (7 quadros x
-- 2 s = 14 s; a ultima, 5 quadros = 10 s) e volta pra
-- primeira: loop de 108 segundos, sem tempo extra.
local function trocar_folha()
	if intro.data.fechado then return end
	local quadros = {7, 7, 7, 7, 7, 7, 7, 5}
	local atual = intro.data.folha or 1
	if core.after then
		core.after(quadros[atual] * 2, function()
			if intro.data.fechado then return end
			intro.data.folha = atual % 8 + 1
			ui.update()
			trocar_folha()
		end)
	end
end
trocar_folha()
intro:set_parent(main)
main:hide()
intro:show()
ui.update()

-- Logo aparece sozinho depois de 5 segundos (ou ao tocar).
if core.after then
	core.after(5, function()
		if intro.data.stage == 1 and not intro.data.fechado then
			intro.data.stage = 2
			mostrar(intro)
			ui.update()
		end
	end)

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
