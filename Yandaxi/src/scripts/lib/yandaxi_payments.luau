-- Ride alone decides when to attempt a credit.
local BANK, WALLET, LIMIT = 0x545AA73A, 0x96F2DE61, 999999999

return function(world, native)
    local call, bucket = native.call, nil
    local function balance(key)
        return call("VISE::_ADD_CASH", "u32,i64->i64", key, 0)
    end

    local function fits(funds, amount)
        return type(funds)=="number" and funds>=0 and type(amount)=="number"
            and amount>=0 and amount%1==0 and funds+amount<=LIMIT
    end

    -- VISE 0.9.5 reads an empty bank as $0 but can only create cash in
    -- the wallet. The bank may empty during the ride. Switch before a
    -- write only, never on a failed acknowledgement or its verification.
    local function availableFunds(preparing)
        local funds = balance(bucket)
        if bucket == BANK and (funds == 0 or (preparing and funds == -1)) then
            bucket = WALLET
            return balance(bucket)
        end
        return funds
    end

    -- Check the final quote including room for the tip.
    function world.capacity(amount)
        if not bucket then return false end
        local ok, funds = pcall(availableFunds,false)
        return ok and fits(funds,amount)
    end

    function world.credit(amount)
        local readable,before = pcall(availableFunds,false)
        -- Only this path proves that no nonzero credit was attempted.
        if not readable or not fits(before,amount) then return "unknown","rejected" end
        local after = call("VISE::_ADD_CASH", "u32,i64->i64", bucket, amount)
        if after == before + amount and balance(bucket) == after then
            return if bucket == BANK then "bank" else "wallet"
        end
        return "unknown"
    end

    local function prepare(amount)
        if not native.resolve("VISE::_ADD_CASH") then return "money" end
        bucket = BANK
        if not fits(availableFunds(true),amount) then return "money" end
        return nil
    end

    return {prepare=prepare, release=function() bucket=nil end}
end
