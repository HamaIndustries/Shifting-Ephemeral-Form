

--- variable for a bit of customisation. try to only change this number in small decimal increments.
local sensitivity = 1


local leadsicklevel = 0
local leadmultbool = 0
local wiggletimer = 0
local leadheld = 0
local leadblocking = 0
local leadtotal = 0
local blockchecktimer = 0
function checkdalead()
    if not player:isLoaded() then return end
    local leadblockcheck = world.getBlocks(player:getPos()-vec(4,4,4),player:getPos()+vec(4,4,4))
    leadblocking = 0
    for checkcounter = 1 , 729 do
        if (leadblockcheck[checkcounter].id:find("dense") and leadblockcheck[checkcounter].id:find("lead_ore")) then
            leadblocking = leadblocking + sensitivity*2.5
        elseif leadblockcheck[checkcounter].id:find("lead_block") then
            leadblocking = leadblocking + sensitivity*1.8
        elseif leadblockcheck[checkcounter].id:find("lead_ore") then
            leadblocking = leadblocking + sensitivity
        elseif leadblockcheck[checkcounter].id:find("lead_brick") then
            leadblocking = leadblocking + sensitivity*0.3
        elseif leadblockcheck[checkcounter].id:find("lead_bar") or leadblockcheck[checkcounter].id:find("lead_gate") then
            leadblocking = leadblocking + sensitivity*0.05
        end
    end
    leadblocking = leadblocking * 2  
end

function events.tick()
    wiggletimer = wiggletimer + 1
    blockchecktimer = blockchecktimer + 1
    if blockchecktimer > 20 then
        blockchecktimer = 0
        checkdalead()
    end
    if player:getHeldItem():getName():find("Lead") then
        leadheld = true
    else
        leadheld = false
    end
    leadtotal = leadblocking
    if leadheld then
        leadtotal = leadtotal + 2*sensitivity
    end




end

function events.render(delta)
    if leadsicklevel > 1 and leadsicklevel < leadtotal then
        leadmultbool = 1
    elseif leadsicklevel > 1 and leadsicklevel > leadtotal then
        leadmultbool = -1
    else
    leadmultbool = 0
    end
    renderer:setOffsetCameraRot((leadsicklevel+(delta*leadmultbool))*math.sin((wiggletimer+delta)*0.03),(leadsicklevel+(delta*leadmultbool))*math.sin((wiggletimer+delta)*0.1))
end
function events.tick()
    if leadsicklevel < leadtotal and (leadsicklevel+1) <= leadtotal then
        leadsicklevel = leadsicklevel + 1
    elseif leadsicklevel > leadtotal and (leadsicklevel+1) >= leadtotal then
        leadsicklevel = leadsicklevel - 1
    else
        leadsicklevel = leadtotal
    end
    if leadtotal > 10 then
        renderer:setPostEffect("blur")
    else
        renderer:setPostEffect()
    end
end



function gimmedatlead()
    return leadsicklevel
end