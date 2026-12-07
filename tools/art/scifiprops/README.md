# Convert 3dmodelscc0 Sci-Fi Props from the author archive

Source: https://3dmodelscc0.itch.io/free-cc0-scifi-props (CC0 1.0). Use the original ScifiProps.rar from the author download, not an exported APK. The nine assets are split in separate FBX + PNG subdirectories. Requirements: Python 3.9+, Pillow, Linux libarchive.so.13 and Blender 4.3.2. Run from repository root:

    input='/absolute/path/to/ScifiProps.rar'
    work="$(mktemp -d)"
    python tools/art/scifiprops/extract_rar.py "$input" "$work/unpacked"
    python tools/art/scifiprops/pack_maps.py "$work/unpacked" "$work/pbr"
    blender --background --factory-startup --disable-autoexec -t 3       -P tools/art/scifiprops/export_fbx.py -- "$work/pbr" assets/thirdparty/scifiprops_native

The original mesh data, UVs and polygons are kept; change coordinate basis to Y-up via glTF, center and ground the model, flip green for the DirectX normal, assemble metallic and roughness into shared PBR channels, and combine glass opacity with its tint. No map resize. Native height maps do not contribute to a glTF shader here and remain available in the source archive. Existing Godot .import sidecars set gltf/embedded_image_handling=3 so no external texture duplicates are needed. Material transparency, light and mobile renderer setup can be verified in the dedicated Convés de Suporte mission.
