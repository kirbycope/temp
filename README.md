# Last Second

A short first-person game made with Godot 4.8. Your lantern is the only thing that keeps the floor solid. Once its light has left
a tile, you have one second before the tile is gone. Throw the lantern, run, and jump to the lit ledge. There are four rooms, and the
sun comes up after the last one.

**[Play it in the browser](https://timothycope.com/temp/)** with a mouse and keyboard. Click once so that the game gets the mouse.

This is an early build, without sound or a start screen.

## Controls

| Input | Action |
| --- | --- |
| Mouse, WASD | Look and move |
| Space | Jump |
| Left click | Throw the lantern |
| Right click | Call it back |
| Middle click | Look the way you did when the room opened |
| Shift + middle click | Look the opposite way |
| R | Start the room again |
| Shift+R at the sunrise | Play the whole night again |
| Esc | Free the mouse |

In the first room a gate of tiles stays shut while your lantern lights it. Throw the lantern high over the gate, wait for the gate
to fade, then run and jump.

## Run it yourself

Open the project in Godot 4.8 and press F5 for the first room, or play all four:

```
godot --path . res://lantern/prototypes/four_rooms.tscn
```

A push to `main` builds the web version and puts it on GitHub Pages (`.github/workflows/pages.yml`).

Credits are in `CREDITS.md`.
