local _, ns = ...

ns.Changelog = {
  {
    version = "Unreleased",
    items = {
      { title = "Your key works for pickups again when many people join", text = "Everyone who joined without paying held the pickup back for a minute, so in a busy raid the key did nothing. Now only people who paid go first once the pickup has waited a minute." },
      { title = "The window says who comes first while a pickup waits", text = "Before, it said you had no Scroll of Liminal Passage, even with one in your bags." },
      { title = "Pickups in a raid", text = "The scroll only works on your own raid group, so PortalShop moves the customer into your group, or swaps them with someone if it's full. You have to be the raid leader and out of combat. If it doesn't work, you're asked to drag them over." },
      { title = "More misspellings of Orgrimmar are read", text = "\"orig\", \"orgi\" and \"oggri\"." },
    },
  },
  {
    version = "4.15.0",
    items = {
      { title = "The hidden PortalShopSync channel moves behind your other channels", text = "It could still end up on /1 and push General and Trade back, when they came in late after login or when you walked into a city. They get their numbers back now." },
      { title = "Invite right away only in your city", text = "A new switch on the Shop page under Customers. Trade can reach other cities, so with it on, anyone who could be elsewhere gets the offer first and the invite once they answer. People in General, say and yell, near you or naming your city are still invited at once. It's off at first." },
      { title = "Someone who joined from another city and was removed is left alone for five minutes when they ask in chat again", text = "If they are near you or whisper you, they get their invite." },
      { title = "Customers who paid too little count as a sale once they took your portal", text = "The Earnings page and the receipt show what they paid, and the sale says how much was missing. Before, their gold was only in the day's total." },
      { title = "Sound when a customer joins your group", text = "A new switch on the Shop page under Group. You hear it with sound effects off too." },
      { title = "More misspelled city names are read, like \"ogrimar\", \"orgimar\" and \"ogrimmer\"", text = "" },
    },
  },
  {
    version = "4.14.0",
    items = {
      { title = "The command is /pshop now, and /ps is gone", text = "Other addons use /ps too, so for some players it opened the wrong window or nothing at all. Everything after it stays the same: /pshop open, /pshop price 40, /pshop receipt. /portalshop works as well. Change /ps to /pshop in your macros." },
    },
  },
  {
    version = "4.13.0",
    items = {
      { title = "Watch in", text = "Pick where PortalShop reads requests, on the Shop page under Customers. Say, yell and each of your channels has its own switch, kept by name, so you can leave out a Trade that every city shares." },
      { title = "Chat requests in the tooltip", text = "Point at someone who asked in chat and you see what they wrote and in which channel, so you can check it really was a request." },
      { title = "Pickups by Teleport", text = "With \"Pick up people from other cities\" on and no Scroll of Liminal Passage in your bags, your key teleports you to their city, if you know that Teleport and have a Rune of Teleportation. They are asked to stay there and come over to you, and your ad names the cities you teleport to." },
      { title = "A request for the city you're standing in is a pickup now, if you sell pickups", text = "They get the pickup price and the invite, and once they join PortalShop sees where they are." },
      { title = "Brazilian Portuguese", text = "On a ptBR client the window, options and tooltips are in Portuguese, thanks to a translation a player sent in. Whispers and ads stay the way you wrote them." },
      { title = "Someone with a food and water order who answers \"inv\" or \"yes\" is no longer invited and asked where to", text = "They get the price again and trade you for it." },
      { title = "The tooltip of a food and water order no longer says a click invites", text = "A click only whispers the price again." },
    },
  },
  {
    version = "4.12.0",
    items = {
      { title = "Water and Food", text = "Sell just one of them with the new switches on the Food & water page. Requests for the other are skipped and only logged, someone asking for both gets just the one you sell, and your ads and the {supplies} in your own ad name only that." },
    },
  },
  {
    version = "4.11.0",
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
}
