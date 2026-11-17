local _, ns = ...

local Shop = ns.Shop

local FIGURES = { gold = 96500, count = 23, rate = 31200, adIn = 46 }
local NOTICE_SECONDS = 3600

local CAST = {
  { name = "Mira Dawnfield", status = "paid", share = 1 },
  { name = "Torek Ashmane", status = "paid", share = 1.25 },
  { name = "Bexa Quill", status = "joined", share = 0.5 },
  { name = "Odran Vale", status = "joined", share = 0 },
  { name = "Sefi Marrow", status = "invited", share = 0 },
  { name = "Lun Faroe", status = "lead", share = 0, offered = true, other = true },
}

local function clear()
  for i = #Shop.queue, 1, -1 do
    if Shop.queue[i].demo then Shop.Drop(Shop.queue[i]) end
  end
  Shop.demo = nil
  Shop.SetNotice(nil)
end

local function stage()
  local first = Shop.offered[1]
  local second = Shop.offered[2] or first
  Shop.demo = FIGURES
  for _, role in ipairs(CAST) do
    local customer = Shop.Add(role.name, "demo")
    customer.demo = true
    customer.dest = (role.other and second or first).key
    customer.paid = math.floor(ns.db.price * role.share)
    customer.offered = role.offered
    Shop.SetStatus(customer, role.status)
  end
  Shop.SetNotice("Bexa Quill offers " .. ns.Coins(ns.db.price / 2) .. " - " .. ns.Coins(ns.db.price / 2) .. " short.",
    "bad", NOTICE_SECONDS)
end

function Shop.ToggleDemo()
  if Shop.demo then
    clear()
    ns.Print("Demo off.")
  elseif #Shop.offered == 0 then
    ns.Print("The demo needs a character that knows a portal spell.")
  else
    stage()
    ns.Print("Demo on. Nothing is sent and the button casts nothing. /ps demo again to end it.")
  end
  ns.Changed()
end
