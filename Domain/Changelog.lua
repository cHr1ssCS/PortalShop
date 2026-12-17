local _, ns = ...

ns.Changelog = {
  {
    version = "Unreleased",
    items = {
      { title = "Selling outside cities", text = "In a town like Gadgetzan or the Crossroads or at a raid entrance, ads and whispers name the spot you stand in instead of its zone. A request like \"port from Gadgetzan to UC\" counts as yours while you stand there, instead of being turned away." },
      { title = "Outside a city, ads go to General when none of your picked channels is around", text = "If you turned General off yourself, it stays off." },
      { title = "Someone who joins from elsewhere in your zone, out of sight, is asked to come over to you and stays in the group", text = "The new \"Come to me\" whisper is under Problems on the Whispers page." },
    },
  },
  {
    version = "4.10.0",
    items = {
      { title = "Portal timer", text = "An open portal counts down on its city button in the shop window, so you see at a glance how long it stays open. After a /reload the time comes from the spell cooldown." },
      { title = "Russian", text = "The whispers read more naturally, thanks to a native speaker's proofreading. \"порт к коровам\" now counts as a request for Thunder Bluff." },
    },
  },
  {
    version = "4.9.0",
    items = {
      { title = "Russian", text = "PortalShop reads portal requests written in Russian, with the usual city names, slang and case forms like \"порт в шторм\" or \"из айрона в дарнас кто кинет\". Customers who write in Russian get Russian whispers, while your own whisper texts stay as they are. Cyrillic names and text show in a font that has the letters." },
      { title = "The PortalShop window can be made smaller or larger", text = "Drag the dots in its bottom left corner, from 60% to 150%. A double-click brings back the normal size." },
    },
  },
  {
    version = "4.8.0",
    items = {
      { title = "New look for the PortalShop window, now a bit wider", text = "Cut corners, the next portal inside a glowing ring with a slowly turning halo that sweeps round while you cast, a pulsing dot while the shop is open, a button per city that shows who waits, a second line under each customer with their visit, and today, gold per hour and the next ad at the bottom." },
      { title = "Options, Earnings, the setup and What's new get the same look", text = "Sharp edges, cut corners and clearer headings." },
      { title = "The options window is bigger, so Earnings has taller charts, wider blue bars and room for more sales", text = "A long sale list shows a scroll bar, and the best day in the footer no longer runs under Done." },
      { title = "Sales, returning regulars and players who take a portal without paying float up over the window like combat text", text = "Turn it off under Window on the Shop page." },
      { title = "PortalShop now remembers your customers", text = "Point at someone in the window to see how often they came, what they paid and tipped, and if they ever left before paying. From the third portal on they count as a regular and get a blue dot." },
      { title = "Closing the shop shows a receipt for that shift", text = "Portals per city, pickups, food and water, total, tips, gold per hour, new and returning customers and who tipped most. Turn it off under Window on the Shop page, or bring it back with /ps receipt. Every shift is saved, even over a reload: on the Earnings page the sales of a day are split by shift, each with a Receipt button, and Day receipt adds up the whole day." },
      { title = "The Earnings page shows who bought each portal, and how many came from regulars", text = "" },
      { title = "After an update the What's new window shows the changelog once", text = "The versions on the left, the changes of the picked one on the right, the new ones marked. /ps new brings it back." },
    },
  },
  {
    version = "4.7.2",
    items = {
      { title = "The PortalShop window no longer stays in front of everything", text = "Bags, the trade window and other windows opened after it go in front, and clicking it brings it back." },
    },
  },
  {
    version = "4.7.1",
    items = {
      { title = "The hidden PortalShopSync channel no longer takes /1 and pushes General and Trade back", text = "It now joins after your other channels." },
    },
  },
  {
    version = "4.7.0",
    items = {
      { title = "Other PortalShop mages no longer hold you back", text = "Every mage answers a chat request at once, and the fastest gets the customer. Before, one mage was picked for each customer and the rest waited, so some mages lost almost every customer." },
      { title = "New switch on the Shop page under Mage network", text = "Share blocks with other PortalShop mages. It's on and should stay on. Off, reports from other mages count for nothing for you and your own catches aren't passed on. The Blocked players page says so while it's off." },
      { title = "Every whisper can be turned off now, \"Paid, no city yet\" and the offers included", text = "The ones customers rely on say so next to the switch. With the offer whisper off, unsure asks from chat are only listed." },
      { title = "Requests for lockpicking, lockboxes, enchants or a rogue are skipped", text = "" },
      { title = "New Chat page", text = "Add your own words, one per line, like \"water\". Chat and new whispers with one of them are skipped, and the log says which word did it. Customers you already have are never skipped for it." },
    },
  },
  {
    version = "4.6.0",
    items = {
      { title = "Chat reading rebuilt", text = "\"port?\", \"lf mage uc\", \"wtb uc\", \"mage tb\", \"how much is a port\", \"ud port\" and typos like \"prot uc\" get picked up now. Ads, group searches and small talk are skipped better." },
      { title = "Clear requests get invited right away, Trade included", text = "Unclear ones like \"port\" get an offer first. On by default, unless you had chat offers turned off." },
      { title = "With several PortalShop mages in one city, one of them takes each customer right away and the rest hold back", text = "No more losing customers to mages without the addon." },
      { title = "\"invv\" and other inv typos work, and a \"ty\" after \"where to?\" isn't asked again", text = "" },
      { title = "The mage network knows about layers and factions now", text = "Reports reach other layers, and Horde and Alliance no longer message each other." },
      { title = "No more \"No player named ... is currently playing\" spam from the network", text = "" },
    },
  },
  {
    version = "4.5.0",
    items = {
      { title = "Players another PortalShop mage caught taking a portal without paying are now blocked for you too, if you trust that mage", text = "They get no answer and no invite, and if they're already in your group without paying they're removed. Someone only reported for a scam needs reports from two mages you trust." },
      { title = "A mage you trust is in your guild, or you saw their shop open on three different days", text = "Reports from mages you don't trust yet still make the player pay before the invite." },
      { title = "Unblock a player the network blocked and they're free for you", text = "Every mage who reported them gets a strike, and after two strikes in 30 days their reports stop counting for you. Reports run out after 30 days, and reports from someone the game shows as another class don't count." },
      { title = "Someone you caught can still pay up", text = "When they trade you your price they're unblocked and your report is taken back from all other mages. Less than your price counts as earnings and keeps the block. Only the mage they didn't pay can lift it." },
      { title = "Blocked players who whisper you or ask you for a portal get one whisper a day", text = "What they owe, or why they're blocked and until when. They get a thank you when they pay. Change or turn these off on the Whispers page under Blocked players." },
      { title = "PortalShop now stays in its hidden channel while you're online, even with the shop closed", text = "After login it asks up to three other mages for the reports they have, then once an hour for new ones, so you also get reports from mages who aren't online right now. A passed on report only blocks if you trust both the mage who made it and the one who passed it on." },
      { title = "The Blocked players page now has three lists", text = "Your own blocks, players the network blocked, and players who only pay first. The top shows how many PortalShop mages you saw this month and how many of them you trust." },
      { title = "The Other mages switches on the Shop page are gone", text = "All of this is always on." },
    },
  },
  {
    version = "4.4.0",
    items = {
      { title = "New setup for a fresh install", text = "It walks you through your price or tips only, your portal key, food and water, pickups and your mark, one step at a time, and opens the shop at the end. Run it again with /ps setup or Run setup at the bottom of the Shop page." },
      { title = "New Reset settings at the bottom of the Shop page (shift-click), also /ps reset yes", text = "Prices, switches, whispers, ads and your key go back to the start. Earnings, block list, log and window spots stay. Uninstalling an addon keeps its settings, so this is the way to start clean." },
    },
  },
}
