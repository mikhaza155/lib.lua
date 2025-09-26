-- lib.lua
-- Exemplo de library para Roblox, pensada para ser carregada via loadstring/raw.
-- Retorna uma tabela com funções úteis e um método :Init() para inicializar.

local Lib = {}
Lib.__version = "1.0.0"
Lib.__name = "MinhaLib"

-- Config (padrões)
Lib.Config = {
    Debug = true,
    HeartbeatInterval = 1/60,
}

-- Utils
local function shallowCopy(t)
    local out = {}
    for k,v in pairs(t) do out[k] = v end
    return out
end

local function deepCopy(orig)
    local lookup = {}
    local function _copy(o)
        if type(o) ~= "table" then return o end
        if lookup[o] then return lookup[o] end
        local t = {}
        lookup[o] = t
        for k,v in pairs(o) do t[_copy(k)] = _copy(v) end
        return t
    end
    return _copy(orig)
end

local function debounce(func, wait)
    wait = wait or 0.1
    local last = 0
    return function(...)
        local now = tick()
        if now - last >= wait then
            last = now
            return func(...)
        end
    end
end

local function throttle(func, wait)
    wait = wait or 0.1
    local running = false
    return function(...)
        if running then return end
        running = true
        spawn(function()
            func(...)
            wait(wait)
            running = false
        end)
    end
end

-- Simple EventEmitter
local Event = {}
Event.__index = Event
function Event.new()
    return setmetatable({listeners = {}}, Event)
end
function Event:Connect(fn)
    assert(type(fn) == "function", "Connect expects a function")
    table.insert(self.listeners, fn)
    local idx = #self.listeners
    return {
        Disconnect = function()
            self.listeners[idx] = nil
        end
    }
end
function Event:Fire(...)
    for _,fn in pairs(self.listeners) do
        if type(fn) == "function" then
            local ok, err = pcall(fn, ...)
            if not ok then
                warn(("Event callback error: %s"):format(tostring(err)))
            end
        end
    end
end

-- Internal state
Lib._events = {}
Lib._running = false

function Lib:GetVersion() return self.__version end
function Lib:IsRunning() return self._running end

function Lib:CreateEvent(name)
    assert(type(name) == "string", "Event name must be a string")
    if self._events[name] then return self._events[name] end
    self._events[name] = Event.new()
    return self._events[name]
end

-- Logging
function Lib:Log(...)
    if self.Config.Debug then
        print(("[%s][%s]"):format(self.__name, self.__version), ...)
    end
end
function Lib:Warn(...) warn(("[%s][%s]"):format(self.__name, self.__version), ...) end
function Lib:Error(...) error(("[%s][%s]] "):format(self.__name, self.__version) .. table.concat({...}, " ")) end

-- Example helper: simple animation tween wrapper (uses TweenService if available)
function Lib:Tween(instance, props, opts)
    local TweenService = game:GetService("TweenService")
    local info = TweenInfo.new(opts.Time or 0.5, opts.EasingStyle or Enum.EasingStyle.Quad, opts.EasingDirection or Enum.EasingDirection.Out)
    local tween = TweenService:Create(instance, info, props)
    if opts and opts.Completed then tween.Completed:Connect(opts.Completed) end
    tween:Play()
    return tween
end

-- Init/Destroys
function Lib:Init(config)
    if self._running then return end
    if type(config) == "table" then
        for k,v in pairs(config) do self.Config[k] = v end
    end
    self._running = true
    self:Log("Initialized")
    -- exemplo: criar evento padrão
    self:CreateEvent("Ready")
    -- heartbeat exemplo:
    spawn(function()
        while self._running do
            wait(self.Config.HeartbeatInterval)
            local ev = self._events["Heartbeat"]
            if ev then ev:Fire(tick()) end
        end
    end)
end

function Lib:Destroy()
    if not self._running then return end
    self._running = false
    self._events = {}
    self:Log("Destroyed")
end

-- Expose utils
Lib.Utils = {
    shallowCopy = shallowCopy,
    deepCopy = deepCopy,
    debounce = debounce,
    throttle = throttle,
}

-- Shortcuts
Lib.newEvent = function(self, name) return self:CreateEvent(name) end

return Lib
