--!strict
-- No VISE dependencies. One sampled input and at most one action per tick.
local Phone = {}

export type State = {
    page: "idle" | "closing" | "open",
    deadline: number,
    closed: boolean,
    armed: boolean,
    backHeld: boolean,
    held: boolean,
}

export type Frame = {
    now: number,
    safe: boolean,
    home: boolean, -- native home grid, not the Yandaxi screen
    phoneTask: boolean,
    launch: boolean,
    tracked: boolean?,
    event: "none" | "close" | "back" | "other",
    accept: boolean,
    back: boolean,
    skip: boolean,
    left: boolean,
    right: boolean,
    nested: boolean,
    deviceChanged: boolean,
}

function Phone.new(): State
    return { page = "idle", deadline = 0, closed = false, armed = false, backHeld = false, held = false }
end

function Phone.reset(s: State)
    s.page = "idle"
    s.deadline = 0
    s.closed = false
    s.armed = false
    s.backHeld = false
    s.held = false
end

function Phone.visible(s: State): boolean
    return s.page == "open"
end

function Phone.step(s: State, f: Frame): string?
    if not f.safe then
        Phone.reset(s)
        return nil
    end
    if s.page == "idle" then
        -- An old queue entry must never authorize a new handoff.
        if f.launch and f.home and f.event == "none" and not f.back then
            if f.tracked then
                s.page, s.held = "open", true
                return nil
            end
            s.page = "closing"
            s.deadline = f.now + 3000
            return "requestClose"
        end
        return nil
    end

    if s.page == "closing" then
        if f.now >= s.deadline then
            Phone.reset(s)
            return "timeout"
        end
        if f.event == "other" or f.event == "back" or f.back then
            Phone.reset(s)
            return nil
        end
        -- The action can arrive before the grid and the ped task disappear.
        if f.event == "close" then
            s.closed = true
        end
        if s.closed and not f.home and not f.phoneTask then
            s.page = "open"
            s.deadline = 0
            s.armed = not (f.accept or f.skip or f.left or f.right)
        end
        return nil
    end

    local lost = if s.held then not (f.home and f.tracked) else f.home or f.phoneTask
    if lost or f.event == "other" or f.event == "back" or (f.back and not f.nested and not s.backHeld) then
        Phone.reset(s)
        return nil
    end
    if f.back then
        if not s.backHeld then
            s.armed, s.backHeld = false, true
            return "back"
        end
        return nil
    end
    s.backHeld = false
    if not f.accept and not f.skip and not f.left and not f.right then
        s.armed = true
    elseif f.deviceChanged then
        s.armed = false
    elseif s.armed then
        s.armed = false
        return if f.skip then "skip" elseif f.left then "left" elseif f.right then "right" else "accept"
    end
    return nil
end

-- The confirmation screen always starts on Back. Count only uninterrupted
-- samples from one physical input after a full release and a fresh press.
type Reset = {confirm:boolean, released:boolean, seconds:number, source:string?}

function Phone.newReset(): Reset
    return {confirm=false, released=false, seconds=0}
end

function Phone.resetStep(s: Reset, command:string?, source:string?, safe:boolean, dt:number): string?
    if command=="back" then return "back" end
    if command=="left" or command=="right" then
        s.confirm = command=="right"
    end
    if not safe or dt<0 or dt>0.25 or (command and command~="accept") then
        s.source, s.seconds, s.released = nil, 0, false
    elseif not source then
        s.source, s.seconds, s.released = nil, 0, true
    elseif s.released and command=="accept" then
        if not s.confirm then return "back" end
        s.released, s.source = false, source
    elseif s.source~=source then
        s.source, s.seconds, s.released = nil, 0, false
    else
        s.seconds += dt
        if s.seconds>=3-1e-6 then
            s.source, s.seconds = nil, 0
            return "reset"
        end
    end
    return nil
end

return Phone
