local accent_classes = {
	["a"] = "[aáàäâã]",
	["á"] = "[aáàäâã]",
	["à"] = "[aáàäâã]",
	["ä"] = "[aáàäâã]",
	["â"] = "[aáàäâã]",
	["ã"] = "[aáàäâã]",
	["A"] = "[aáàäâã]",
	["Á"] = "[aáàäâã]",
	["À"] = "[aáàäâã]",
	["Ä"] = "[aáàäâã]",
	["Â"] = "[aáàäâã]",
	["Ã"] = "[aáàäâã]",

	["e"] = "[eéèëê]",
	["é"] = "[eéèëê]",
	["è"] = "[eéèëê]",
	["ë"] = "[eéèëê]",
	["ê"] = "[eéèëê]",
	["E"] = "[eéèëê]",
	["É"] = "[eéèëê]",
	["È"] = "[eéèëê]",
	["Ë"] = "[eéèëê]",
	["Ê"] = "[eéèëê]",

	["i"] = "[iíìïî]",
	["í"] = "[iíìïî]",
	["ì"] = "[iíìïî]",
	["ï"] = "[iíìïî]",
	["î"] = "[iíìïî]",
	["I"] = "[iíìïî]",
	["Í"] = "[iíìïî]",
	["Ì"] = "[iíìïî]",
	["Ï"] = "[iíìïî]",
	["Î"] = "[iíìïî]",

	["o"] = "[oóòöôõ]",
	["ó"] = "[oóòöôõ]",
	["ò"] = "[oóòöôõ]",
	["ö"] = "[oóòöôõ]",
	["ô"] = "[oóòöôõ]",
	["õ"] = "[oóòöôõ]",
	["O"] = "[oóòöôõ]",
	["Ó"] = "[oóòöôõ]",
	["Ò"] = "[oóòöôõ]",
	["Ö"] = "[oóòöôõ]",
	["Ô"] = "[oóòöôõ]",
	["Õ"] = "[oóòöôõ]",

	["u"] = "[uúùüû]",
	["ú"] = "[uúùüû]",
	["ù"] = "[uúùüû]",
	["ü"] = "[uúùüû]",
	["û"] = "[uúùüû]",
	["U"] = "[uúùüû]",
	["Ú"] = "[uúùüû]",
	["Ù"] = "[uúùüû]",
	["Ü"] = "[uúùüû]",
	["Û"] = "[uúùüû]",
}

local function escape_regex_char(char)
	return char:gsub("([\\%.%+%-%*%?%^%$%(%)%[%]%{%}%|])", "\\%1")
end

local function accent_insensitive_pattern(text)
	local parts = {}
	for _, char in ipairs(vim.fn.split(text, [[\zs]])) do
		parts[#parts + 1] = accent_classes[char] or escape_regex_char(char)
	end
	return table.concat(parts)
end

local function live_grep_accent_insensitive()
	local grep_source = require("snacks.picker.source.grep")

	Snacks.picker.pick("grep", {
		cwd = LazyVim.root(),
		regex = true,
		live = true,
		supports_live = true,
		args = { "--ignore-case" },
		finder = function(opts, ctx)
			-- Transform only the text sent to ripgrep. The picker input still shows
			-- exactly what you typed, but searches accents as equivalent vowels.
			local filter = ctx.filter:clone()
			filter.search = accent_insensitive_pattern(filter.search)
			local accent_ctx = setmetatable({ filter = filter }, { __index = ctx })
			return grep_source.grep(opts, accent_ctx)
		end,
	})
end

return {
	"folke/snacks.nvim",
	keys = {
		{
			"<leader>sg",
			live_grep_accent_insensitive,
			desc = "Grep accent-insensitive (Root Dir)",
		},
	},
	opts = {
		dashboard = {
			enabled = false, -- Disable startup menu
		},
		scroll = {
			enabled = false, -- Disable scrolling animations
		},
		words = {
			enabled = false, -- Disable highlighting references/word under cursor
		},
	},
}
