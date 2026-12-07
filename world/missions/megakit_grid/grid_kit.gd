extends RefCounted
## Original Quaternius Standard GLTFs; one texture set per original kit.
## Per-zone instancing retains imported materials and avoids hundreds of drawables.

const PARTS := {
	&"Column_Astra": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Astra.gltf"),
	&"Column_Pipes": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Pipes.gltf"),
	&"Column_Round": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Round.gltf"),
	&"Column_Simple": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Simple.gltf"),
	&"Door_DarkMetal": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_DarkMetal.gltf"),
	&"Door_Frame_Square": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_Frame_Square.gltf"),
	&"Door_Frame_SquareTall": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_Frame_SquareTall.gltf"),
	&"Platform_CenterPlate": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_CenterPlate.gltf"),
	&"Platform_DarkPlates": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_DarkPlates.gltf"),
	&"Platform_Metal2": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Metal2.gltf"),
	&"Platform_Simple": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Simple.gltf"),
	&"Platform_Simple2": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Simple2.gltf"),
	&"Platform_Squares": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Squares.gltf"),
	&"Platform_Window_Wide": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Window_Wide.gltf"),
	&"Platform_X": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_X.gltf"),
	&"Prop_AccessPoint": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_AccessPoint.gltf"),
	&"Prop_Barrel_Large": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Barrel_Large.gltf"),
	&"Prop_Chest": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Chest.gltf"),
	&"Prop_Computer": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Computer.gltf"),
	&"Prop_Crate3": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Crate3.gltf"),
	&"Prop_Crate4": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Crate4.gltf"),
	&"Prop_ItemHolder": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_ItemHolder.gltf"),
	&"Prop_Light_Small": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Light_Small.gltf"),
	&"Prop_Light_Wide": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Light_Wide.gltf"),
	&"Prop_Vent_Big": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Vent_Big.gltf"),
	&"BottomMetal_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomMetal_Straight.gltf"),
	&"TopCables_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopCables_Straight.gltf"),
	&"TopPlastic_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopPlastic_Straight.gltf"),
	&"TopSimple_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopSimple_Straight.gltf"),
	&"TopWindow_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopWindow_Straight.gltf"),
	&"WallAstra_Straight_Flat": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Straight_Flat.gltf"),
	&"WallBand_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallBand_Straight.gltf"),
	&"WallWindow_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Straight.gltf"),
	&"BottomMetal_Corner_Square_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomMetal_Corner_Square_Inner.gltf"),
	&"BottomSimple_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomSimple_Corner_Round_Inner.gltf"),
	&"BottomSimple_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomSimple_Straight.gltf"),
	&"Column_Hollow": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Hollow.gltf"),
	&"Column_Large_Straight": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_Large_Straight.gltf"),
	&"Column_MetalSupport": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_MetalSupport.gltf"),
	&"Column_MetalSupport_Curve": preload("res://assets/thirdparty/quaternius_megakit/Columns/Column_MetalSupport_Curve.gltf"),
	&"Decal_0": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_0.gltf"),
	&"Decal_1": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_1.gltf"),
	&"Decal_2": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_2.gltf"),
	&"Decal_3": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_3.gltf"),
	&"Decal_4": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_4.gltf"),
	&"Decal_5": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_5.gltf"),
	&"Decal_6": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_6.gltf"),
	&"Decal_7": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_7.gltf"),
	&"Decal_8": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_8.gltf"),
	&"Decal_9": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_9.gltf"),
	&"Decal_A": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_A.gltf"),
	&"Decal_Dashes": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Dashes.gltf"),
	&"Decal_K": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_K.gltf"),
	&"Decal_Line_90": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_90.gltf"),
	&"Decal_Line_90_Round": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_90_Round.gltf"),
	&"Decal_Line_90_Round_Large": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_90_Round_Large.gltf"),
	&"Decal_Line_Bend1_L": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_Bend1_L.gltf"),
	&"Decal_Line_Bend1_R": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_Bend1_R.gltf"),
	&"Decal_Line_Bend2_L": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_Bend2_L.gltf"),
	&"Decal_Line_Bend2_R": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_Bend2_R.gltf"),
	&"Decal_Line_Straight": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Line_Straight.gltf"),
	&"Decal_Logo": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Logo.gltf"),
	&"Decal_Logo_Letters": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Logo_Letters.gltf"),
	&"Decal_Logo_Small": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Logo_Small.gltf"),
	&"Decal_Sign": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Sign.gltf"),
	&"Decal_V": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_V.gltf"),
	&"Decal_X": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_X.gltf"),
	&"Decal_XSign": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_XSign.gltf"),
	&"Decal_Z": preload("res://assets/thirdparty/quaternius_megakit/Decals/Decal_Z.gltf"),
	&"Door_Frame_A": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_Frame_A.gltf"),
	&"Door_Frame_Square_Blocked": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_Frame_Square_Blocked.gltf"),
	&"Door_Metal": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_Metal.gltf"),
	&"Door_Simple": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Door_Simple.gltf"),
	&"Platform_3Plates": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_3Plates.gltf"),
	&"Platform_Metal": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Metal.gltf"),
	&"Platform_Round1": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Round1.gltf"),
	&"Platform_Window_Thin": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Window_Thin.gltf"),
	&"Prop_Cable_1": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Cable_1.gltf"),
	&"Prop_Cable_3": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Cable_3.gltf"),
	&"Prop_Clamp": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Clamp.gltf"),
	&"Prop_Fan_Small": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Fan_Small.gltf"),
	&"Prop_Fan_Small_Propeller": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Fan_Small_Propeller.gltf"),
	&"Prop_Light_Corner": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Light_Corner.gltf"),
	&"Prop_Light_Floor": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Light_Floor.gltf"),
	&"Prop_PipeHolder": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_PipeHolder.gltf"),
	&"Prop_Vent_Small": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Vent_Small.gltf"),
	&"Prop_Vent_Wide": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Vent_Wide.gltf"),
	&"ShortWall_AccentStrip_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_AccentStrip_Straight.gltf"),
	&"ShortWall_DarkMetal2_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_DarkMetal2_Straight.gltf"),
	&"ShortWall_DarkPlastic_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_DarkPlastic_Corner_Outer.gltf"),
	&"ShortWall_Metal2_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Metal2_Straight.gltf"),
	&"ShortWall_MetalPlates_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_MetalPlates_Corner_Inner.gltf"),
	&"ShortWall_Triangles_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Triangles_Straight.gltf"),
	&"ShortWall_WhitePlate2_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_WhitePlate2_Straight.gltf"),
	&"TopAstra_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopAstra_Straight.gltf"),
	&"TopCables_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopCables_Corner_Round_Outer.gltf"),
	&"TopCables_Corner_Square_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopCables_Corner_Square_Inner.gltf"),
	&"TopCables_Straight_Hanging": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopCables_Straight_Hanging.gltf"),
	&"TopPlastic_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopPlastic_Corner_Round_Outer.gltf"),
	&"TopWindow_Corner_Curve_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopWindow_Corner_Curve_Inner.gltf"),
	&"TopWindow_Corner_Curve_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopWindow_Corner_Curve_Outer.gltf"),
	&"WallAstra_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Straight.gltf"),
	&"WallAstra_Straight_Broken": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Straight_Broken.gltf"),
	&"WallAstra_Straight_Divided": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Straight_Divided.gltf"),
	&"WallAstra_Straight_Flat_Window": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Straight_Flat_Window.gltf"),
	&"WallAstra_Straight_Window": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Straight_Window.gltf"),
	&"WallBand_Straight_Broken": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallBand_Straight_Broken.gltf"),
	&"WallWindow_Cap_A": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Cap_A.gltf"),
	&"WallWindow_Cap_B": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Cap_B.gltf"),
	&"BottomMetal_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomMetal_Corner_Round_Inner.gltf"),
	&"BottomMetal_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomMetal_Corner_Round_Outer.gltf"),
	&"BottomMetal_Corner_Square_Outer_1": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomMetal_Corner_Square_Outer_1.gltf"),
	&"BottomMetal_Corner_Square_Outer_2": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomMetal_Corner_Square_Outer_2.gltf"),
	&"BottomSimple_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomSimple_Corner_Round_Outer.gltf"),
	&"BottomSimple_Corner_Square_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomSimple_Corner_Square_Inner.gltf"),
	&"BottomSimple_Corner_Square_Outer_1": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomSimple_Corner_Square_Outer_1.gltf"),
	&"BottomSimple_Corner_Square_Outer_2": preload("res://assets/thirdparty/quaternius_megakit/Walls/BottomSimple_Corner_Square_Outer_2.gltf"),
	&"Platform_CenterPlate_Curve": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_CenterPlate_Curve.gltf"),
	&"Platform_DarkPlates_Curves": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_DarkPlates_Curves.gltf"),
	&"Platform_Metal2_Curve": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Metal2_Curve.gltf"),
	&"Platform_Metal_Curve": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Metal_Curve.gltf"),
	&"Platform_Rails_2": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Rails_2.gltf"),
	&"Platform_Rails_4": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Rails_4.gltf"),
	&"Platform_Rails_4Wide": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Rails_4Wide.gltf"),
	&"Platform_Rails_4WideTall": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Rails_4WideTall.gltf"),
	&"Platform_Ramp_2": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Ramp_2.gltf"),
	&"Platform_Ramp_2Short": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Ramp_2Short.gltf"),
	&"Platform_Ramp_4": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Ramp_4.gltf"),
	&"Platform_Ramp_4Wide": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Ramp_4Wide.gltf"),
	&"Platform_Simple2_Curve": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Simple2_Curve.gltf"),
	&"Platform_Simple_Curve": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Simple_Curve.gltf"),
	&"Platform_Squares_Curve": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Squares_Curve.gltf"),
	&"Platform_Stairs_2": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Stairs_2.gltf"),
	&"Platform_Stairs_4": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Stairs_4.gltf"),
	&"Platform_Stairs_4Wide": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Stairs_4Wide.gltf"),
	&"Platform_Stairs_4WideTall": preload("res://assets/thirdparty/quaternius_megakit/Platforms/Platform_Stairs_4WideTall.gltf"),
	&"Prop_Rail_2": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_2.gltf"),
	&"Prop_Rail_3": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_3.gltf"),
	&"Prop_Rail_4": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_4.gltf"),
	&"Prop_Rail_Incline_Long_L": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_Incline_Long_L.gltf"),
	&"Prop_Rail_Incline_Long_R": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_Incline_Long_R.gltf"),
	&"Prop_Rail_Incline_Short_L": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_Incline_Short_L.gltf"),
	&"Prop_Rail_Incline_Short_R": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_Incline_Short_R.gltf"),
	&"Prop_Rail_Round_Big": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_Round_Big.gltf"),
	&"Prop_Rail_Round_Small": preload("res://assets/thirdparty/quaternius_megakit/Props/Prop_Rail_Round_Small.gltf"),
	&"ShortWall_AccentStrip_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_AccentStrip_Corner_Inner.gltf"),
	&"ShortWall_AccentStrip_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_AccentStrip_Corner_Outer.gltf"),
	&"ShortWall_Band2_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Band2_Corner_Inner.gltf"),
	&"ShortWall_Band2_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Band2_Corner_Outer.gltf"),
	&"ShortWall_Band2_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Band2_Straight.gltf"),
	&"ShortWall_DarkMetal2_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_DarkMetal2_Corner_Inner.gltf"),
	&"ShortWall_DarkMetal2_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_DarkMetal2_Corner_Outer.gltf"),
	&"ShortWall_DarkPlastic_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_DarkPlastic_Corner_Inner.gltf"),
	&"ShortWall_DarkPlastic_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_DarkPlastic_Straight.gltf"),
	&"ShortWall_Metal2_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Metal2_Corner_Inner.gltf"),
	&"ShortWall_Metal2_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Metal2_Corner_Outer.gltf"),
	&"ShortWall_MetalPlates_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_MetalPlates_Corner_Outer.gltf"),
	&"ShortWall_MetalPlates_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_MetalPlates_Straight.gltf"),
	&"ShortWall_Simple1_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Simple1_Corner_Inner.gltf"),
	&"ShortWall_Simple1_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Simple1_Corner_Outer.gltf"),
	&"ShortWall_Simple1_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Simple1_Straight.gltf"),
	&"ShortWall_Simple2_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Simple2_Corner_Inner.gltf"),
	&"ShortWall_Simple2_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Simple2_Corner_Outer.gltf"),
	&"ShortWall_Simple2_Straight": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Simple2_Straight.gltf"),
	&"ShortWall_Triangles_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Triangles_Corner_Inner.gltf"),
	&"ShortWall_Triangles_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_Triangles_Corner_Outer.gltf"),
	&"ShortWall_WhitePlate2_Corner_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_WhitePlate2_Corner_Inner.gltf"),
	&"ShortWall_WhitePlate2_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/ShortWall_WhitePlate2_Corner_Outer.gltf"),
	&"TopAstra_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopAstra_Corner_Round_Inner.gltf"),
	&"TopAstra_Curve_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopAstra_Curve_Round_Outer.gltf"),
	&"TopCables_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopCables_Corner_Round_Inner.gltf"),
	&"TopCables_Corner_Square_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopCables_Corner_Square_Outer.gltf"),
	&"TopPlastic_Corner_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopPlastic_Corner_Outer.gltf"),
	&"TopPlastic_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopPlastic_Corner_Round_Inner.gltf"),
	&"TopSimple_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopSimple_Corner_Round_Inner.gltf"),
	&"TopSimple_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/TopSimple_Corner_Round_Outer.gltf"),
	&"WallAstra_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Corner_Round_Inner.gltf"),
	&"WallAstra_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Corner_Round_Outer.gltf"),
	&"WallAstra_Corner_Square_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Corner_Square_Inner.gltf"),
	&"WallAstra_Corner_Square_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallAstra_Corner_Square_Outer.gltf"),
	&"WallBand_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallBand_Corner_Round_Inner.gltf"),
	&"WallBand_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallBand_Corner_Round_Outer.gltf"),
	&"WallBand_Corner_Square_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallBand_Corner_Square_Inner.gltf"),
	&"WallBand_Corner_Square_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallBand_Corner_Square_Outer.gltf"),
	&"WallWindow_Corner_Round_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Corner_Round_Inner.gltf"),
	&"WallWindow_Corner_Round_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Corner_Round_Outer.gltf"),
	&"WallWindow_Corner_Square_Inner": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Corner_Square_Inner.gltf"),
	&"WallWindow_Corner_Square_Outer": preload("res://assets/thirdparty/quaternius_megakit/Walls/WallWindow_Corner_Square_Outer.gltf"),
}

