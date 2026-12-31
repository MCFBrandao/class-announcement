# Class Announcements

A small World of Warcraft: Forever addon that tells your party or raid about the important spells you cast. It covers mage portals and Polymorph so far, and the plan is to add every class:

> Portal to Stormwind is open!
>
> Polymorph cast on Defias Pillager!

Everything is on from the start. To turn an announcement off, type `/classannouncements` to open the options window. It is also in the game menu, under Options > AddOns > Class Announcements. Your choices apply to all characters on your account.

It posts to raid chat in a raid, party chat in a party, and instance chat in a group made by the group finder. It says nothing when you are alone.

## What it announces

| Class | Spells |
| --- | --- |
| Mage | Portals to Stormwind, Ironforge, Darnassus, Orgrimmar, Undercity and Thunder Bluff; Polymorph (every rank, plus Cow, Pig and Turtle) and its target |

To add a spell, put its ID, message and option in `ANNOUNCEMENTS` at the top of `ClassAnnouncements.lua`. A new option goes in `OPTIONS` just above it, and then appears in the options window (`Options.lua`).

## Limits set by the game

- Whoever casts the spell needs the addon. WoW Forever hides from addons which spell another player cast, so it can only announce your own.
- When the game hides an enemy's name from addons, the message is just "Polymorph cast!".
- Polymorph is announced when the cast finishes, even if the target resists it. The game doesn't tell addons about resists.
- The game sometimes stops addons from posting in chat, such as during boss fights. The addon then tells only you that your group did not see the message.

## Releasing a new version

1. Add the changes to the top of `CHANGELOG.md`.
2. Push a tag such as `v1.0.1`. GitHub Actions packages the addon and publishes it.

When the game moves to a new patch, update `## Interface` in `ClassAnnouncements.toc` first.

## License

GPL-3.0
