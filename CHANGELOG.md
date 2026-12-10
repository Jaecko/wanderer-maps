# Wanderer Maps 1.3.63

### New
- Atlas: when Spoken has a voice for the quest chosen in the journal, a small speaker beside its title reads it aloud (click again to stop). Needs Wanderer 1.4.125 for the button; without it, nothing changes.

### Fixed
- Minimap: no mark of ours (gathering rings, notes, dotted leg, steps) is drawn outside the circle you see any more: with Wanderer's soft minimap edge a ring could stand whole on the game's background beside it. A ring that does not fit whole inside the visible circle is hidden; a step beyond reach slides along the inside of the circle. Needs Wanderer 1.4.126 to know the visible circle; with an older Wanderer nothing changes.
- Minimap, gathering: the places of herbs and veins are now thin hollow rings, so the blips of the game's own Find Herbs and Find Minerals show whole through them instead of being hidden (a ring of ours always lies over the game's blips). Bolder where you gathered, paler where it is only the data's word; they no longer catch the mouse, so the game's own tip for a blip shows. Notes and the dotted leg are lighter for the same reason.
- Atlas: the quest areas (the game's own shapes and the outlines) now follow the map at every step of a zoom, instead of staying behind and jumping into place when the movement ends. The outlines keep the same thickness on screen at any zoom, and dragging the map moves everything with it.
- Atlas: the gathering tour button no longer sits under the zoom buttons; it is placed beside them and grows to the left with its label.
- Atlas: the quest area drawn by the game is now right from the first image when the atlas opens (it was drawn before its frame had a size, then off to a corner until the next zoom); it is also drawn again when the window or its scale changes.

# Wanderer Maps 1.3.62

### Fixed
- Atlas route: every step of a long route can be reached, removed and moved, with arrows that say how many steps are hidden on each side (mouse and controller).
- Atlas search: past the first results, the "+N" line now shows the next ones.
- Load order: the map pins' code loads before the pins that use it.
