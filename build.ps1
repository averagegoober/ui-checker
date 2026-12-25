$ErrorActionPreference="Stop"
$dir=$PSScriptRoot
function ConvertTo-PluginNode($name,$class,$children) {
    $s=Get-Content -Raw -Encoding UTF8 -LiteralPath "$dir/src/$name.luau"
    $label=if ($name -eq "Main") {"UI Checker"} else {$name}
    $escaped=[System.Security.SecurityElement]::Escape($s)
    return "<Item class='$class' referent='RBX$name'><Properties><string name='Name'>$label</string><ProtectedString name='Source'>$escaped</ProtectedString></Properties>$children</Item>"
}
$nodes=foreach($file in Get-ChildItem "$dir/src/*.luau"){
    if($file.BaseName -ne "Main"){ConvertTo-PluginNode $file.BaseName "ModuleScript" ""}
}
$root=ConvertTo-PluginNode "Main" "Script" ($nodes -join " ")
$model="<roblox version='4'><External>null</External><External>nil</External>$root</roblox>"
$xml=[xml]$model
if ($xml.roblox.Item.Item.Count -ne $nodes.Count){throw "Invalid model"}
[IO.File]::WriteAllText("$dir/UI Checker.rbxmx",$model,[Text.UTF8Encoding]::new($false))
Write-Output "UI Checker verified"
