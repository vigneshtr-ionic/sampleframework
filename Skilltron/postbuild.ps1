# This file serves the purpose of adding dynamically created (JS/CSS) entry points of the webpack
# to the PresentationLayer.csproj

$invocation = (Get-Variable MyInvocation).Value
$currentdirectorypath = Split-Path $invocation.MyCommand.Path
$projectfilepath =  $currentdirectorypath+"\PresentationLayer.csproj"
$outjspath = "output\js"
$outcsspath = "output\css"
$absolutejspath =  $currentdirectorypath+"\"+$outjspath
$jsfilename = Get-ChildItem $absolutejspath|select -Property Name -ExpandProperty Name|where -Property Name -match '.js$'
$xmlfile = [XML](Get-Content $projectfilepath)
Foreach ($jsrecord in $jsfilename)
{
$newbooknode = $xmlfile.Project.ItemGroup.AppendChild($xmlfile.CreateElement("Content"))
$newbooknode.SetAttribute("Include",$outjspath+"\$jsrecord")| Out-Null
}
$xmlfile.save($projectfilepath)
$absolutecsspath =  $currentdirectorypath+"\"+$outcsspath
$cssfilename = Get-ChildItem $absolutecsspath|select -Property Name -ExpandProperty Name|where -Property Name -match '.css$'
Foreach ($cssrecord in $cssfilename)
{
$newbooknode = $xmlfile.Project.ItemGroup.AppendChild($xmlfile.CreateElement("Content"))
$newbooknode.SetAttribute("Include",$outcsspath+"\$cssrecord")| Out-Null
}
$xmlfile.save($projectfilepath)