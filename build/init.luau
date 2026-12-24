local fs = require("@lune/fs")
local process = require("@lune/process")
local BuildCodegen = require("modules/BuildCodegen")

local FilePath = "dist/main.lua"
local TempFile = "dist/temp.lua"
local Header = fs.readFile("build/header.luau")

local function minify(text)
	fs.writeFile(TempFile, text)
	local result = process.spawn("darklua", { "process", TempFile, TempFile, "--config", "build/darklua.json" })
	if not result.ok then
		if fs.isFile(TempFile) then
			fs.removeFile(TempFile)
		end
		error("darklua failed: " .. tostring(result.stderr))
	end
	local value = fs.readFile(TempFile)
	fs.removeFile(TempFile)
	return value
end

local Module = fs.readFile("dist/main.rbxm")
local ModelCodegen = BuildCodegen(Module, false)

fs.writeFile(FilePath, Header .. "\n" .. minify(ModelCodegen))
