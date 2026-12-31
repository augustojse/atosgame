# Free resources for each part of development

Last checked: 2026-12-31. Check the licence again on the download page before you
add a file, and record it in `assets/LICENSES.md`. Nothing here is installed yet.

| Area | Free choice | Licence or condition |
|---|---|---|
| Engine | Godot 4.8 (`docs/architecture/adr-0001*`) | MIT |
| 3D modelling and rigging | [Blender](https://www.blender.org) | GPL tool; your models stay yours |
| Low poly models | [Quaternius](https://quaternius.com), [Kenney](https://kenney.nl), [KayKit](https://kaylousberg.itch.io) | CC0 packs; check each pack |
| Textures and sky | [Poly Haven](https://polyhaven.com), [ambientCG](https://ambientcg.com) | CC0 |
| Animation | CC0 animations in Quaternius packs; procedural animation in code | Best fit for a public repository |
| Animation (not in the public repo) | [Mixamo](https://www.mixamo.com) | Free in sold games; raw files must not be shared ([Adobe community FAQ](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400), not the official terms) |
| AI image to 3D | [TRELLIS.2](https://github.com/microsoft/TRELLIS.2) | MIT; needs an NVIDIA GPU with about 24 GB ([comparison](https://image3d.io/compare/hunyuan3d-2-1-vs-trellis-2-2026/)) |
| Sound effects | Kenney audio, [Freesound](https://freesound.org) with the CC0 filter | CC0 |
| AI music | [ACE-Step 1.5](https://github.com/ace-step/ACE-Step-1.5) | MIT ([licence table](https://money-lab.app/blog/open-source-ai-models-commercial-use-licence-table-2026)); check that output copies no known song |
| Fonts | [Google Fonts](https://fonts.google.com) | Mostly OFL; check each font |
| Multiplayer | Godot built-in networking; [netfox.noray](https://godotengine.org/asset-library/asset/2376) or [Epic Online Services plugin](https://godotengine.org/asset-library/asset/2453) to connect players | Player host, no server cost. Review code and terms first |
| Automatic tests | GitHub Actions | Free for public repositories; a monthly limit if private |
| Profiling | Godot profiler, [RenderDoc](https://renderdoc.org) | Free |
| Test builds | [itch.io](https://itch.io) | Free |

## Do not use

- **Hunyuan3D**: its licence excludes the EU, the UK and South Korea, and the game
  will be sold.
- **MusicGen weights**: non-commercial (CC BY-NC).

The rows for CC0 packs, fonts, profiling, tests and test builds come from general
knowledge, not from a check on 2026-12-31.
