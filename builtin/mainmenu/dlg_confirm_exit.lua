-- Luanti
-- Copyright (C) 2025 siliconsniffer
-- SPDX-License-Identifier: LGPL-2.1-or-later


local function exit_dialog_formspec()
	-- Mesmo jeito da referencia: titulo em cima, pergunta
	-- no meio, sair verde e continuar claro embaixo.
	local formspec = {
		"formspec_version[10]" ..
		"size[13,6.2]" ..
		"position[0.5,0.5]" ..
		"anchor[0.5,0.5]" ..
		"box[0,0;13,6.2;#3A3A3A]" ..
		"box[0,0;13,1.3;#5A5A5A]" ..
		"box[0,4.3;13,1.9;#4A4A4A]" ..
		"style_type[label;font=bold]" ..
		"label[4.6,0.65;Sair do Minetest Beta]" ..
		"label[3.4,2.6;Deseja mesmo sair do Minetest Beta?]" ..
		"style[btn_quit_confirm_yes;bgcolor=#3C8527;" ..
		"textcolor=#FFFFFF;border=false]" ..
		"style[btn_quit_confirm_cancel;bgcolor=#D0D0D0;" ..
		"textcolor=#1E1E1E;border=false]" ..
		"button[0.5,4.75;5.9,1.1;btn_quit_confirm_yes;" ..
		"Sair do Minetest Beta]" ..
		"button[6.6,4.75;5.9,1.1;btn_quit_confirm_cancel;" ..
		"Continuar jogando]" ..
		"set_focus[btn_quit_confirm_cancel]"
	}
	return table.concat(formspec, "")
end


local function exit_dialog_buttonhandler(this, fields)
	if fields.cb_show_dialog ~= nil then
		core.settings:set_bool("enable_esc_dialog", core.is_yes(fields.cb_show_dialog))
		return false
	elseif fields.btn_quit_confirm_yes then
		this:delete()
		core.close()
		-- Sair na hora, sem esperar animacao nenhuma.
		if os and os.exit then os.exit(0) end
		return true
	elseif fields.btn_quit_confirm_cancel then
		this:delete() -- volta pra tela de inicio
		return true
	end
end


local function event_handler(event)
	if event == "DialogShow" then
		mm_game_theme.set_engine(true) -- hide the menu header
		return true
	end
	return false
end


function create_exit_dialog()
	local retval = dialog_create("dlg_exit",
		exit_dialog_formspec,
		exit_dialog_buttonhandler,
		event_handler)
	return retval
end
