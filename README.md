# Gunfold
A crowd shooter for Android: hold the street, shoot the gate to double the squad, shoot the crate for its weapon, beat the boss.

- `game/` Godot 4.8 project (Compatibility renderer)
  - `worlds/<id>/world.json` everything that makes a world: street picture, material sheet, monsters, weapons, boss, colours, music
  - `levels/*.json` the timeline of a level
- `tools/` Python scripts that make all art and sound from scratch (Blender `bpy`, numpy). No third-party models, textures or samples.
- Fonts: Rubik and Secular One, SIL Open Font License 1.1.
