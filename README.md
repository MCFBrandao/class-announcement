# Class Announcements

A small World of Warcraft: Forever addon that tells your party or raid about the important spells you cast. The first version covers mage portals, and the plan is to add every class:

> Portal to Stormwind is open!

There is nothing to set up. It posts to raid chat in a raid, party chat in a party, and instance chat in a group made by the group finder. It says nothing when you are alone.

## What it announces

| Class | Spells |
| --- | --- |
| Mage | Portals to Stormwind, Ironforge, Darnassus, Orgrimmar, Undercity and Thunder Bluff |

To add a spell, put its ID and message in `ANNOUNCEMENTS` at the top of `ClassAnnouncements.lua`.

## Limits set by the game

- Whoever casts the spell needs the addon. WoW Forever hides from addons which spell another player cast, so it can only announce your own.
- The game sometimes stops addons from posting in chat, such as during boss fights. The addon then tells only you that your group did not see the message.

## Releasing a new version

1. Add the changes to the top of `CHANGELOG.md`.
2. Push a tag such as `v1.0.1`. GitHub Actions packages the addon and publishes it.

When the game moves to a new patch, update `## Interface` in `ClassAnnouncements.toc` first.

## License

GPL-3.0
