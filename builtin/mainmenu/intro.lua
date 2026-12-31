-- Abertura das estacoes: paisagem de cerejeira mudando de clima
-- em loop de 54 quadros (108 segundos, 2 s por quadro), logo e
-- PLAY por cima. Sem folhas caindo e sem comando de opacidade.
-- Configuracao so no inicio, pela engrenagem: no menu principal
-- nao tem Settings; pra voltar ao inicio e apertar voltar.
local main = ui.find_by_name("maintab")
if not main then return end

-- Opcao de opacidade reutilizavel: devolve a cor com o
-- nivel pedido (0 = transparente, 1 = solido), pra usar
-- em qualquer caixa/elemento do codigo.
local function opacidade(cor, nivel)
	local alfa = string.format("%02X",
		math.floor(math.max(0, math.min(1, nivel or 1)) * 255))
	return cor .. alfa
end

-- Espera no menu principal: core.after nao roda aqui, entao
-- usa um trabalho async que espera e chama de volta.
local function esperar(segundos, func)
	if core.handle_async then
		-- A documentacao do menu pede os parametros numa
		-- tabela: async_job recebe essa tabela.
		core.handle_async(function(params)
			local tempo = params[1]
			local inicio = os.clock()
			while os.clock() - inicio < tempo do end
			return true
		end, {segundos}, function()
			func()
		end)
	elseif core.after then
		core.after(segundos, func)
	end
end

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
			"box[" .. (largura/2-6) .. ",6;12,5;" .. opacidade("#121212", 0.9) .. "]" ..
			"label[" .. (largura/2-2.2) .. ",7.5;Quer sair do jogo?]" ..
			"style[sim;border=false;bgcolor=#3CA52A]button[" ..
			(largura/2-5) .. ",9.5;4.5,1.2;sim;SIM]" ..
			"style[nao;border=false;bgcolor=#777777]button[" ..
			(largura/2+0.5) .. ",9.5;4.5,1.2;nao;NÃO]"
	end

	local logo = math.min(largura * 0.85, 16)
	-- Nome/logo aparece devagar, so no codigo, aumentando
	-- sem opacidade: no aparelho virou retangulo cinza.
	local logo_fs
	if data.logo_pronto then
		logo_fs = string.format("image[%.2f,1;%.2f,%.2f;",
			(largura - logo) / 2, logo, logo / 4.146) ..
			tex("menu_header.png") .. "]"
	else
		logo_fs = string.format(
			"animated_image[%.2f,1;%.2f,%.2f;logo;%s;8;400;1]",
			(largura - logo) / 2, logo, logo / 4.146,
			tex("logo_anim.png"))
	end
	-- Botao Jogar estilo Bedrock no lugar do PLAY: so entra
	-- na tela depois do logo (play_pronto), entao nao aparece
	-- retangulo cinza antes dele. O estilo cinza vem do
	-- style_type[button] da interface Bedrock, no fim do arquivo.
	local play_fs = ""
	if data.play_pronto then
		local jw = math.min(10.5, largura * 0.72)
		local jx = (largura - jw) / 2
		-- Sombra projetada dos botoes, so no codigo: caixa
		-- preta transparente deslocada atras de cada botao.
		-- O style_type limpa a textura de caixa so aqui.
		local verde_fs = ""
		if data.verde then
			local ys = {play = 10.0, config = 11.75, mods = 13.5}
			verde_fs = string.format(
				"image[%.2f,%.2f;%.2f,1.45;%s]",
				jx, ys[data.verde] or 10.0, jw,
				tex("ui_botao_verde2.png"))
		end
		play_fs = verde_fs .. string.format(
			"style_type[box;bgimg=]" ..
			"box[%.2f,10.09;%.2f,1.45;#00000055]" ..
			"box[%.2f,11.84;%.2f,1.45;#00000055]" ..
			"box[%.2f,13.59;%.2f,1.45;#00000055]" ..
			"box[%.2f,9.96;%.2f,1.53;#141414]" ..
			"box[%.2f,11.71;%.2f,1.53;#141414]" ..
			"box[%.2f,13.46;%.2f,1.53;#141414]" ..
			"button[%.2f,10.0;%.2f,1.45;play" .. (data.vez or 0) ..
			";Jogar]" ..
			"button[%.2f,11.75;%.2f,1.45;config" .. (data.vez or 0) ..
			";Opções]" ..
			"button[%.2f,13.5;%.2f,1.45;mods" .. (data.vez or 0) ..
			";Mods]" ..
			"box[%.2f,11.24;%.2f,0.13;#D2D2D2]" ..
			"box[%.2f,12.99;%.2f,0.13;#D2D2D2]" ..
			"box[%.2f,14.74;%.2f,0.13;#D2D2D2]",
			jx + 0.07, jw, jx + 0.07, jw, jx + 0.07, jw,
			jx - 0.04, jw + 0.08, jx - 0.04, jw + 0.08,
			jx - 0.04, jw + 0.08,
			jx, jw, jx, jw, jx, jw,
			jx + 0.08, jw - 0.16, jx + 0.08, jw - 0.16,
			jx + 0.08, jw - 0.16)
	end
	-- Sem engrenagem: configuracoes pelo botao Opcoes.
	return tela .. fundo .. logo_fs .. play_fs
end

