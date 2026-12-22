#Requires AutoHotkey v2.0
#SingleInstance Force

^d::Run "explorer.exe", EnvGet("USERPROFILE") "\Downloads"
