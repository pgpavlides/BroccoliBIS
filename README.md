<p align="center">
  <img src=".github/banners/hero.webp" alt="Broccoli BIS" width="840">
</p>

<p align="center">
  <img src=".github/classes/warrior.png" width="44" title="Warrior" alt="Warrior">
  <img src=".github/classes/paladin.png" width="44" title="Paladin" alt="Paladin">
  <img src=".github/classes/hunter.png" width="44" title="Hunter" alt="Hunter">
  <img src=".github/classes/rogue.png" width="44" title="Rogue" alt="Rogue">
  <img src=".github/classes/priest.png" width="44" title="Priest" alt="Priest">
  <img src=".github/classes/shaman.png" width="44" title="Shaman" alt="Shaman">
  <img src=".github/classes/mage.png" width="44" title="Mage" alt="Mage">
  <img src=".github/classes/warlock.png" width="44" title="Warlock" alt="Warlock">
  <img src=".github/classes/druid.png" width="44" title="Druid" alt="Druid">
</p>

<p align="center">
  <a href="https://github.com/pgpavlides/BroccoliBIS/releases"><b>Download</b></a> ·
  <a href="#install">Install</a> ·
  <a href="#commands">Commands</a> ·
  <a href="https://github.com/pgpavlides/BroccoliBIS/issues">Report a problem</a>
</p>

---

Broccoli BIS shows you the best item for every gear slot of your class and spec, from every dungeon and raid, and tells you exactly where to get it: the dungeon, the boss, and the way to its entrance.

Type **`/bis`** in the game to open it.

<p>
  <img src=".github/gear/inv_helmet_15.png" width="40" title="Head" alt="Head">
  <img src=".github/gear/inv_shoulder_06.png" width="40" title="Shoulders" alt="Shoulders">
  <img src=".github/gear/inv_misc_cape_15.png" width="40" title="Back" alt="Back">
  <img src=".github/gear/inv_chest_chain_14.png" width="40" title="Chest" alt="Chest">
  <img src=".github/gear/inv_bracer_10.png" width="40" title="Wrist" alt="Wrist">
  <img src=".github/gear/inv_gauntlets_11.png" width="40" title="Hands" alt="Hands">
  <img src=".github/gear/inv_belt_05.png" width="40" title="Waist" alt="Waist">
  <img src=".github/gear/inv_pants_04.png" width="40" title="Legs" alt="Legs">
  <img src=".github/gear/inv_boots_09.png" width="40" title="Feet" alt="Feet">
  <img src=".github/gear/inv_sword_48.png" width="40" title="Sword" alt="Sword">
  <img src=".github/gear/inv_axe_14.png" width="40" title="Axe" alt="Axe">
  <img src=".github/gear/inv_mace_14.png" width="40" title="Mace" alt="Mace">
  <img src=".github/gear/inv_staff_08.png" width="40" title="Staff" alt="Staff">
</p>

<a name="three-ways"></a>
<p align="center"><img src=".github/banners/three-ways.webp" alt="Three ways to look" width="840"></p>

- **By dungeon.** Your best-in-slot list from dungeons, then every dungeon (the classic ones and Forever's own). Pick one to see its bosses, each with its picture and what it drops for you, best first. Items that are the best in their slot across every dungeon are marked **BiS**.
- **By gear.** Every slot, with how many places drop something for you and the best of them. Choose whether to look at dungeons, raids or both, then pick a slot to see every place that drops one, the best first.
- **By raid.** The same for raids: Molten Core, Onyxia, Zul'Gurub, Blackwing Lair, the Ruins and Temple of Ahn'Qiraj, Naxxramas and the world bosses.
- **Improve.** Reads the gear you wear and lists the dungeon drops that beat it, slot by slot, biggest gain first, with the dungeon, the boss and how much better. Judge it by your spec's suggested weights or by the stats you tick. Click any item for its own page: stats, score, against what you wear, the boss and the way there.

<a name="find-it"></a>
<p align="center"><img src=".github/banners/find-it.webp" alt="Find it, get there" width="840"></p>

- **Search.** Type part of a name to find dungeons, raids, slots and items. Your spec's items come first.
- **Where the entrance is.** Every dungeon has a map button: a map pin, a pin to share in chat, a TomTom arrow, or ready-made `/way` lines to copy.
- **Boss pictures.** Bosses are shown as 3D models from the game.
- **Any class.** Click another class or spec to see its best gear: for a friend, or for your alt. *Only what I can wear now* hides items above your level.
- **Tooltips and links.** Hover an item for its tooltip and where it drops; Shift + click links it in chat.

<a name="install"></a>
<p align="center"><img src=".github/banners/install.webp" alt="Install" width="840"></p>

1. Close the game.
2. Unpack the zip into `World of Warcraft\_forever_\Interface\AddOns`. You should end up with a **BroccoliBIS** folder there.
3. Start the game and type `/bis`.

Broccoli BIS works on its own. It also uses **TomTom** (arrows) and **ForeverDungeonJournal** (dungeon entrances and boss portraits) when they are installed.

<a name="commands"></a>
<p align="center"><img src=".github/banners/commands.webp" alt="Commands" width="840"></p>

| Command | What it does |
|---|---|
| `/bis` | open or close the window |
| `/bis improve` | the upgrades for your gear, from dungeons |
| `/bis best` | your best item per slot, in the chat |
| `/bis slot <slot>` | the five best for a slot (`head`, `rings`, `two-hand`...) |
| `/bis dungeon <name>` | open a dungeon (`strat`, `brd`...) |
| `/bis gear [slot]` · `/bis dungeons` · `/bis raids` | open a tab |
| `/bis class <class>` · `/bis spec [name]` | look at another class or spec |
| `/bis level on\|off` | only what you can wear at your level |
| `/bis source dungeons\|raids\|both` | where BY GEAR looks |
| `/bis search <words>` | search from the chat |
| `/bis where <dungeon>` | where its entrance is |
| `/bis minimap` | hide or show the minimap button |

<a name="good-to-know"></a>
<p align="center"><img src=".github/banners/good-to-know.webp" alt="Good to know" width="840"></p>

- Items are ranked by their stats, weighted for each spec. It is a strong guide, not a theorycrafted list: effects that are not plain stats (procs, for example) do not count, so a few classic items rank lower than players rate them.
- The loot tables are the game's own, read through the AtlasLootClassic addon's lists. Forever's own raids are added as soon as those lists have them.
- Items load from the game a few at a time the first time you open the window, so the lists fill in over a moment.

If something is wrong or missing, please [open an issue](https://github.com/pgpavlides/BroccoliBIS/issues).

<sub>World of Warcraft, its class and item icons are trademarks and art of Blizzard Entertainment, shown here to illustrate the addon.</sub>
