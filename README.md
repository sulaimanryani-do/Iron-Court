<div align="center">

**English**　·　[Español](docs/README.es.md)　·　[Català](docs/README.ca.md)　·　[العربية](docs/README.ar.md)

<img src="game/branding/iron-court.png" width="100" alt="Iron Court">

# Iron Court

**A 3D melee arena for 2–6 players**

### [Download Iron Court for Windows x64](https://github.com/sulaimanryani-do/Iron-Court/releases/latest/download/Iron-Court.exe)

One executable · No installation or account required · Playtest V13

### [▶ Watch the 39-second trailer](https://github.com/sulaimanryani-do/Iron-Court/releases/download/v0.13.0/Iron-Court-Trailer.mp4) · [In-game poster](docs/poster-in-engine.png)

<a href="https://github.com/sulaimanryani-do/Iron-Court/releases/download/v0.13.0/Iron-Court-Trailer.mp4"><img width="66%" src="docs/trailer-preview.gif" alt="Preview of a parry and a guard break"></a> <a href="docs/poster-in-engine.png"><img width="24.8%" src="docs/poster-in-engine.png" alt="The six fighters in the game poster"></a>

[Download the trailer with sound](https://github.com/sulaimanryani-do/Iron-Court/releases/download/v0.13.0/Iron-Court-Trailer.mp4) · MP4 · 51 MB

</div>

Pick one of six warriors and survive the round. In **Free for all**, the last fighter standing wins. In **Teams**, the last side standing wins. Play a duel, three pairs, a 3v3 or even a five-on-one challenge. Everyone starts with 100 health and 100 stamina. Each weapon has its own reach, speed and damage.

## Play with friends

1. Run **Iron-Court.exe**. Everyone should see **V13** in the top-right corner. Choose a nickname.
2. The host selects **Play → Create room → Copy invite** and sends the code privately.
3. Friends select **Play → Join with code** and enter eight characters. Uppercase and the hyphen are optional.
4. Choose a free warrior or let the host enable a random draw. The host chooses the arena and teams, then selects **Start match**.

For offline play, choose **Play → Play with bots**. Bots notice repeated light strikes, time their guards and sometimes dodge. Kick a raised guard and follow with a quick strike.

## Choose your weapon

The Persian spear has the longest reach. The English longsword lands the heaviest single blow, but its slower swing leaves a window for a counterattack. Only one player can claim each warrior. Friendly fire is off in team games.

| Warrior | Weapon | Reach | Light damage | Heavy damage |
| --- | --- | ---: | ---: | ---: |
| [Roman](docs/weapons/0.jpg) | Gladius | 1.91 m | 16 | 28 |
| [Norse](docs/weapons/1.jpg) | Dane axe | 2.10 m | 17 | 33 |
| [Persian](docs/weapons/2.jpg) | Spear | 2.45 m | 13 | 26 |
| [English](docs/weapons/3.jpg) | Longsword | 2.33 m | 16 | 34 |
| [Arab](docs/weapons/4.jpg) | Sabre | 2.05 m | 14 | 27 |
| [Byzantine](docs/weapons/5.jpg) | Morning star | 1.96 m | 15 | 32 |

Open **Armory** to compare quick and heavy attacks. You can also click a warrior in the table for an in-game screenshot. Reach is in meters. The mint mark on the timeline shows when the attack can hit. The remaining time is the recovery before another action.

## How to turn a fight around

- **Read the swing.** A guard timed 33–217 ms before impact parries the strike. You recover the guard cost and gain 5 stamina. A regular block still costs stamina.
- **Break the guard.** Kick an opponent who is blocking. The kick opens an 0.85-second window for a follow-up. Dodge a strike at the right moment or time a jump over a kick to recover 5 stamina.
- **Finish the duel.** The player who lands the eliminating blow recovers 20 health. Health and stamina never exceed 100. If you fall, you can watch the survivors until the round ends.

![The six warriors in Iron Court](docs/home.png)

## A different arena layout every round

The six arenas are Sun Court, Frosthold, Peacock Gate, Lion Keep, Palm Souk and Golden Portico. The host can keep the same arena for a rematch while the game changes the starting formation.

Pick one of six arenas. The host generates a shared pattern of starting positions and floor tiles for each round. Everyone starts equally far from the center. Stamina recovers naturally between actions anywhere in the arena.

<img src="docs/layout-a.png" alt="First starting formation in Sun Court" width="49%"> <img src="docs/layout-b.png" alt="A new formation in the same arena" width="49%">

## Controls

| Action | Default |
| --- | --- |
| Move | W A S D |
| Light / heavy strike | Left click / E |
| Block / parry | Hold F or right click / time it just before impact |
| Dodge / leap | Space / Shift |
| Kick to break a guard | Q |
| Change target or spectator view | Tab |
| Text chat / voice lines | Enter / Y then 1–6 |
| Microphone mode / push to talk | M / hold V |

The microphone starts off. **Settings** lets you remap combat controls and adjust overall volume, music, effects, emotes and voice chat. The interface supports English, Arabic, Spanish, French, Catalan and Chinese.

## Playing as a group

Use text chat or one of six voiced calls with translated captions. Lobby chat resets when the match starts. Switch between a muted mic, push to talk and open mic. Only your health and stamina appear on your display. The results screen shows the winners, eliminations and damage.

## Online play

The host runs the match and must stay connected. The lobby needs internet and a shared public test relay. **LAN** means the game has found a direct local path for movement. No IP address or port setup is needed. A slow relay can still delay hits. If you lose the room, check the version and create a fresh code. Use a nickname and keep private information out of chat.

---

[Playtest notes](https://github.com/sulaimanryani-do/Iron-Court/releases/latest) · [How we built and tested the game](docs/development.md) · [In-game poster](docs/poster-in-engine.png) · [Game engine](game/godot-license.txt) · [Third-party notices](game/COPYRIGHT.txt) · [Voice credits](game/VOICE-CREDITS.txt)

Unsigned Windows build for non-commercial playtesting. The playable characters and arena images come from Godot. Piper generated the voices offline.
