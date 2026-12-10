# Wanderer Maps 1.3.62

### Fixed
- Atlas route: every step of a long route can be reached, removed and moved, with arrows that say how many steps are hidden on each side (mouse and controller).
- Atlas search: past the first results, the "+N" line now shows the next ones.
- Load order: the map pins' code loads before the pins that use it.

# Wanderer Maps 1.3.61

### New
- The atlas shows the marks of other addons when they are installed: the gathering nodes of GatherMate2 and the notes of HandyNotes with all its plugins, with their own icons, names and tooltips, following what you chose in each of them. A button of the legend and an option of Wanderer Maps turn them off. Too many on one map: the panel says that only the first ones are shown.
- Gathering spots, with Wanderer Professions: the herbs and veins of your trades (herbs for an herbalist, veins for a miner, both for both, nothing and no layer without either), on the atlas and on the minimap, with their name and the skill they ask on a hover, the ones your rank cannot gather yet grayed. One switch, "Show gathering spots", in the settings and as the layer of the atlas' legend, for each character. Shift+click a spot for its map link, Ctrl+click for a step. A trade learned, forgotten or a rank gained is followed. The minimap shows the 60 nearest and says so when there are more.
- Easier to read on pale ground (snow, sand): the quest areas of the atlas are more opaque with a thicker edge over a dark shade, and every gathering spot has a thin dark ring behind it with a higher minimum opacity.
- A minimap that no longer lies about gathering spots. Each place has a state: possible (the data's word only: a small pale dot), confirmed (you, or one of your characters, gathered there: the real icon), gathered (hidden for a while after you gather it, 10 minutes by default and twice that for veins, then "perhaps back") and seen empty (you stood right in front of it and the game's own interaction highlight offered nothing: it pales for a few minutes; it only reads that highlight, it never changes a game setting).
- Gathering teaches the map: a successful herb or vein gathering confirms the nearest known place (within 15 yards) or adds a new confirmed place, so places only Forever has are found by playing. What is learned and the timers belong to the account (the world is shared) and stay small.
- The minimap keeps your arrow clear: no gathering mark in a circle around the middle (22 minimap pixels by default), and a spot closer than 30 yards fades away so the game's own tracking dot shows. Only the nearest spots are shown (15 by default), never against the edge, looked at a few times a second, quiet in a fight.
- Settings under Show gathering spots: clear circle, fade distance, spots shown at once, time hidden after gathering, and pale the spots that look empty.
- The atlas tints the zones rich in gathering spots in a soft green of their own, shows the confirmed places clearly, the gathered and empty ones pale, and the precise possible places only when you zoom in or around you.
- Gathering tour (a button on the atlas on a zone with spots, or /wmaps tour): a loop through the zone's places computed from where you stand (nearest neighbour then crossings undone), the confirmed ones first, the gathered and empty ones left out, laid as your route with its arrow and steps; an empty spot is just a step skipped. It asks before replacing a route you follow, and the same button or command ends it.
- The atlas panel's "On this map" list is the journal's list: the same lines (level in brackets colored by difficulty with the kind mark, objectives done over total, "Failed" in red, the box to follow, the quest to hand in with its icon), the same height and font, a real scrolling list instead of a "+N more" line. Click chooses and frames the quest, right click opens its sheet, Shift+click links it; the creatures your quests ask for (Wanderer Bestiary) follow under a small title.
- A search above the journal and the map's list: it filters your quests on their title, their objectives and their zone, ignoring capitals and accents, says when nothing matches, has a cross to clear it, and Escape clears it before closing. The controller opens its on-screen keyboard on it.
- The atlas shows the game's own quest area for every unfinished quest of the map (the quest you follow or chose stands out in a second, stronger layer). The zones computed from the quest data only stand in for the quests the game does not place on this map, never both. Hovering or clicking an area asks the game which quest it is, and falls back on the data's zones when the game cannot say.

### Changed
- The minimap pins (your route and your notes) are placed by HereBeDragons, the library most map addons use: square minimaps, zoom, rotation, indoors and edges are handled the way the others do. Without it the pins are placed as before.

### Fixed
- Gathering assistant: two nodes 7 yards apart or more are now two places (they were merged up to 9 yards), and a place is only seen empty after two seconds facing it from 4 yards, once the game has offered you a node in the session.
