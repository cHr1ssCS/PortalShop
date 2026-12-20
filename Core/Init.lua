local ADDON, ns = ...

local PortalShop = LibStub("AceAddon-3.0"):NewAddon(ADDON, "AceEvent-3.0", "AceTimer-3.0")

ns.addon = PortalShop
ns.NAME = ADDON
ns.L = LibStub("AceLocale-3.0"):GetLocale(ADDON)
ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\"
ns.RUNE_ITEM = 17032
ns.LIMINAL_SCROLL = 213548
ns.TELEPORT_RUNE = 17031
ns.TRADE_SLOTS = 6
ns.FOREVER = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT

ns.CHANGED = "PORTALSHOP_CHANGED"
ns.PORTALS_CHANGED = "PORTALSHOP_PORTALS_CHANGED"
ns.PORTAL_OPENED = "PORTALSHOP_PORTAL_OPENED"
ns.OPEN_CHANGED = "PORTALSHOP_OPEN_CHANGED"
ns.INPUT = "PORTALSHOP_INPUT"
ns.SETTINGS_CHANGED = "PORTALSHOP_SETTINGS_CHANGED"
ns.LAYER_CHANGED = "PORTALSHOP_LAYER_CHANGED"
ns.SOLD = "PORTALSHOP_SOLD"
ns.RETURNED = "PORTALSHOP_RETURNED"
ns.CAUGHT = "PORTALSHOP_CAUGHT"
ns.SYNC_CHANNEL = "PortalShopSync"

function PortalShop:OnInitialize()
  ns.db = ns.Database.Open()
end

function PortalShop:OnEnable()
  local own = ns.UnitFullName("player")
  ns.playerKey = own and ns.Key(own) or ""
  ns.playerName = own or ""
  local version = ns.IsDevBuild() and ns.L["development build"] or ns.AddonVersion()
  ns.Print(string.format(ns.L["%s loaded. Type /pshop to open the window."], version))
end
