# Boat Shop for GTA VI

Buy, keep and sell boats in GTA VI story mode. Walk up to a seller at the dock, look each boat over in the water, pay from BuckMe or cash, and it's yours. It stays marked on the map, waits where you left it, and is saved with your game.

![Choosing the Calder Yakuruna in the boat shop](CalderYakuruna.png)

## Features

- **21 boats** from a $150 kayak to a $425,000 sailing yacht.
- **Live previews:** the boat you select appears in the water, with the camera framed to its size.
- **Pay with BuckMe or cash.**
- **Your boat is kept.** Leave it at sea or at a dock and it's still there when you come back.
- **Always on the map,** except while you're aboard.
- **Sell it back** for half of what you paid.
- **Lost it?** If your boat sinks, a replacement arrives at the nearest boat shop.
- **Open your own boat shops** anywhere there's water.

## Screenshots

### The seller

Walk up and choose **Browse boats**.

![The boat seller with the Browse boats prompt](BoatNPC.png)

### The shop

Boats and prices on the left, the selected boat in the water in front of you.

![The Lure Predator L35P in the boat shop](LurePredatorL35P.png)

### Boat shops on the map

Boat shops have a blue boat icon.

![A boat shop marked on the map](BoatShopLocation.png)

### Your boat on the map

![Your own boat marked on the map](BoatLocation.png)

## What you need

- GTA VI **1.0.2.1**
- [vodka](https://github.com/skuza-oss/vodka). Other launchers that VISE supports may work but haven't been tested.
- [VISE](https://github.com/letilav0/VISE/releases) **0.6.2**, installed with Luau scripts enabled

## Install

1. Install VISE into the folder that contains `vodka.exe`, following VISE's instructions.
2. Back up your saves and close the game.
3. Copy the `scripts` and `plugins` folders from this mod into the same folder as `vodka.exe`, merging them with the ones there.
4. Start the game, load a save and press **Ctrl+F8** on foot. The message should include **helper ok** and **save ok**.

You should end up with:

```text
vodka.exe
plugins\boat-dealer-helper.asi
scripts\boat_dealer.luau
scripts\.data\boat_dealer.json
```

**Updating?** If you've opened shops of your own, don't replace `scripts\.data\boat_dealer.json`. Your shops are stored in it.

## How to play

Find the blue boat icon on the map and talk to the seller.

| Action | Keyboard | Controller |
|---|---|---|
| Change boat | Up / Down | D-pad up / down |
| Switch between BuckMe and cash | Left / Right, or Q / E | D-pad left / right, or LB / RB |
| Buy, then confirm | Enter | A |
| Back | Backspace | B |

You can own one boat at a time. Once you own one, the seller offers:

- **Return boat to harbour:** brings your boat to this shop.
- **Sell boat:** pays half of what you paid into BuckMe.

**Save your game after buying or selling.** Ownership is part of your save, so loading an older save also goes back to the boat you had then.

## Prices

| Boat | Price | Boat | Price |
|---|---:|---|---:|
| Crest Kayak | $150 | Shitzu Squalo | $9,500 |
| Airgator airboat | $2,000 | Rugger Rhode | $10,000 |
| Hydroblast jet ski | $3,500 | Rugger Hemming | $12,500 |
| Seashark Azure | $4,200 | Speeder 700 GT | $32,000 |
| Seashark Sedna | $4,900 | Calder Shasa | $65,000 |
| Sea Enchantress | $5,500 | Calder Torlan | $78,000 |
| Dingus Como dinghy | $5,800 | Calder CB69 | $145,000 |
| Lure Predator L20S | $6,000 | Calder Yakuruna | $225,000 |
| Bombora S23 CCS | $6,500 | Calder Dibnah | $350,000 |
| Lure Predator L35P | $7,800 | Calder Marquis yacht | $425,000 |
| Dingus Nepa | $8,500 | | |

## Open your own boat shops

The mod comes with the shop shown in the map screenshots. To add more:

1. Stand where you want the seller and press **Ctrl+F6**, then step aside.
2. Stand at the water's edge, face open water and press **Ctrl+F7**. Boats will appear 8 metres ahead of you, so leave plenty of room.

| Keys | What it does |
|---|---|
| **Ctrl+F6** | Opens a shop with its seller where you stand. Within 15 m of a shop, moves that seller instead |
| **Ctrl+F7** | Sets the berth of the nearest shop |
| **Ctrl+F5** | Removes the shop you're at. Press it twice |
| **Ctrl+F8** | Shows the mod's status or, in a vehicle, that vehicle's model |
| **Ctrl+F10** | Tries another icon for your boat's map marker |

Shops are shared by all your saves.

## Troubleshooting

- **"NO helper" on Ctrl+F8:** check that `boat-dealer-helper.asi` is in `plugins` and turned on in vodka under **Mods → VISE**. Without it, unwanted boats are moved away instead of deleted.
- **"save NOT ready":** wait a few seconds after loading and try again.
- **No seller or shop icon:** check that `boat_dealer.json` is in `scripts\.data`, or open a shop with Ctrl+F6.
- **Antivirus warning:** the helper is a small unsigned plugin that calls the game's own code, which some antivirus programs distrust. Its source is in `source`, so you can read it or build it yourself.
- **Anything else:** look for `boat_dealer` lines in `vise.log`, next to `vodka.exe`.

## Known issues

- Parts of the game's own display, such as the minimap, can show faintly behind the shop.
- The helper only works on GTA VI 1.0.2.1 and turns itself off on other versions.

## Uninstall

Close the game and delete `plugins\boat-dealer-helper.asi`, `scripts\boat_dealer.luau` and `scripts\.data\boat_dealer.json`. Your saves still work without the mod.

## Credits

Built on [VISE](https://github.com/letilav0/VISE) by letilav0 (MIT licence).

This is an unofficial fan-made mod. It isn't affiliated with or endorsed by Rockstar Games or Take-Two Interactive, and includes no game files.
