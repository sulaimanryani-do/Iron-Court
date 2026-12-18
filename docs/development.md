[English](../README.md) · [Español](README.es.md) · [Català](README.ca.md) · [العربية](README.ar.md)

# Building Iron Court with Codex

The starting point was a fenced 3D arena for four friends with melee weapons, free-for-all and pairs. The playable version supports two to six participants, flexible teams, and offline opponents. The objective stays the same. Survive longer than every opposing player or team.

## From playtest feedback to code

The requests below are condensed descriptions of the development conversation. Codex implemented the GDScript changes and automated tests. Human playtests identified the visible problems and helped set the design direction.

| Request or observation | What changed | How to check it |
| --- | --- | --- |
| Invite friends without a login or IP address. The first invite was unwieldy and some joins timed out. | [Room](../game/room.gd) and [routes](../game/routes.gd) use an eight-character code, retries and two public relays. | Join from a second instance with lowercase characters and no hyphen. |
| The host moved smoothly while guests stuttered. | [Guest prediction](../game/net_motion.gd) starts local movement and reconciles it with host snapshots. [Local discovery](../game/local_path.gd) can switch gameplay to direct UDP. | Run the delayed-input test. In the 200 ms round-trip case the local attack appeared on frame 160 and was confirmed on frame 177. |
| A fence post obscured the lineup when switching arenas. | The [lobby camera](../game/game.gd) moves inside the barrier. Combat boundaries stay in place. | Compare [Frosthold](frosthold.png) and [Palm Souk](palm-souk.png). |
| Random warriors alone did not generate a new board. | The host shares a round seed. The [simulation](../game/battle.gd) changes each player's starting position. The [arena](../game/arena.gd) uses the same seed to build its floor. | Compare [one setup](layout-a.png) with [another](layout-b.png). The multiplayer test checks matching layouts. |
| Repeated light attacks beat the bots too easily. | [Bot decisions](../game/tactics.gd) use visible wind-ups, reaction delays, stamina, recent attacks and weapon range. A raised guard is vulnerable to kicks. | In [240 simulated duels](../game/duel_tests.gd) the repeated-click driver won 38 of 120. A driver mixing attacks, parries and kicks won 105 against the same seeds. These are scripted tests, not human win rates. |

Godot 4.7.2 runs the game and renders the 3D models. Piper generated voice lines offline. Git records the changes and release tags. The [in-engine poster](poster-in-engine.png) uses the playable models. The [illustrated poster](poster.png) is an AI-generated interpretation of the lineup.

## Match endpoint and winner

The host’s game process is the match endpoint. No separate HTTP service is required. Each participant has a seat ID, nickname and unique warrior. The host admits guests, starts the match, advances combat at 60 ticks per second and validates movement, hits and health. Messages travel asynchronously using MQTT over TLS WebSockets through EMQX or HiveMQ. The host and guests must have at least one reachable relay in common. When both paths work, the standby relay also carries chat, discrete actions and every fourth remote combat snapshot. Message IDs and sequence numbers suppress duplicates. A shared LAN can carry input and snapshots after admission.

1. The host includes the shared seed in the room packet. Each peer generates the same layout. Players start equally far from the center. Resting restores stamina at the same rate everywhere.
2. During combat the host targets 20 snapshots per second. Guests predict movement and animations. The host determines the authoritative game state.
3. When only one side remains, `Battle.check_win()` ends combat. `Room.publish_snapshot()` includes the winning fighter index, player statistics and the structured result from `Battle.match_result()`. The host repeats it until the room resets.
4. The guest checks the round and winning seats against the roster. A solo winner in seat 0 produces the following result. A team win lists all winning seats. A draw has no winners. The room keeps results only until the host resets it.

```json
{"round":1,"side":-1,"winners":[0]}
```

A guest test exposed a number conversion error when JSON decoded seat IDs. Comparing seat values individually fixed all five guest failures. The V13 checks passed on six local instances and on six instances on one computer connected through a public relay. This does not measure reliability between countries. The host must stay online. Use private invitations with trusted friends, and avoid sending sensitive data.

## Reproduce the checks

Open [project.godot](../game/project.godot) in Godot 4.7.2 or run the commands below from the repository root with Godot on your PATH. The loopback test uses local sockets. Use matching Windows export templates to produce a single executable with its embedded game data and icon.

```sh
godot --headless --path game --import
godot --headless --path game --script res://checks.gd
godot --headless --path game --script res://duel_tests.gd
godot --headless --path game --script res://lagcheck.gd
godot --headless --path game --script res://match_tests.gd
godot --headless --path game -- --matchcheck
godot --headless --path game --export-release "Windows Desktop" ../Iron-Court.exe
```

The following optional tests contact public relays. The LAN probe also sends a local discovery packet.

```sh
godot --headless --path game --script res://match_tests.gd -- --relay-check --six
godot --headless --path game --script res://transport_test.gd -- --probe --remote
godot --headless --path game --script res://transport_test.gd -- --probe --lan
```

A perfect parry refunds the guard cost and grants five stamina. A precisely timed dodge or jump can return five stamina once per defense. The attacker who eliminates a rival regains up to 20 health. [Combat tests](../game/checks.gd) exercise resource caps and reject duplicate rewards. [Multiplayer checks](../game/duel_tests.gd) verify that healing and the fallen pose replicate to the other seats.

The [source emblem](../game/branding/helm.svg) supplies the seven Windows icon sizes and the [startup image](../game/branding/splash.png). Rebuild them with [branding.gd](branding.gd) in a graphical Godot session.

[Godot license](../game/godot-license.txt) · [Other notices](../game/COPYRIGHT.txt) · [Voice attribution](../game/VOICE-CREDITS.txt) · [Release history](https://github.com/sulaimanryani-do/Iron-Court/releases)
