-- OPTIONS

---  Bone(s) on your model you want for sending or receiving mimic signals.
--- To provide reference points dynamically, use the reference-setting functions
--- like `setReference`.
--- @type ModelPart
local receiverBone = models.avatar.root.Head.Signal

--- @type ModelPart
local senderBone = receiverBone

--- Number of ticks between receiver reference position updates
local updateRate = 2

--- Whether this model is a mimic or not.
--- pretty please only set this to true if you are an actual mimic trust me it'll be a lot more fun this way
--- @type boolean
local isMimic = false

--- @type Vector3
local signalColor = vec(1, 1, 1)

--- bonus:
--- =====> TLDR: use setReceptionCallback("default") in your init script for a cute effect.
--- 
--- You can use `setReceptionCallback(callback)` to perform an action
--- when you get the signal particle. The `callback` function is passed
--- the sending player as an argument.

--------------------------- CAREFUL BEARS BELOW -----------------------------------------

-- ʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔʕ•ᴥ•ʔ

local RECEPTION_KEY = "ephemeralform_signalhit"

--------------------------- CAREFUL CONSTANTS ABOVE -------------------------------------

local timedEvents = {}

local function timeout(time, callback)
    return table.insert(timedEvents, {
        time = time,
        callback = callback
    })
end

local function removeElement(tbl, el)
    local ix = nil
    for i, v in pairs(tbl) do
        if v == el then
            ix = i 
            break
            end
    end
    if ix ~= nil then
        tbl[ix] = nil
    end
    return tbl
end

-----------------------------------------------------------------------------------------

local receptionCallback = nil

local function defaultSender()
    return senderBone:partToWorldMatrix():apply()
end

local function defaultReceiver()
    return receiverBone:partToWorldMatrix():apply()
end

--- @type function
local receiver = defaultReceiver
--- @type function
local sender = defaultSender

--- Sets receiver function, leaving sender untouched.
--- Note that returning `nil` can be used to pause receiving signals,
---   for example if someone is attempting to find you.
---   Mimics have a hard time hiding their horns,
---   so they should do this sparingly if at all.
--- @param receiverFunc function
local function setReceiver(receiverFunc)
    receiver = receiverFunc
end

--- Sets sender function, leaving receiver untouched.
--- @param senderFunc function
local function setSender(senderFunc)
    sender = senderFunc
end

local receptions = {}

local function nextReception(name, ix)
    local rec = receptions[name]
    if rec ~= ix then
        receptions[name] = ix
        return true
    end
    return false
end

--- Sets reference point function for transmission.
--- if sender is unspecified, sets both to first argument.
--- @param receiverFunc function
--- @param senderFunc function | nil
local function setReference(receiverFunc, senderFunc)
    setReceiver(receiverFunc)
    if senderFunc then
        setSender(senderFunc)
    else
        setSender(receiverFunc)
    end
end

function events.entity_init()
    avatar:store("has_no_soul", isMimic)
end

function events.world_tick()
    if host:isHost() and isMimic then
        for uuid, vars in pairs(world.avatarVars()) do
            ---@type string
            local message = vars["far_message"]
            if message then
                local send = true
                if #message > 1 and message:sub(1,1) == "!" then
                    message = message:sub(2)
                    send = true
                end
                for name, other in pairs(world:getPlayers()) do
                    if other:getUUID() == uuid and other:isLoaded() then
                        send = true
                    end
                end
                if send then
                    host:setActionbar(message, false)
                    printJson(toJson({text = message, color = "#881111"}))
                    sounds:playSound("nomansland:item.ritual_pick.glint", player:getPos(), 0.3, 0.2)
                end
            end
        end
    end
end

function events.tick()
    if math.floor(world.getTime()) % updateRate == 0 then
        avatar:store("semaphore_point", receiver())
    end

    local pkey = RECEPTION_KEY.."_"..player:getName()
    if receptionCallback ~= nil then
        for name, other in pairs(world:getPlayers()) do
            if other:isLoaded() and other:hasAvatar() and nextReception(name, other:getVariable(pkey)) then
                receptionCallback(other)
            end
        end
    end

    for i, event in pairs(timedEvents) do
        event.time = event.time - 1
        if event.time <= 0 then
            event.callback()
            timedEvents[i] = nil
        end
    end
end

local function fire(pos, time)
    particles:newParticle("wayfarer:signal_wave{destination:{type:'block', pos:[" .. pos.x .. "," .. pos.y .. "," .. pos.z .. "]},arrival_in_ticks:" .. time ..", "..
    "color: ["..signalColor.x..","..signalColor.y..","..signalColor.z.."]"
    .."}", sender())
end

-- function takes ref and optionally entity and whether its a mimic
---comment
---@param func fun(ref: Vector3, other: Player, otherIsMimic: boolean): boolean      Function to apply to all valid receivers.
---@param mimicsOnly boolean                                                         Whether to filter for mimics exclusively.
local function applyReceivers(func, mimicsOnly)
    if not player:isLoaded() then return end
    --- @type Vector3
    local origin  = sender()
    if origin == nil then return end
    for name, other in pairs(world:getPlayers()) do
        if other:isLoaded() and other:hasAvatar() and name ~= player:getName() then
            local ref = other:getVariable("semaphore_point")
            if ref ~= nil and (not mimicsOnly or other:getVariable("has_no_soul")) then
                func(ref, other, other:getVariable("has_no_soul"))
            end
        end
    end
end

--- @param origin Vector3
local function semaphoreInternal(origin)
    ---@param ref Vector3
    ---@param other Player
    return function(ref, other)
        local time = math.floor((ref - origin):length() /40 * 20) -- done for trying slight adjustments don't @ me
        fire(ref, time)
        timeout(time, function() 
            -- fire callback at the given time. doesn't play nice if they're too close together.
            -- will fix if its an issue
            local key = RECEPTION_KEY.."_"..other:getName()
            local ix = player:getVariable(key)
            if ix == nil then
                ix = 1
            else
                ix = ix + 1
            end
            avatar:store(key, ix)
        end)
    end
end

--- Sends a signal to all receivers.
--- @param mimicsOnly boolean | nil Declares if the signal is sent to mimics only.
local function semaphore(mimicsOnly)
    if not player:isLoaded() then return end
    --- @type Vector3
    local origin  = sender()
    if origin == nil then return end
    applyReceivers(semaphoreInternal(origin), mimicsOnly)
end

local function defaultReceptionCallback(other) 
    local pos = player:getVariable("semaphore_point")
    if pos == nil then return end
    particles:newParticle("create:wifi", pos)
end

local function setReceptionCallback(callback)
    if callback == "default" then
        receptionCallback = defaultReceptionCallback
    else
        receptionCallback = callback
    end
end

return {
    setReference = setReference,
    setReceiver = setReceiver,
    setSender = setSender,
    semaphore = semaphore,
    setReceptionCallback = setReceptionCallback,
    getReceiverPos = receiver,
    applyReceivers = applyReceivers
}
