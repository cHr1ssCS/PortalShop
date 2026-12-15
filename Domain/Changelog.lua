local _, ns = ...

ns.Changelog = {
  {
    version = "Unreleased",
    items = {
      "New look for the PortalShop window, now a bit wider: cut corners, the next portal inside a ring that fills while you cast it, a button per city that shows who waits, a second line under each customer with their visit, and today, gold per hour and the next ad at the bottom.",
      "Options, Earnings, the setup and What's new get the same look: sharp edges, cut corners, clearer headings and framed switches.",
      "The options window is bigger, so Earnings has taller charts, wider bars and room for more sales. A long sale list shows a scroll bar, and the best day in the footer no longer runs under Done.",
      "Sales, returning regulars and players who take a portal without paying float up over the window like combat text. Turn it off under Window on the Shop page.",
      "PortalShop now remembers your customers. Point at someone in the window to see how often they came, what they paid and tipped, and if they ever left before paying. From the third portal on they count as a regular and get a blue dot.",
      "Closing the shop shows a receipt for that shift: portals per city, pickups, food and water, total, tips, gold per hour, new and returning customers and who tipped most. Turn it off under Window on the Shop page, or bring it back with /ps receipt.",
      "The Earnings page shows who bought each portal, and how many came from regulars.",
      "After an update the What's new window shows the changelog once, newest version first and the new ones marked. /ps new brings it back.",
    },
  },
  {
    version = "4.7.2",
    items = {
      "The PortalShop window no longer stays in front of everything. Bags, the trade window and other windows opened after it go in front, and clicking it brings it back.",
    },
  },
  {
    version = "4.7.1",
    items = {
      "The hidden PortalShopSync channel no longer takes /1 and pushes General and Trade back. It now joins after your other channels.",
    },
  },
  {
    version = "4.7.0",
    items = {
      "Other PortalShop mages no longer hold you back. Every mage answers a chat request at once, and the fastest gets the customer. Before, one mage was picked for each customer and the rest waited, so some mages lost almost every customer.",
      "New switch on the Shop page under Mage network: Share blocks with other PortalShop mages. It's on and should stay on. Off, reports from other mages count for nothing for you and your own catches aren't passed on. The Blocked players page says so while it's off.",
      "Every whisper can be turned off now, \"Paid, no city yet\" and the offers included. The ones customers rely on say so next to the switch. With the offer whisper off, unsure asks from chat are only listed.",
      "Requests for lockpicking, lockboxes, enchants or a rogue are skipped.",
      "New Chat page: add your own words, one per line, like \"water\". Chat and new whispers with one of them are skipped, and the log says which word did it. Customers you already have are never skipped for it.",
    },
  },
  {
    version = "4.6.0",
    items = {
      "Chat reading rebuilt. \"port?\", \"lf mage uc\", \"wtb uc\", \"mage tb\", \"how much is a port\", \"ud port\" and typos like \"prot uc\" get picked up now. Ads, group searches and small talk are skipped better.",
      "Clear requests get invited right away, Trade included. Unclear ones like \"port\" get an offer first. On by default, unless you had chat offers turned off.",
      "With several PortalShop mages in one city, one of them takes each customer right away and the rest hold back. No more losing customers to mages without the addon.",
      "\"invv\" and other inv typos work, and a \"ty\" after \"where to?\" isn't asked again.",
      "The mage network knows about layers and factions now. Reports reach other layers, and Horde and Alliance no longer message each other.",
      "No more \"No player named ... is currently playing\" spam from the network.",
    },
  },
  {
    version = "4.5.0",
    items = {
      "Players another PortalShop mage caught taking a portal without paying are now blocked for you too, if you trust that mage. They get no answer and no invite, and if they're already in your group without paying they're removed. Someone only reported for a scam needs reports from two mages you trust.",
      "A mage you trust is in your guild, or you saw their shop open on three different days. Reports from mages you don't trust yet still make the player pay before the invite.",
      "Unblock a player the network blocked and they're free for you. Every mage who reported them gets a strike, and after two strikes in 30 days their reports stop counting for you. Reports run out after 30 days, and reports from someone the game shows as another class don't count.",
      "Someone you caught can still pay up. When they trade you your price they're unblocked and your report is taken back from all other mages. Less than your price counts as earnings and keeps the block. Only the mage they didn't pay can lift it.",
      "Blocked players who whisper you or ask you for a portal get one whisper a day: what they owe, or why they're blocked and until when. They get a thank you when they pay. Change or turn these off on the Whispers page under Blocked players.",
      "PortalShop now stays in its hidden channel while you're online, even with the shop closed. After login it asks up to three other mages for the reports they have, then once an hour for new ones, so you also get reports from mages who aren't online right now. A passed on report only blocks if you trust both the mage who made it and the one who passed it on.",
      "The Blocked players page now has three lists: your own blocks, players the network blocked, and players who only pay first. The top shows how many PortalShop mages you saw this month and how many of them you trust.",
      "The Other mages switches on the Shop page are gone. All of this is always on.",
    },
  },
  {
    version = "4.4.0",
    items = {
      "New setup for a fresh install. It walks you through your price or tips only, your portal key, food and water, pickups and your mark, one step at a time, and opens the shop at the end. Run it again with /ps setup or Run setup at the bottom of the Shop page.",
      "New Reset settings at the bottom of the Shop page (shift-click), also /ps reset yes. Prices, switches, whispers, ads and your key go back to the start. Earnings, block list, log and window spots stay. Uninstalling an addon keeps its settings, so this is the way to start clean.",
    },
  },
  {
    version = "4.3.0",
    items = {
      "New switch on the Shop page under Customers: Tips only, no prices. Portals, pickups, food and water are free, and whatever people trade you counts as a tip. Whispers and ads say \"free, tips welcome\", and your own ad line fills {price} the same way. Your prices stay saved for when you turn it off.",
      "With tips only, anyone who joins is ready for their portal right away. Someone in another city is picked up first. A tip gets a coin sound and a thank you, a new whisper on the Whispers page. Nobody is blocked or reported for leaving without paying.",
    },
  },
  {
    version = "4.2.3",
    items = {
      "Mark yourself no longer leaves you running. A key you hold down while the mark is armed, like W, keeps walking and only marks you once you let go of it. Before, letting go went to the mark and your character kept moving until a reload.",
    },
  },
  {
    version = "4.2.1",
    items = {
      "A pickup trip ends as soon as you arrive in another city. Ads, invites and chat offers go on from there right away, so you can keep selling where you are. A trip to an inn town like Gadgetzan still ends once you are back in your city.",
      "With Pick up people from other cities off, using a Scroll of Liminal Passage starts no trip and holds nothing back. Turning it off during a trip ends the trip.",
    },
  },
}
