# Importing the M4B models

Everything here was built and exported in the cloud with Blender 5.3.1. The game runs without any of it: each prop keeps its simple parts until its mesh is imported. Importing uploads the meshes and textures to Roblox, so it needs Jon's approval.

**Status, December 23, 2026:** all 27 Style, mode and stage models and all four hero meshes are imported. The round clock came later and still needs importing. Follow the steps below only for a new version of a model.

| Set | Files | Goes to |
| --- | --- | --- |
| Style hats, back items, boots | `assets/source/styles/*.fbx` (19) | `assets/models/StyleMeshes/` |
| Greed apple, Wrath bolts | `assets/source/modes/*.fbx` (4) | `assets/models/ModeMeshes/` |
| ARENA and lobby dressing (optional) | `assets/source/props/*.fbx` (4) | `assets/models/StageMeshes/` |
| Round clock | `assets/source/clock/GrandfatherClock.fbx` (1) | `assets/models/ClockMeshes/` |
| Hero mesh PBR maps | `assets/source/hero/textures/` | see [Hero meshes](#hero-meshes) |

Previews: [hats](models/style-hats.jpg), [gear](models/style-gear.jpg), [boots](models/style-boots.jpg), [worn](models/style-fit.jpg), [modes](models/modes.jpg), [Wrath bolts](models/wrath-bolts.jpg), [lightning spin](models/lightning-spin.gif), [Robot dash](models/robot-dash.jpg), [round clock](models/clock.jpg), [large props](models/props-large.jpg), [small props](models/props-small.jpg), [hero maps on stand-in shapes](models/hero-pbr-standins.jpg).

## Import a set

1. Save a Studio version first, and stop any playtest.
2. **File → Import**, then select every `.fbx` in one folder. They all go into the import queue.
3. Leave the scale at its default. Hat width should read about 1.7 to 1.9 studs. Click **Import**.
4. In Explorer, check each model:
   - Keep the **MeshPart names** exactly as imported (`Wizard_Hat`, `Apple_BodyArmed`, …). The game finds meshes by name.
   - Each MeshPart should have a **SurfaceAppearance** with Color, Normal, Roughness and Metalness set. The FBX files embed all four. If one is missing, add a SurfaceAppearance and set the maps from the `textures` folder next to the FBX (`<Mesh>_Color.png` and so on).
   - For the meshes with an `_Emissive.png` (armed apple, Shocked bolt, Astronaut hat and pack, Robot hat and boot, Wizard grimoire, sconce embers, clock case, dial and pendulum), also set the SurfaceAppearance's emissive mask. Start **EmissiveStrength** at 1 and tune it against the bloom.
5. Right-click each model, **Save to File**, `.rbxm`, into the matching folder in `assets/models/`. One file per model matches the other folders; a single file holding the whole set also works.
6. Commit the `.rbxm` files, let Rojo sync, and press Play.

Pivot and scale do not need fixing. The game places every mesh from `src/shared/Config/MeshManifest.luau`. If a mesh comes in rotated, the game warns in Output, names it, and keeps the simple parts.

**Check the facing.** Hats and boots should face the way the avatar faces. A mesh turned exactly 180° has the same size, so the warning cannot catch it. If they are backwards, turn every MeshPart in the model half a turn about the model's origin before you save the `.rbxm`: the game keeps whatever rotation is stored there. Models uploaded through Open Cloud always need this, and the files here already have it.

**A grey mesh right after an upload** is usually Studio's cache from before Roblox finished processing the image. Restart Studio before you upload anything again.

## Hero meshes

The hero geometry is locked and only exists as Roblox mesh ids, which the cloud cannot download. The maps are painted from each mesh's known size, and a script puts matching UVs on your own Blender source.

For each of `IgnorancePortalFrame`, `HUBRISPortalFrame`, `DinnerPlateTrapDoor` and `ArenaChandelier`:

```powershell
blender --background --python tools/hero_pbr.py -- --apply E:\path\to\IgnorancePortalFrame.blend
```

- The Blender objects must have the same names as the MeshParts, for example `DinnerPlateTrapDoor` and `DinnerPlateTrapDoor_Gold`.
- It stops if a size does not match the locked mesh, and it never moves a vertex.
- The result is `assets/source/hero/<file>.fbx`. Import it, then save the model over its `.rbxm` in `assets/models/HeroMeshes/`.

The real frames have detail the stand-ins lack, so look at the portal joints and the plate's garland (radius 23 to 29) before keeping them. Keep the old model's anchoring, collision, materials, pivot and neon flames: the import does not carry them.

**Portal joints** are painted only where the mesh is carved: every 1.45 studs from 2.6 on Ignorance, every 1.5 studs from 2.8 on HUBRIS (`courses` in `tools/hero_pbr.py`). Change them if the geometry ever changes.

## Rebuild the models

```powershell
blender --background --python tools/build_styles.py
blender --background --python tools/build_modes.py
blender --background --python tools/build_props.py
blender --background --python tools/build_clock.py
blender --background --python tools/preview_fit.py
python -I tools/mesh_manifest.py
```

Add `-- --only Wizard_Hat` to build one model, or `-- --check` to only validate geometry. Run `mesh_manifest.py` after any shape change and import that model again.

## Animations

The pose layer needs no uploads. To make official AnimationIds later, paste `tools/export_poses.luau` into the Command Bar. It writes 33 KeyframeSequences to `ServerStorage.SlothPoses` and uploads nothing; publish the ones you want from the Animation Editor.

## Avatar Joint Upgrade (AJU)

Roblox replaces R15 avatars' `Motor6D` joints with `AnimationConstraint`, `BallSocketConstraint` and `RigidConstraint` for every game on [February 18, 2027](https://devforum.roblox.com/t/action-required-avatar-joint-upgrade-on-february-18/5011479). Both Rojo projects already turn it on.

- **Live sync can't set it.** Roblox blocks plugins from this property, so Rojo's plugin skips it. `rojo build` does write it. In the synced place, set **StarterPlayer → AvatarJointUpgrade** to **Enabled** by hand once and save. `Default` already means on.
- **After February 18, 2027,** delete `"AvatarJointUpgrade": "Enabled"` from `default.project.json` and `tests.project.json`. Roblox is removing the property, and a later Rojo will refuse to build with it.

Check it with `tools/aju_probe.luau`. Press Play, start a practice match, stay in the client view, paste the file into the Command Bar, then stand, run, swing and roll for 20 seconds.

- [x] **AJU is on.** Every rig, the practice bot included, reports AnimationConstraints and 0 Motor6Ds.
- [x] **Poses show.** With `Workspace.UseFixedSimulation` on, Transform writes only show from `BindToSimulation`, which is what the pose layer uses. "transform" should be near 0, and you should see the free arm and torso move in swings and stances.
- [x] **Reach.** (All six hold within 0.28 studs. The Cymbals and the Hose follow their swings without IK smoothing; for the rest, mid-swing the measured gap peaks near 1 stud for a frame or two, but the hand stays on the weapon in every recorded swing.) Check the "fist" lines for the Hose (both hands) and the Stop Sign first: they have the longest reach and the widest swing. Then check the others. A gap of about 0.3 studs or less should not be noticeable.
- [ ] **If a fist falls short,** run the probe again with `UNLIMITED = true`. If the gap closes, joint limits are the cause: turn off `LimitsEnabled` on that arm's `BallSocketConstraint`s only, in `Equipment.luau`. If it stays, the pose is the cause: ease its `hand` or `mount` offset in `Config/Poses.luau`.
- [x] **Hose while leaning.** IK is solved before the pose layer leans the torso, so `PoseController` aims both fists at where the grips would be without the lean.

## Check in Studio

Checked in Studio on December 23, 2026, on one Windows PC. Boxes still open were not checked.

- [x] **Prediction.** (111 ms simulated ping: the same corrections with it on and off.) Under Server Authority, compare a playtest with `workspace:SetAttribute("PoseLayer", false)` and then `true`. Roblox's guide has each client write joint offsets itself, but does not say whether that can cause corrections on your own character. If you see rubber-banding only with it on, set `enabled = false` in `Config/Poses.luau`.
- [x] Weapon swings: every fist stays on its weapon, and the Hose stays in both hands through its kick.
- [x] Robot roll: the body levels out with both fists ahead, both boots flame backward, and the weapon stays level and off the floor. The helmet hides the avatar's face, on purpose.
- [x] New back items: the grimoire, batteries and cape against bulky torsos, and the cape while running.
- [x] Hats on avatars with big hair or other hats, and boots on slim (Rthro) feet. (Big hair poked through all six, so a Style hat now replaces the player's own hair and hats. Boots now narrow to 40% on slim feet, so a pair no longer merges into one block.)
- [x] Particle looks and brightness at 6 PM, 9 PM and 11 PM, and on a simulated phone at low quality. (Robot dash and Stop Sign swing at all three times and on the phone; the other five weapons at 6 PM and 11 PM on a PC. Not on a real phone.)
- [x] Reduce Motion, switched on in Roblox's own settings menu: no Demon Time camera zoom, no lava haze, fewer embers and no hit flares. The trap door's warning and ROYALE's crumbling ring hold steady on coral instead of flashing.
- [x] Apple: red while falling, gold once it can be picked up. Bolts fly nose first, and the lightning spins smoothly (speed: `shockSpin` in `Config/Tuning.luau`).
- [x] Trap door warning and burst, OBBY embers, and the sconces' position on the portal pillars.
- [ ] Round clock: the first round shows it with its textures, the hands stop on the hour, and the pendulum stays inside its window. Check it on a phone in the device emulator, and at 11 PM. Its size is `share` in `Config/Clock.luau`.
