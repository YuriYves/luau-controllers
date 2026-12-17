--!strict
--!optimize 2

--[[
	Controllers, v1.2.1
	Authors: Yuri, RuanZaum
]]

--//===---------------------------------===//
--// Tables
--//===---------------------------------===//

const CONTROLLERS	: hash<string, auto>				= {}
const MODULES		: hash<string, ModuleScript>		= {}
const LOADING		: hash<Instance | string, auto>		= {}
const RESERVED		: hash<Instance, auto>				= {}
const METHODS		: hash<string, array<array<auto>>>	= {}

--//===---------------------------------===//
--// Class
--//===---------------------------------===//

const Controllers	= {}

--//===---------------------------------===//
--// Private
--//===---------------------------------===//

const function GETPATHS(Child: Instance): (array<string>, size_t)
	local Path: string			= Child.Name
	const Paths: array<string>	= { Path }

	local Size: size_t			= 1
	local Base: Instance		= Child.Parent :: Instance

	while const Parent: Instance = Base.Parent :: auto do
		Path, Size	= Base.Name .. '/' .. Path, Size + 1
		Paths[Size]	= Path
		Base		= Parent
	end

	return Paths, Size
end

const function BUILD(Module: ModuleScript, Paths: array<string>): auto
	LOADING[Module]			= nil

	const Success: boolean, Result: auto = pcall(require, Module)
	const Loaded: boolean	= Success and type(Result) == 'table'
	local Controller: auto	= Result

	if const Reserve: auto = RESERVED[Module] then
		RESERVED[Module]	= nil
		if Loaded then
			for Key: auto, Value: auto in Result do Reserve[Key] = Value end
			Controller	= Reserve
		end
	end

	for _, Path: string in Paths do
		if CONTROLLERS[Path] == nil then
			MODULES[Path]	= nil
			if Loaded then CONTROLLERS[Path] = Controller end
		end
	end

	if Loaded then
		for Key: string, Method: auto in Result do
			if type(Method) == 'function' then
				if const M: array<array<auto>> = METHODS[Key] then
					const F: array<auto>	= M[1]
					const Size: size_t		= #F + 1
					F[Size], M[2][Size]		= Method, Controller
				else
					METHODS[Key] = { { Method }, { Controller } }
				end
			end
		end

		return Controller
	end

	warn('[FAILED]:', Paths[#Paths], '-', if Success then 'returned ' .. typeof(Result) else Result)

	return
end

const function MISS(Name: string, Get: auto): auto
	const Path: string	= LOADING[Name] or string.gsub(Name, '^@[^/]+', LOADING)

	if Path == Name then
		warn((if CONTROLLERS[Name] == false then '[AMBIGUOUS]: ' else '[NOT FOUND]: ') .. Name)
		return
	end

	const Controller: auto	= Get(Controllers, Path)
	CONTROLLERS[Name]		= CONTROLLERS[Path]
	return Controller
end

const function FIND(Name: string): auto
	if const Module: ModuleScript = MODULES[Name] then
		if const Paths: array<string> = LOADING[Module] then return BUILD(Module, Paths) end
		warn('[CYCLE]: ' .. Name)
		return
	end
	return MISS(Name, Controllers.GetController)
end

--//===---------------------------------===//
--// Public
--//===---------------------------------===//

-- Maps each name to a full path, used as '@Alias' or '@Alias/Path'. Resolved on first use.
function Controllers.alias(Aliases: hash<string, string>): ()
	for Name: string, Path: string in Aliases do
		const Alias: string	= '@' .. Name
		if LOADING[Alias] then warn('[DUPLICATE]: ' .. Alias) else LOADING[Alias] = Path end
	end
end

-- Loads every ModuleScript in the array as an controller.
function Controllers.new(Children: array<Instance>): ()
	const Queue: array<ModuleScript>	= {}
	local Count: size_t					= 0
	
	for _, Child: Instance in Children do
		if Child:IsA('ModuleScript') then
			const Paths: array<string>,
				Size: size_t		= GETPATHS(Child)
			const Full: string		= Paths[Size]

			if MODULES[Full] or CONTROLLERS[Full] ~= nil then
				warn('[DUPLICATE]: ' .. Full)
			else
				Count	+= 1
				Queue[Count]	= Child
				LOADING[Child], MODULES[Full]	= Paths, Child

				for i: size_t = 1, Size - 1 do
					const Path: string	= Paths[i]
					if MODULES[Path] or CONTROLLERS[Path] ~= nil then
						MODULES[Path], CONTROLLERS[Path] = nil, false
					else
						MODULES[Path] = Child
					end
				end
			end
		end
	end

	for i: size_t = 1, Count do
		const Child: ModuleScript	= Queue[i]
		if const Paths: array<string> = LOADING[Child] then
			BUILD(Child, Paths)
		end
	end
end

-- Returns a controller by name, path or alias.
function Controllers:GetController(Name: string): auto
	return CONTROLLERS[Name] or FIND(Name)
end

-- Returns a controller by name, path or alias. If not loaded yet, returns a reference that becomes the controller once it loads.
function Controllers:Use(Name: string): auto
	if const Controller: auto = CONTROLLERS[Name] then return Controller end
	if const Module: ModuleScript = MODULES[Name] then
		const Reserve: auto	= RESERVED[Module] or {}
		RESERVED[Module]	= Reserve
		return Reserve
	end
	return MISS(Name, Controllers.Use)
end

-- Calls the given method on every controller that has it.
function Controllers:CallMethod(MethodName: string, ...: auto): ()
	if const M: array<array<auto>> = METHODS[MethodName] then
		const F: array<auto>, O: array<auto> = M[1], M[2]
		for i: size_t = 1, #F do F[i](O[i], ...) end
	end
end

-- Calls the given function on every controller that has it.
function Controllers:CallFunction(MethodName: string, ...: auto): ()
	if const M: array<array<auto>> = METHODS[MethodName] then
		const F: array<auto> = M[1]
		for i: size_t = 1, #F do F[i](...) end
	end
end

-- Calls the given method on every controller that has it. Each call runs inside its own thread.
function Controllers:SpawnMethod(MethodName: string, ...: auto): ()
	if const M: array<array<auto>> = METHODS[MethodName] then
		const F: array<auto>, O: array<auto> = M[1], M[2]
		for i: size_t = 1, #F do task.spawn(F[i], O[i], ...) end
	end
end

-- Calls the given function on every controller that has it. Each call runs inside its own thread.
function Controllers:SpawnFunction(MethodName: string, ...: auto): ()
	if const M: array<array<auto>> = METHODS[MethodName] then
		const F: array<auto> = M[1]
		for i: size_t = 1, #F do task.spawn(F[i], ...) end
	end
end

--//===---------------------------------===//
--// Aliases
--//===---------------------------------===//

type auto		= any
type size_t		= number

type array<T=size_t>			= { T }
type hash<K=string, V=size_t>	= { [K]: V }

--//===---------------------------------===//
--// Return
--//===---------------------------------===//

return Controllers
