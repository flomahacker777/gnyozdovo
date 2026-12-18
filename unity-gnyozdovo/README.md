# Гнёздово — Unity migration scaffold

This project has not been opened, compiled or rendered in Unity. No Unity APK exists yet. The Godot APK is a different product. Start with Assets/Editor/WorldBuilder.cs, runtime scripts and zones_progress.json. Geometry beyond the two focus areas is deliberately left at the debug-outline stage. Buildings in the focus areas still need verified bespoke architecture. The current scaffold does not meet the photographic quality gate.

1. Upload this directory as the root of a GitHub repository, including Assets, Packages, ProjectSettings and .github.
2. Install Unity Hub and Unity 6000.0.40f1 with Android Build Support, then activate a valid Personal license through your Unity account.
3. Follow https://game.ci/docs/github/activation/ for the license type your account supports, and configure UNITY_LICENSE, UNITY_EMAIL and UNITY_PASSWORD as repository secrets. Never commit credentials or license files.
4. Open Actions → Android APK → Run workflow. A valid license and compatible runner are required, so a first compilation may need fixes.
5. Download gnezdovo-android from the successful workflow artifacts and install gnezdovo-debug.apk on Android.

In the editor use Gnezdovo → Generate two reference zones, then inspect the scene. The Bake reference lighting command performs a real Unity bake. Game CI requests a bake before export. Neither bake has run in this workspace.

The downloaded assets are included locally. FBX materials require URP inspection. Canopies use cards rendered from the CC0 source tree. Near LOD includes the trunk and three cards, medium uses three cards, distant uses a single card. Species fidelity and card orientation require visual review. Addressables is a pinned dependency, but addressable scene streaming is not implemented. Use of these unfinished features is recorded rather than presented as completed.

## Gnezdovo Seasons

The scene generator integrates the seasonal materials and exterior lights. Use the in-game snow button or F2 to switch to winter. The twilight button is in photo mode. Turn on rain to thicken the haze. See TASK_STATE.md for verification and remaining visual work.
