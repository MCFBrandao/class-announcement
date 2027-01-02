# Class Announcements

A small World of Warcraft: Forever addon that tells your party or raid about the important spells you cast. It covers six classes so far, and the plan is to add every class:

> Portal to Stormwind is open!
>
> Polymorph cast on Defias Pillager!
>
> Counterspell cast on Defias Pillager!
>
> Summoning Jaina! Please help click the portal.
>
> Resurrecting Jaina!

Everything is on from the start. Type `/classannouncements` to open the options window, where you can turn each announcement off, write your own message for it, and choose to announce only in parties or only in raids. It is also in the game menu, under Options > AddOns > Class Announcements. Your choices apply to all characters on your account.

It posts to raid chat in a raid, party chat in a party, and instance chat in a group made by the group finder. It says nothing when you are alone.

In your own messages, `{target}` becomes the name of who you cast the spell on and `{city}` becomes where the portal goes. Empty the box to get the original message back.

## What it announces

| Class | Spells |
| --- | --- |
| Mage | Portals to Stormwind, Ironforge, Darnassus, Orgrimmar, Undercity and Thunder Bluff; Polymorph (every rank, plus Cow, Pig and Turtle) and Counterspell, with the target |
| Warlock | Ritual of Summoning and using a Soulstone (every kind), with the target |
| Priest | Resurrection and its target |
| Paladin | Redemption and its target |
| Shaman | Ancestral Spirit and its target |
| Druid | Revive and Rebirth, with the target |

To add a spell, add it to `ns.OPTIONS` at the top of `ClassAnnouncements.lua`. It then appears in the options window (`Options.lua`) by itself. A page has room for three spells.

## Limits set by the game

- Whoever casts the spell needs the addon. WoW Forever hides from addons which spell another player cast, so it can only announce your own.
- When the game hides an enemy's name from addons, the message is just "Polymorph cast!" or "Counterspell cast!". In a message you wrote yourself, `{target}` becomes "my target".
- Resurrections are announced when the cast starts, so that two healers don't pick the same person. If you are interrupted and start again, it is announced again.
- Polymorph is announced when the cast finishes, even if the target resists it. The game doesn't tell addons about resists.
- Counterspell is announced when you cast it, whether or not it interrupted a spell.
- The game sometimes stops addons from posting in chat, such as during boss fights. The addon then tells only you that your group did not see the message.

## Releasing a new version

1. Add the changes to the top of `CHANGELOG.md`.
2. Push a tag such as `v1.0.1`. GitHub Actions packages the addon and publishes it.

When the game moves to a new patch, update `## Interface` in `ClassAnnouncements.toc` first.

## License

GPL-3.0
