[gd_scene load_steps=8 format=3]

[ext_resource type="Script" path="res://scripts/world/aurelia.gd" id="1"]
[ext_resource type="PackedScene" path="res://scenes/player/player.tscn" id="2"]
[ext_resource type="Script" path="res://scripts/world/ground_detail.gd" id="3"]
[ext_resource type="Script" path="res://scripts/combat/combat.gd" id="4"]
[ext_resource type="Script" path="res://scripts/world/islands.gd" id="5"]
[ext_resource type="Script" path="res://scripts/ship/ship.gd" id="6"]
[ext_resource type="Script" path="res://scripts/world/resources.gd" id="7"]

[node name="FirstEnvironment" type="Node3D"]
script = ExtResource("1")

[node name="Player" parent="." instance=ExtResource("2")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.1, 0)

[node name="GroundDetail" type="Node3D" parent="."]
script = ExtResource("3")

[node name="Combat" type="Node3D" parent="."]
script = ExtResource("4")

[node name="Islands" type="Node3D" parent="."]
script = ExtResource("5")

[node name="Ship" type="Node3D" parent="."]
script = ExtResource("6")

[node name="Resources" type="Node3D" parent="."]
script = ExtResource("7")
