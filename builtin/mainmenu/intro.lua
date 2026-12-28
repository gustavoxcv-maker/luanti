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

	-- Encaixa a imagem (proporcao 2048x1152 = 16:9) sem esticar:
	-- centraliza e deixa o fundo #050712 preencher as bordas.
	local proporcao = 2048 / 1152
	local iw, ih = largura, largura / proporcao
	if ih > 18 then
		ih = 18
		iw = 18 * proporcao
	end
	local ix, iy = (largura - iw) / 2, (18 - ih) / 2
	local retangulo = string.format("%.2f,%.2f;%.2f,%.2f", ix, iy, iw, ih)

	-- Animacao do planeta de blocos em quatro folhas JPG
	-- (2048x1152, 3 + 3 + 3 + 3 + 2 quadros), pra nao serrilhar
	-- na tela do celular. As imagens minusculas fora da tela
	-- pre-carregam as texturas seguintes, pra troca de folha e
	-- pro logo nao travarem.
	local folhas = {
		{"intro_1.jpg", 4},
		{"intro_2.jpg", 4},
		{"intro_3.jpg", 4},
		{"intro_4.jpg", 4},
		{"intro_5.jpg", 4},
		{"intro_6.jpg", 4},
		{"intro_7.jpg", 4},
		{"intro_8.jpg", 4},
		{"intro_9.jpg", 4},
		{"intro_10.jpg", 4},
		{"intro_11.jpg", 4},
		{"intro_12.jpg", 4},
		{"intro_13.jpg", 4},
		{"intro_14.jpg", 4},
	}
	local precarregar = 		"image[-2,-2;0.01,0.01;" .. tex("intro_2.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_3.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_4.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_5.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_6.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_7.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_8.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_9.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_10.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_11.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_12.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_13.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("intro_14.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("fundo_planeta.jpg") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("menu_header.png") .. "]" ..
		"image[-2,-2;0.01,0.01;" .. tex("botao_jogar.png") .. "]"

	local folha = folhas[data.stage]
	if folha then
		return tela .. precarregar ..
			"animated_image[" .. retangulo .. ";anim;" .. tex(folha[1]) ..
			";" .. folha[2] .. ";175]" ..
			"style[skip;border=false]button[0,0;" .. dim .. ";skip;]"
	end

	-- Logo aparecendo devagar (fade-in): alfa sobe de 0 a 255.
	-- O botao PLAY (bem menor que o antigo JOGAR) entra junto,
	-- um pouco depois do logo.
	local logo = largura * 0.5
	local alfa = data.logo_alpha or 255
	local botao = ""
	if alfa >= 160 then
		botao = string.format("style[play;border=false]image_button[%.2f,16.0;7,%.2f;",
			(largura - 7) / 2, 7 * 386 / 1400) ..
			tex("botao_jogar.png") .. "^[opacity:" .. alfa .. ";play;;false;false]"
	end
	-- Fundo do menu: o planeta continua rotacionando em loop
	-- infinito atras do logo e do PLAY (a ultima foto emenda
	-- com a primeira, sem pulo).
	local folha_menu = folhas[data.folha_menu or 1]
	local fundo = "animated_image[" .. retangulo .. ";anim;" ..
		tex(folha_menu[1]) .. ";" .. folha_menu[2] .. ";175]"
	return tela .. fundo ..
		string.format("image[%.2f,1;%.2f,%.2f;", (largura - logo) / 2, logo, logo / 4.146) ..
		tex("menu_header.png") .. "^[opacity:" .. alfa .. "]" ..
		botao
end

local iniciar_fade, iniciar_movimento

local function next_stage(dlg)
	if dlg.data.stage < 15 then
		dlg.data.stage = dlg.data.stage + 1
		if dlg.data.stage == 15 then
			if iniciar_fade then iniciar_fade() end
			if iniciar_movimento then iniciar_movimento() end
		end
		ui.update()
	end
end

local function skip_to_logo(dlg)
	if dlg.data.stage < 15 then
		dlg.data.stage = 15
		if iniciar_fade then iniciar_fade() end
		if iniciar_movimento then iniciar_movimento() end
		ui.update()
	end
end

local function open_worlds(dlg)
	dlg.data.fechado = true
	dlg:delete()
	main:set_tab("local")
end

local function buttons(dlg, fields)
	if dlg.data.stage < 15 then
		if fields.skip then skip_to_logo(dlg) end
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
		if dlg.data.stage < 15 then skip_to_logo(dlg) else open_worlds(dlg) end
		return true
	end
	return false
end

local intro = dialog_create("intro", formspec, buttons, events)
intro.data.stage = 1
intro.data.logo_alpha = 0
intro.data.fundo_offset = 0.5
intro.data.fundo_dir = 1
intro:set_parent(main)
main:hide()
intro:show()
ui.update()

-- Avanca sozinho: folhas 1 a 14 (56 quadros de 175 ms) -> logo.
-- Troca um pouco antes do fim de cada folha pra animacao nao
-- reiniciar e piscar o primeiro quadro. Se o usuario pular tocando
-- na tela, os temporizadores encontram outro estagio e nao fazem nada.
local function esperar(micros, callback)
	core.handle_async(function(params)
		if core.get_us_time then
			local fim = core.get_us_time() + params.micros
			while core.get_us_time() < fim do end
		else
			local fim = os.time() + params.segundos
			while os.time() < fim do end
		end
		return true
	end, {micros = micros, segundos = math.ceil(micros / 1000000)}, callback)
end

local function agendar(micros, estagio_esperado)
	esperar(micros, function()
		if intro.data.stage == estagio_esperado then
			next_stage(intro)
		end
	end)
end

-- Fade-in do logo: alfa 0 -> 255 em passos de 32 a cada 120 ms
-- (cerca de 1 segundo ate aparecer por completo).
iniciar_fade = function()
	intro.data.logo_alpha = 0
	local passo = 0
	local function proximo()
		passo = passo + 1
		if intro.data.fechado or intro.data.stage ~= 15 then return end
		intro.data.logo_alpha = math.min(255, passo * 32)
		ui.update()
		if intro.data.logo_alpha < 255 then
			esperar(120000, proximo)
		end
	end
	esperar(120000, proximo)
end

-- Loop infinito: troca as folhas atras do menu pra sempre,
-- ate o usuario apertar PLAY.
iniciar_movimento = function()
	if intro.data.movendo then return end
	intro.data.movendo = true
	intro.data.folha_menu = 1
	local quadros = {4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4}
	local function passo()
		if intro.data.fechado or intro.data.stage ~= 15 then
			intro.data.movendo = false
			return
		end
		intro.data.folha_menu = intro.data.folha_menu % 14 + 1
		ui.update()
		esperar(quadros[intro.data.folha_menu] * 175000 - 30000, passo)
	end
	esperar(quadros[1] * 175000 - 30000, passo)
end

agendar(670000, 1)
agendar(1370000, 2)
agendar(2070000, 3)
agendar(2770000, 4)
agendar(3470000, 5)
agendar(4170000, 6)
agendar(4870000, 7)
agendar(5570000, 8)
agendar(6270000, 9)
agendar(6970000, 10)
agendar(7670000, 11)
agendar(8370000, 12)
agendar(9070000, 13)
agendar(9770000, 14)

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
