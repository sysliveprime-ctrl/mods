-- Same bindings as the VISE entry, with CLI-relative paths.
return require("../scripts/lib/yandaxi_game")({
    dispatch=require("../scripts/lib/yandaxi_dispatch"),
    vehicle=require("../scripts/lib/yandaxi_vehicle"),
    payments=require("../scripts/lib/yandaxi_payments"),
    routes=require("../scripts/lib/yandaxi_routes"),
    passenger=require("../scripts/lib/yandaxi_passenger"),
    models=require("../scripts/lib/yandaxi_models"),
})