local function open_tab(dlg, tab)
	dlg:hide()
	dlg.hidden = true
	main.hidden = false
	main:set_tab(tab)
	main:show()
	ui.update()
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
			dlg.data.fechado = true
			dlg:hide()
			ui.update()
			if core.close then core.close() end
		elseif fields.nao then
			dlg.data.stage = 2
			ui.update()
		end
		return true
	end
	local clicado = ""
	for nome in pairs(fields) do clicado = clicado .. nome .. " " end
	local function clicar(nome, acao)
		dlg.data.vez = (dlg.data.vez or 0) + 1
		dlg.data.verde = nome
		ui.update()
		if core.after then
			core.after(0.35, function()
				dlg.data.verde = nil
				acao()
			end)
		else
			dlg.data.verde = nil
			acao()
		end
		return true
	end
	if clicado:find("play") then
		return clicar("play", function()
			open_tab(dlg, "local_game") end)
	end
	if clicado:find("mods") then
		return clicar("mods", function()
			open_tab(dlg, "content") end)
	end
	if clicado:find("config") then
		return clicar("config", function()
			dlg:hide()
			local cfg = create_settings_dlg()
			cfg:set_parent(dlg)
			cfg:show()
			ui.update()
		end)
	end
	if fields.quit then
		dlg.data.stage = 3 ui.update()
		return true
	end
	return false
end

local function events(dlg, event)
	if event == "MenuQuit" then
		if main then main:hide() end
		if dlg.data.stage == 3 then
			dlg.data.stage = 2
		else
			dlg.data.stage = 3
		end
		ui.update()
		return true
	end
	return false
end


local intro = dialog_create("intro", formspec, buttons, events)
intro.data.stage = 2
intro.data.offset = 0
intro.data.folha = 1

-- Troca a folha das estacoes no fim de cada uma (7 quadros x
-- 2 s = 14 s; a ultima, 5 quadros = 10 s) e volta pra
-- primeira: loop de 108 segundos, sem tempo extra.
local function trocar_folha(espera_inicial)
	if intro.data.fechado then return end
	local quadros = {7, 7, 7, 7, 7, 7, 7, 5}
	local atual = intro.data.folha or 1
	esperar(espera_inicial or quadros[atual] * 2, function()
		intro.data.folha = atual % 8 + 1
				ui.update()
		trocar_folha()
	end)
end
-- Logo e PLAY param primeiro (3,4 s); so depois comeca a
-- troca de folha, descontando esse tempo da primeira folha
-- (14 - 3,4 = 10,6 s), pra nao atrasar as estacoes.
esperar(3.3, function()
	intro.data.logo_pronto = true
	ui.update()
	trocar_folha(10.7)
end)
esperar(6.5, function()
	intro.data.play_pronto = true
	ui.update()
end)
-- Sem o tema do Mineclonia no menu principal: sem nome no
-- canto, sem logo dele e sem o fundo dele.
if mm_game_theme then
	local set_engine_original = mm_game_theme.set_engine
	mm_game_theme.set_engine = function()
		set_engine_original(true)
	end
	mm_game_theme.set_game = function()
		mm_game_theme.set_engine()
	end
	mm_game_theme.set_engine()
end
-- Configuracao so no inicio, pela engrenagem: tira o botao
-- Settings do menu principal.
if main.set_end_button then main:set_end_button(nil) end
-- Voltar no menu principal: volta primeiro pro inicio com
-- PLAY, sem perguntar sair. No inicio, voltar de novo
-- pergunta SIM/NAO (stage 3).
if main.set_global_event_handler then
	main:set_global_event_handler(function(tabview, event)
		if event == "MenuQuit" then
			tabview:hide()
			intro.data.stage = 2
			intro.data.fechado = false
			intro:show()
			ui.update()
			return true
		end
		return true
	end)
end
-- Sem pai: com pai, o voltar da abertura caia no menu
-- principal em vez de perguntar se quer sair.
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
			-- Configuracoes tambem abrem sobre o fundo em
			-- loop das estacoes, igual a abertura.
			local folhas = {"a", "b", "c", "d", "e", "f", "g", "h"}
			local quadros = {7, 7, 7, 7, 7, 7, 7, 5}
			local folha = intro.data.folha or 1
			local fundo_cfg = string.format(
				"style[fundo_cfg;noclip=true]" ..
				"animated_image[-6.25,-1.6;28,12.6;fundo_cfg;%s;%d;2000;1]",
				tex("climas_anim_" .. folhas[folha] .. ".jpg"),
				quadros[folha])
			fs = fs:gsub("(size%[[^%]]*%])",
				"%1padding[0.01,0.01]bgcolor[;neither]" ..
				fundo_cfg:gsub("%%", "%%%%"), 1)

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

-- Interface estilo Bedrock: botoes com a textura da UI
-- em todos os menus.
-- OPCAO: clarear o botao so no codigo, usando a textura
-- que ja tem. 0 = original cinza, 255 = branco total.
local function textura_botao(nome, cor, forca)
	local mod = ""
	if forca and forca > 0 then
		mod = "^[noalpha^[colorize:" .. cor .. ":" .. forca
	end
	return core.formspec_escape(defaulttexturedir .. nome .. mod)
end
-- Cor do botao ao clicar/passar por cima, igual ao video:
-- verde com texto branco.
if core.set_formspec_prepend then
	core.set_formspec_prepend(
		"style_type[button;bgimg=" ..
		textura_botao("ui_botao.png") ..
		";bgimg_hovered=" ..
		textura_botao("ui_botao_hover.png") ..
		";bgimg_pressed=" ..
		textura_botao("ui_botao_hover.png") ..
		";bgimg_middle=12,12,-12,-12;border=false;textcolor=#3F3F3F;bgcolor=#FFFFFF;bgcolor_hovered=#FFFFFF;bgcolor_pressed=#FFFFFF]" ..
		"style_type[box;bgimg=" .. defaulttexturedir ..
		"ui_caixa.png;bgimg_middle=4,4,-4,-4]")
end
