<div align="center">

# IRON COURT

**A 3D melee arena for 2–6 players** · Windows x64 · Playtest V11

### [↓ Download Iron Court for Windows](https://github.com/sulaimanryani-do/Iron-Court/releases/latest/download/Iron-Court.exe)

One file · 126 MB · No installer or account required

[كيفاش تلعب](#اللعب-مع-صحابك) · [Multiplayer](#play-together) · [Controls](#controls) · [Release notes](https://github.com/sulaimanryani-do/Iron-Court/releases/latest)

![The six playable fighters on the Iron Court main menu](docs/home.png)

</div>

Pick a warrior, read your opponent's stance and survive the round. In **Free for all**, the last fighter standing wins. In **Teams**, the last side standing wins. Try a duel, three pairs, a 3v3 or a five-on-one challenge. Each champion carries a different weapon. Everyone starts with the same health and stamina.

## اللعب مع صحابك

[حمّل اللعبة لويندوز من هنا](https://github.com/sulaimanryani-do/Iron-Court/releases/latest/download/Iron-Court.exe) وشغّل **Iron-Court.exe** بوحدو. شوف واش **V11** باينة فوق على اليمين عندكم كاملين.

1. اللي غادي يفتح الغرفة يختار **Play** ثم **Create room**. يضغط **Copy invite** ويصيفط الكود لصحابو فالخاص.
2. صحابو يختارو **Play** ثم **Join with code** ويدخلو الكود ديال 8 حروف وأرقام. تقدر تكتبو بلا شرطة وبالحروف الصغيرة.
3. كل واحد يختار محارب. المضيف يختار الماب والفرق ويضغط **Start match**. خاصو يبقى متصل طول الماتش.

اللوبي كيحتاج الإنترنت. إلا بان **LAN** فالماتش، راه الحركة كتدوز مباشرة فالشبكة المحلية. تقدر حتى تلعب بوحدك مع البوتات عبر **Play with bots**.

## Play together

Run [Iron-Court.exe](https://github.com/sulaimanryani-do/Iron-Court/releases/latest/download/Iron-Court.exe) directly. Check that everyone sees **V11** in the top-right corner. This is an unsigned Windows playtest build.

| Host | Friends |
| --- | --- |
| Select **Play → Create room**. | Select **Play → Join with code**. |
| Use **Copy invite** to send the code privately. | Enter the eight characters with or without the hyphen. Letter case is optional. |
| Set the arena and sides, then **Start match**. | Pick an available champion or let the host enable a random draw. |

The host runs combat and must stay connected. One person can practice offline or add bots. Use a nickname and keep the code private. Create a fresh room if the host leaves.

| Frosthold | Palm Souk |
| --- | --- |
| ![Frosthold lobby showing all four players](docs/frosthold.png) | ![Palm Souk lobby with a clear foreground](docs/palm-souk.png) |

### Connection and latency

The lobby uses public test relays over secure WebSockets. Players need at least one reachable relay in common. Public relays can become slow or unavailable. The client retries lost invitations, switches routes and tries to restore the same seat after a brief disconnect.

When both players share a network, the game tries direct UDP for movement and match snapshots after admission. **LAN** next to the latency reading indicates that the local path is active. The game falls back to the relay if that path stops responding. No manual IP address or port forwarding is required.

The guest simulates movement, guards, dodges and attack animations immediately. The host resolves hits, health and victory. High latency can still delay a confirmed hit. If a room times out, check the version and the code, keep the host online and try a different network to isolate a connection problem.

## Controls

<a href="docs/poster-in-engine.png"><img align="right" width="220" src="docs/poster-in-engine.png" alt="The actual six Iron Court characters posed in Sun Court"></a>

| Action | Default |
| --- | --- |
| Move | W A S D |
| Quick / heavy strike | Left mouse / E |
| Block / parry | Hold / time F or right mouse |
| Dodge / leap | Space / Shift |
| Break guard with a kick | Q |
| Switch target or spectator | Tab |
| Text chat / warrior calls | Enter / Y then 1–6 |
| Cycle microphone mode / push to talk | M / hold V |

Kick a guarding opponent, then follow with a quick strike. The microphone starts **off**. Settings include remappable combat controls and separate levels for music, effects, emotes and voice chat. The interface supports English, Arabic, Spanish, French, Catalan and Chinese.

<br clear="right">

![Guest view of an online duel in Sun Court](docs/duel.png)

<details>
<summary>Build and test with Godot</summary>

Open [game/project.godot](game/project.godot) in Godot 4.7.2 and run the main scene. With matching Windows export templates installed, run these commands from the repository root.

```sh
godot --headless --path game --import
godot --headless --path game --script res://checks.gd
godot --headless --path game --script res://match_tests.gd
godot --headless --path game --script res://lagcheck.gd
godot --headless --path game -- --matchcheck
godot --headless --path game --export-release "Windows Desktop" ../Iron-Court.exe
```

Optional network checks use synthetic players. Run these only when you want to contact the public relays. The LAN probe also sends a local discovery packet.

```sh
godot --headless --path game --script res://match_tests.gd -- --relay-check --six
godot --headless --path game --script res://transport_test.gd -- --probe --remote
godot --headless --path game --script res://transport_test.gd -- --probe --lan
```

</details>

## Credits

[In-engine poster](docs/poster-in-engine.png) · [Illustrated poster](docs/poster.png) · [Godot license](game/godot-license.txt) · [Third-party notices](game/COPYRIGHT.txt) · [Voice models and attribution](game/VOICE-CREDITS.txt)

The screenshots and the [main poster](docs/poster.gd) use the actual game models in Godot. The illustrated poster was generated using the in-game lineup as a reference. Character voices were synthesized offline with Piper. This build is for non-commercial playtesting.
