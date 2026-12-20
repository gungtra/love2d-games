<div align="center">

<img src="docs/images/banner.svg" alt="LÖVE games banner: cards for Parking Adventure, 2D Claw Machine and Tidal Terror" width="860">

### Pick a mood: puzzle, arcade or pure destruction.

Three self-contained 2D games in plain Lua and LÖVE, with no libraries and no image files:<br>
every car, starfish and skyscraper is drawn in code.

![Lua](https://img.shields.io/badge/Lua-5.1%20%2F%20LuaJIT-2c2d72)
![LÖVE 11](https://img.shields.io/badge/L%C3%96VE-11.x-e74a99)
![Window 800×600](https://img.shields.io/badge/window-800%C3%97600-555555)
![Made with AI agents](https://img.shields.io/badge/made%20with-AI%20coding%20agents-8e75f2)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

</div>

<table>
  <tr>
    <td width="50%"><a href="#parking-adventure"><img src="docs/images/parking-adventure-level.png" alt="Parking Adventure: the blue car slides down the right side of the lot while the game auto-solves the level"></a></td>
    <td width="50%"><a href="#claw-machine"><img src="docs/images/claw-machine.png" alt="2D Claw Machine: the claw lifts a starfish past a spiked naval mine above a sea floor of jellyfish, starfish and treasure chests"></a></td>
  </tr>
  <tr>
    <td align="center"><a href="#parking-adventure"><b>Parking Adventure</b></a><br><sub>Sliding-car puzzle · 5 levels</sub></td>
    <td align="center"><a href="#claw-machine"><b>2D Claw Machine</b></a><br><sub>Underwater arcade · 4 prize tiers</sub></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><a href="#tidal-terror"><img src="docs/images/tidal-terror.png" width="50%" alt="Tidal Terror: the wave smashes into the island city near the coast in a burst of spray"></a></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><a href="#tidal-terror"><b>Tidal Terror</b></a><br><sub>Be the tsunami · 400 buildings</sub></td>
  </tr>
</table>

## Run a game

Install [LÖVE 11](https://love2d.org), then run a game folder from this directory:

```bash
love car-puzzle     # or: claw_machine, tsunami_game
```

## The games

<a id="parking-adventure"></a>
### 🚗 Parking Adventure

<sub>Folder: <code>car-puzzle/</code></sub>

Your car can't brake: every move slides it until it hits a tree, a traffic island, a parked car or a barricade. Find the route to the **P** spot.

- **5 levels, built fresh each run.** A generator lays out each level and a breadth-first solver checks it can be finished; the shortest solution becomes the level's par.
- **Wooden barricades** stop you once, then break, so the board changes as you play.
- **3 lives for the whole run.** Sliding into an obstacle is fine, but steering straight into something right in front of the car costs a life, dents the car and can knock out a headlight. Repair kits on the lot give a life back.
- Stuck? **R** resets the level and **P** lets the game solve it for you.

<kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> / arrows slide · <kbd>Space</kbd> start, next level · <kbd>R</kbd> reset · <kbd>P</kbd> auto-solve · <kbd>Esc</kbd> menu

<img src="docs/images/parking-adventure.png" alt="Parking Adventure title screen: a yellow car with its headlights on turns into an empty space" width="480">

<a id="claw-machine"></a>
### 🦀 2D Claw Machine

<sub>Folder: <code>claw_machine/</code></sub>

An arcade claw machine on the sea floor. You start with 10 coins and every drop costs one.

- **Four kinds of prize:** common, uncommon, rare and mystery. Rarer prizes are worth more and are harder to hold on to.
- **Mystery prizes** turn into a random amount of coins when you cash in.
- **Mind the mines.** Two naval mines patrol the tank. Hit one on the way down and the claw comes back empty; hit one on the way up and you drop your prize.
- Cash in your prizes to keep playing. Run out of coins and prizes, and it's game over.

<kbd>←</kbd> <kbd>→</kbd> or <kbd>A</kbd> <kbd>D</kbd> move · <kbd>Space</kbd> drop · <kbd>C</kbd> cash in · <kbd>R</kbd> restart after game over

<a id="tidal-terror"></a>
### 🌊 Tidal Terror

<sub>Folder: <code>tsunami_game/</code></sub>

You are the tsunami. Roll in from the ocean and flatten an island city of 400 buildings.

- **Eat what's lighter than you.** Buildings lighter than the wave are swallowed whole; heavier ones take a beating, knock you back and cost you a little mass.
- **The ocean feeds you, the land drains you.** The wave grows at sea and slowly loses mass over land.
- **Surge** (<kbd>Space</kbd>) spends mass on a burst of speed.
- The camera pulls back as the wave grows.

<kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> / arrows move · <kbd>Space</kbd> surge · <kbd>Esc</kbd> quit

A fourth game, a farm-survival game with an auto-pilot bot, is kept in a private repository. I can show it on request.

## Under the hood

- **Pure Lua, no libraries.** Each game uses only the LÖVE API.
- **Art drawn in code.** Cars, toys and buildings are drawn with LÖVE shapes; there are no image files to load.
- **Sound made in code.** The claw machine and the tsunami synthesize their sound effects at startup. Parking Adventure's music, engine loops and sound effects are WAV files generated by the Python scripts in its folder.
- **A shader** for the tsunami's water.

## How they were made

These games were made with the help of AI coding agents.

## License

[MIT](LICENSE)
