# Portal Announcement

A small World of Warcraft: Forever addon for mages. When you open a portal, it tells your party or raid where the portal goes:

> Portal to Stormwind is open!

There is nothing to set up. It posts to raid chat in a raid, party chat in a party, and instance chat in a group made by the group finder. It says nothing when you are alone.

It knows every group portal in the game: Stormwind, Ironforge, Darnassus, Orgrimmar, Undercity and Thunder Bluff.

## Limits set by the game

- The mage needs the addon. WoW Forever hides from addons which spell another player cast, so it can only announce your own portals.
- The game sometimes stops addons from posting in chat, such as during boss fights. The addon then tells only you that your group was not told.

## Releasing a new version

1. Add the changes to the top of `CHANGELOG.md`.
2. Push a tag such as `v1.0.1`. GitHub Actions packages the addon and publishes it.

When the game moves to a new patch, update `## Interface` in `PortalAnnouncement.toc` first.

## License

GPL-3.0
