-- MIT License | Copyright (c) 2023 Latte Softworks <latte.to> & Kotera <kotera.7kayoh.net>
-- Optimized safeenv-preserving module loader (no getfenv/setfenv/newproxy)

local roblox = require("@lune/roblox")

local LuaEncode = require("LuaEncode")

local InitScriptTemplate = [[
local ImportGlobals
local ObjectTree = ${ObjectTree}
local ClosureBindings = ${ClosureBindings}

do
    local setmetatable, error, next, table, unpack, RealRequire = setmetatable, error, next, table, unpack, require
    local table_insert = table.insert
    local table_remove = table.remove

    local RefBindings = {}
    local ScriptClosures = {}
    local StoredModuleValues = {}
    local RefMeta = {}

    local function GetChildren(self)
        local data = RefMeta[self]
        if not data then
            error("Expected ':' not '.' calling member function GetChildren", 2)
        end
        local list = data.list
        local out = {}
        for i = 1, #list do
            out[i] = list[i]
        end
        return out
    end

    local function FindFirstChild(self, name)
        local data = RefMeta[self]
        if not data then
            error("Expected ':' not '.' calling member function FindFirstChild", 2)
        end
        if not name then
            error("Argument 1 missing or nil", 2)
        end
        return data.byName[name]
    end

    local function GetFullName(self)
        local data = RefMeta[self]
        if not data then
            error("Expected ':' not '.' calling member function GetFullName", 2)
        end
        local path = data.name
        local ptr = data.parent
        while ptr do
            local pData = RefMeta[ptr]
            path = pData.name .. "." .. path
            ptr = pData.parent
        end
        return "${EnvName}." .. path
    end

    local Methods = {
        GetChildren = GetChildren,
        FindFirstChild = FindFirstChild,
        GetFullName = GetFullName,
    }

    local SharedMT = {
        __index = function(self, index)
            local data = RefMeta[self]
            if index == "ClassName" then
                return data.className
            elseif index == "Name" then
                return data.name
            elseif index == "Parent" then
                return data.parent
            end
            local method = Methods[index]
            if method then
                return method
            end
            local child = data.byName[index]
            if child then
                return child
            end
            error(tostring(index) .. ' is not a valid (virtual) member of ' .. data.className .. ' "' .. data.name .. '"', 2)
        end,
        __tostring = function(self)
            return RefMeta[self].name
        end,
    }

    local function CreateRef(className, name, parent)
        local ref = setmetatable({}, SharedMT)
        local data = {
            className = className,
            name = name,
            parent = parent,
            byName = {},
            list = {},
        }
        RefMeta[ref] = data
        if parent ~= nil then
            local pData = RefMeta[parent]
            pData.byName[name] = ref
            table_insert(pData.list, ref)
        end
        return ref
    end

    local function CreateRefFromObject(object, parent)
        local refId = object[1]
        local className = object[2]
        local props = object[3]
        local children = object[4]

        local name = table_remove(props, 1)
        local ref = CreateRef(className, name, parent)
        RefBindings[refId] = ref

        if children then
            for _, childObject in next, children do
                CreateRefFromObject(childObject, ref)
            end
        end

        return ref
    end

    local RealObjectRoot = {}
    for _, object in next, ObjectTree do
        table_insert(RealObjectRoot, CreateRefFromObject(object))
    end

    for refId, closure in next, ClosureBindings do
        local ref = RefBindings[refId]
        ScriptClosures[ref] = closure
    end

    local function LoadScript(scriptRef)
        local stored = StoredModuleValues[scriptRef]
        if stored then
            return unpack(stored)
        end

        local closure = ScriptClosures[scriptRef]
        if not closure then
            return
        end

        local result = { closure() }
        StoredModuleValues[scriptRef] = result
        return unpack(result)
    end

    local function GlobalRequire(module, ...)
        if RefMeta[module] and ScriptClosures[module] then
            return LoadScript(module)
        end
        return RealRequire(module, ...)
    end

    function ImportGlobals(refId)
        return RefBindings[refId], GlobalRequire
    end

    do
        local mainModule
        for _, ref in next, RealObjectRoot do
            local data = RefMeta[ref]
            if data.className == "ModuleScript" and data.name == "MainModule" then
                mainModule = ref
                break
            end
        end

        if mainModule then
            return LoadScript(mainModule)
        end
    end
end
]]

local function ReplaceString(inputString: string, replacements: {[string]: string}): string
    return string.gsub(inputString, "${([A-Za-z_][A-Za-z0-9_]*)}", replacements)
end

local function BuildCodegen(modelData: string, minifyTables: boolean?, envName: string?): string
    minifyTables = if minifyTables == nil then true else minifyTables
    envName = envName or "VirtualEnv"

    local ModelRoot = roblox.deserializeModel(modelData)

    local ScrapingStartTime = os.clock()

    local ObjectTree = {}
    local ClosureBindings = {}

    local ScrapedInstanceTree = {}
    local RefIds = {}

    local function ScrapeInstanceChildren(instance)
        table.insert(RefIds, instance)

        local ScrapedChildren = {}
        for _, Child in instance:GetChildren() do
            ScrapedChildren[Child] = ScrapeInstanceChildren(Child)
        end

        return ScrapedChildren
    end

    for _, RealInstance in ModelRoot do
        ScrapedInstanceTree[RealInstance] = ScrapeInstanceChildren(RealInstance)
    end

    local function CreateObjectTree(instance, children)
        local RefId = table.find(RefIds, instance)
        local ClassName = instance.ClassName

        local InstanceIsABaseScript = ClassName == "LocalScript" or ClassName == "Script"
        local InstanceIsAScript = InstanceIsABaseScript or ClassName == "ModuleScript"

        local Node = {
            [1] = RefId,
            [2] = ClassName,
        }

        if InstanceIsAScript and not (InstanceIsABaseScript and instance.Disabled) then
            local ScriptSource = instance.Source

            local EndStatement = " end" do
                local SplitSource = string.split(ScriptSource, "\n")
                local LastLine = SplitSource[#SplitSource]

                if LastLine and string.match(LastLine, "%-%-[^%[]") then
                    EndStatement = "\nend"
                end
            end

            ClosureBindings[RefId] = function()
                return "function()local script,require=ImportGlobals(" .. RefId .. ")" .. ScriptSource .. EndStatement
            end
        end

        local Properties = { [1] = instance.Name }
        Node[3] = Properties

        if next(children) then
            local ObjectChildren = {}

            for Child, ChildrenOfChild in children do
                table.insert(ObjectChildren, CreateObjectTree(Child, ChildrenOfChild))
            end

            Node[4] = ObjectChildren
        end

        return Node
    end

    for RealInstance, Children in ScrapedInstanceTree do
        table.insert(ObjectTree, CreateObjectTree(RealInstance, Children))
    end

    local ScrapingEndTime = os.clock()
    print(`Finished scraping object tree! Total build time: {string.format("%.4f", ScrapingEndTime - ScrapingStartTime)} (seconds)`)

    local Prettify = if minifyTables == false then true else false

    local SerializedObjectTree = LuaEncode(ObjectTree, {
        Prettify = Prettify,
        StackLimit = math.huge,
    })

    local SerializedClosureBindings = LuaEncode(ClosureBindings, {
        Prettify = Prettify,
        StackLimit = math.huge,
        FunctionsReturnRaw = true,
    })

    local CodegenOutput = ReplaceString(InitScriptTemplate, {
        ObjectTree = SerializedObjectTree,
        ClosureBindings = SerializedClosureBindings,
        EnvName = envName,
    })

    return CodegenOutput
end

return BuildCodegen