var placed: Dictionary = {}
var _profiles: Dictionary = {}
var _groups: Dictionary = {}


func fit(zone: Node3D, id: StringName, at: Vector3, extent: Vector3, yaw: float = 0.0) -> void:
	if not _profiles.has(id):
		_measure(id)
	var profile: Dictionary = _profiles[id]
	var units: AABB = profile.bounds
	var ratio := extent / units.size.max(Vector3.ONE * 0.001)
	var center := Vector3(units.get_center().x, units.position.y, units.get_center().z)
	var scaled := Transform3D(Basis.from_scale(ratio), -center * ratio)
	var pivot := Transform3D(Basis(Vector3.UP, yaw), at)
	if not _groups.has(zone):
		_groups[zone] = {}
	var bucket: Dictionary = _groups[zone]
	for piece: Dictionary in profile.meshes:
		var model: Mesh = piece.mesh
		var hash := model.get_instance_id()
		if not bucket.has(hash):
			bucket[hash] = {"id": id, "mesh": model, "placements": []}
		var placements: Array = bucket[hash].placements
		placements.append(pivot * scaled * (piece.transform as Transform3D))
	placed[id] = int(placed.get(id, 0)) + 1


func _measure(id: StringName) -> void:
	var shell := PARTS[id] as PackedScene
	var root := shell.instantiate() as Node3D
	var meshes: Array[Dictionary] = []
	var candidates: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		candidates.push_front(root)
	var total := AABB()
	for candidate: Node in candidates:
		var source := candidate as MeshInstance3D
		if source.mesh == null:
			continue
		var pose := source.transform
		var ancestor := source.get_parent() as Node3D
		while ancestor != null:
			pose = ancestor.transform * pose
			ancestor = ancestor.get_parent() as Node3D
		var box := pose * source.get_aabb()
		total = box if meshes.is_empty() else total.merge(box)
		meshes.append({"mesh": source.mesh, "transform": pose})
	root.free()
	assert(not meshes.is_empty(), "MegaKit sem malha: %s" % id)
	_profiles[id] = {"bounds": total, "meshes": meshes}


func flush() -> void:
	for zone: Node3D in _groups:
		for group: Dictionary in (_groups[zone] as Dictionary).values():
			var placement: Array = group.placements
			var cloud := MultiMesh.new()
			cloud.transform_format = MultiMesh.TRANSFORM_3D
			cloud.mesh = group.mesh
			cloud.instance_count = placement.size()
			for i: int in placement.size():
				cloud.set_instance_transform(i, placement[i])
			var shell := MultiMeshInstance3D.new()
			shell.name = String(group.id)
			shell.set_meta(&"kit_module", group.id)
			shell.multimesh = cloud
			shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			zone.add_child(shell, true)
	_groups.clear()
