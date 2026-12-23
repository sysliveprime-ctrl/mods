-- I-04, offline only. Ride owns the rolling average. Pass its value at offer time.
local Economy = require("./economy")
local Reputation = {}

function Reputation.quote(rating: number?, passengerKm: number, tariff: number, boarding: number?)
    assert(rating == nil or (rating >= 1 and rating <= 5), "expected Ride.rating")
    assert(passengerKm >= 0 and passengerKm <= 5, "outside SIM-01 passenger distance")
    assert(tariff == 1 or tariff == 1.2, "unknown tariff")
    assert(boarding == nil or boarding == 16 or boarding == 5, "unknown SIM-01 boarding fee")

    local multiplier = Economy.rating(rating)
    return table.freeze({
        rating = rating,
        multiplier = multiplier,
        base = Economy.pay(boarding or 16, passengerKm, tariff, multiplier, 0),
    })
end

-- A realized tip in whole dollars, including SIM-01's hypothetical urgent bonus.
function Reputation.total(quote, tip: number): number
    assert(tip >= 0 and tip <= 100 and tip % 1 == 0, "invalid SIM-01 tip")
    return quote.base + tip
end

return Reputation
