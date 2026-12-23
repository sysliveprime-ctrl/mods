-- Disposable full HUD test only. Never staged by the installer or live.py.
-- The caller supplies the scenario module because VISE and Luau CLI resolve it differently.
return function(host, scenario, places, dispatch, random, options)
    local testDispatch, testRandom = scenario(options, places, dispatch, random)
    local ledger = {balance=100, payments=0}
    local testHost = table.clone(host)
    testHost.storage = nil
    local native = table.clone(host.native)
    testHost.native = native
    function native.resolve(name)
        if name=="VISE::_ADD_CASH" then return true end
        return host.native.resolve(name)
    end
    function native.call(name, signature, ...)
        if name~="VISE::_ADD_CASH" then
            return host.native.call(name, signature, ...)
        end
        local key, amount = ...
        assert(signature=="u32,i64->i64" and select("#",...)==2)
        assert(key==0x545AA73A or key==0x96F2DE61)
        assert(type(amount)=="number" and amount>=0 and amount%1==0)
        if amount>0 then
            ledger.payments+=1
            ledger.balance+=amount
            host.log("[QA] simulated payment "..amount..", count "..ledger.payments)
        end
        return ledger.balance
    end
    return testHost, testRandom, testDispatch, ledger
end
