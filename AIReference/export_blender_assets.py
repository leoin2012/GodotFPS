import argparse
import pathlib
import zipfile

import bpy


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()


def export_blend_to_glb(blend_path: pathlib.Path, output_dir: pathlib.Path) -> None:
    bpy.ops.wm.open_mainfile(filepath=str(blend_path))
    output_path = output_dir / f"{blend_path.stem}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(output_path),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_animations=True,
    )
    print(f"导出完成: {output_path}")


def main() -> None:
    parser = argparse.ArgumentParser(description="将 Animated Low Poly Weapons 的 Blender 源文件批量导出为 Godot 可导入的 GLB。")
    parser.add_argument("zip_path", type=pathlib.Path, help="ALPW_Blender_Source_Files.zip 的路径")
    parser.add_argument("output_dir", type=pathlib.Path, help="GLB 输出目录，建议使用 Godot 项目的 assets/weapons")
    parser.add_argument("--limit", type=int, default=0, help="仅导出前 N 个 .blend，0 表示全部导出")
    args = parser.parse_args()

    args.output_dir.mkdir(parents=True, exist_ok=True)
    extract_dir = args.output_dir / "_blend_source"
    extract_dir.mkdir(parents=True, exist_ok=True)

    with zipfile.ZipFile(args.zip_path, "r") as archive:
        blend_members = [name for name in archive.namelist() if name.lower().endswith(".blend")]
        if args.limit > 0:
            blend_members = blend_members[: args.limit]
        for member in blend_members:
            archive.extract(member, extract_dir)

    for blend_file in sorted(extract_dir.rglob("*.blend")):
        clear_scene()
        export_blend_to_glb(blend_file, args.output_dir)


if __name__ == "__main__":
    main()
