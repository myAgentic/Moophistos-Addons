-- Materials that vendors always have: item:copper for one. From AzerothCore's public database (GNU GPL v2).

local _, TP = ...

local goods = "159:5 1179:25 2320:10 2321:100 2324:25 2325:1000 2604:50 2605:100 2665:20 2678:2 2880:100 3371:4 3372:40 3466:2000 3857:500 4289:50 " ..
  "4291:500 4340:350 4341:500 4342:2500 4399:200 4400:2000 4470:38 6217:124 6260:50 6261:1000 8343:2000 8925:500 10290:2500 10647:2000 " ..
  "10648:125 11291:4500 12037:350 14341:5000 17030:2000 18256:4000 18567:150000 20815:800 20824:25000 30817:5 35794:8000 38426:30000 39354:15 " ..
  "39501:1250 39502:5000 39505:750 39684:9000 40411:10000 40533:50000 44499:30000000 44501:10000000 44835:2 44853:5 46888:2000 "

local list

-- what a vendor wants for one, or nil when no vendor has it
function TP.AtVendors(id)
  if not list then
    list = {}

    for item, copper in string.gmatch(goods, "(%d+):(%d+)") do
      list[tonumber(item)] = tonumber(copper)
    end
  end

  return list[id]
end
