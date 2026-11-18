# PortalShop

Runs a mage portal stand for you. It answers people who want a portal, invites them, watches the trade
window for the payment and puts the right portal on one button.

Built and tested on World of Warcraft: Forever (interface 16001), English client.

![PortalShop window and options](docs/screenshots/window-and-options.png)

## What it does

- **Answers whispers.** "port org pls", "uc", "need to go to Thunder Bluff", typos and all caps included.
  The reply names the price and the invite goes out at once.
- **Reads Trade, General, say and yell.** A line like "WTB port to UC" or "UC > OG" puts that player on
  your list. Requests that start in another city are ignored.
- **Tracks payment.** The window shows what is offered in the trade and whether it is enough. A short
  payment gets a whisper with the missing amount. Anything above the price counts as a tip.
- **One button.** As soon as someone has paid, the button shows the portal they asked for. Click it or
  press the key you bound to it.
- **Keeps the group tidy.** Customers are removed once they are through, a full party becomes a raid,
  and invites sent to you are declined and turned around.
- **Advertises.** Three built-in lines rotate, with your city, your destinations and your price filled
  in. You can write your own line instead.
- **Counts.** Gold today, gold per hour, portals sold, tips, sales per city, and runes left.
- **Shows what each day made.** The Earnings window has one bar per day of the month. Click a day for its
  total, open time, gold per hour, tips, how the gold grew through the day, where everyone went and every
  single portal.

Only portals your character knows are offered, and never one to the city you are standing in.

![Earnings window next to the PortalShop window](docs/screenshots/window-and-earnings.png)

## Getting started

1. `/ps` opens the window.
2. Click **Closed** in the top row so it reads **Open**. Nothing is answered while the shop is closed,
   and it is closed again after every login.
3. Click **Advertise in chat**, or wait for someone to whisper you.
4. Accept the trade, then click the big button when it lights up.

## What still needs you

The game does not let an addon do these without a real key press or click:

- casting the portal
- accepting a trade
- posting in Trade or General
- removing a player from the group

PortalShop gets as close as the game allows. The portal sits on one button and one key. A due ad and
the removal of finished customers go out on your next key press.

## Commands

| Command | Does |
| --- | --- |
| `/ps` | show or hide the window |
| `/ps open`, `/ps close` | start or stop answering requests |
| `/ps price 40` | price in silver, also `1g 20s` |
| `/ps key F5`, `/ps key none` | key for the portal button |
| `/ps block Name`, `/ps unblock Name` | block list |
| `/ps earnings` | earnings window, day by day |
| `/ps stats` | earnings in chat |
| `/ps minimap` | show or hide the minimap button |
| `/ps log` | the last messages and what was done with each |

Everything else is under **Options** in the window.

## Good to know

- **Whispering strangers is off by default.** "Whisper one offer to people asking in chat" sends one
  whisper to a player who asked for a portal in a public channel, at most once every 30 minutes per
  player. Players have been reported for unsolicited whispers and invites, so switch it on knowingly.
  PortalShop never invites someone who has not written to you.
- **Advertising interval.** The shortest interval is 30 seconds. Two to three minutes is kinder to the
  channel.
- **English only.** Requests are read in English, and the city you stand in is recognised by its
  English name.
- **Log.** `/ps log` keeps the last 100 messages that were considered, with the decision, in your
  saved variables. Nothing leaves your computer.

## Reporting a problem

Say what the player wrote and what PortalShop did. `/ps log` shows both.

## Development

`tools/package.ps1 -Version 1.0.0` builds the zip into `dist/`. Pushing a tag such as `v1.0.1` releases
through the CurseForge packager, which reads `.pkgmeta`.

## Credits

The font is [Barlow Semi Condensed](https://github.com/jpt/barlow) by Jeremy Tribby, under the SIL Open Font License 1.1 (`fonts/OFL.txt`).

The paid sound is [Cash Register Purchase](https://freesound.org/people/Zott820/sounds/209578/) by Zott820, released under CC0, shortened.

## Made by Streambliss

PortalShop is free and made by [Streambliss](https://streambliss.cloud), the game clip recorder.
Press a key and your last moments are saved, ready to share.
