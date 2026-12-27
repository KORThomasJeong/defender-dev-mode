# 설치: 스크립트를 ~\Scripts\defender-dev에 두고 바탕화면 바로가기를 만든다. 다시 실행하면 업데이트된다.
# 제거: install.ps1 -Uninstall
param([switch]$Uninstall,[string]$Desktop=[Environment]::GetFolderPath('Desktop'))
$ErrorActionPreference='Stop'
$dir=Join-Path $env:USERPROFILE 'Scripts\defender-dev'
$links=@{ '디펜더 개발모드 켜기'=@('on',101); '디펜더 개발모드 끄기'=@('off',100) }

if($Uninstall){
  if(Test-Path "$dir\defender-dev.ps1"){
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$dir\defender-dev.ps1" -Mode off -NoPause
    if($LASTEXITCODE){ throw '제외를 되돌리지 못해 제거를 멈췄습니다. "디펜더 개발모드 끄기"를 눌러 이유를 확인하세요.' }
  }
  foreach($n in $links.Keys){ $f=Join-Path $Desktop "$n.lnk"; if(Test-Path -LiteralPath $f){ Remove-Item -LiteralPath $f } }
  foreach($f in 'defender-dev.ps1','added.txt'){ if(Test-Path "$dir\$f"){ Remove-Item "$dir\$f" } }
  Write-Host '제거했습니다. extra.txt는 남겨 뒀습니다.' -ForegroundColor Green; return
}

New-Item -ItemType Directory -Force $dir | Out-Null
Copy-Item "$PSScriptRoot\defender-dev.ps1" $dir -Force
if(-not (Test-Path "$dir\extra.txt")){ Copy-Item "$PSScriptRoot\extra.example.txt" "$dir\extra.txt" }
# 첫 판은 added.json에 적었다
if((Test-Path "$dir\added.json") -and -not (Test-Path "$dir\added.txt")){
  $old=Get-Content "$dir\added.json" -Raw -Encoding UTF8 | ConvertFrom-Json
  $old | ForEach-Object { $_ } | Set-Content "$dir\added.txt" -Encoding UTF8
  Remove-Item "$dir\added.json"
}
$w=New-Object -ComObject WScript.Shell
foreach($n in $links.Keys){
  $l=$w.CreateShortcut((Join-Path $Desktop "$n.lnk"))
  $l.TargetPath="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
  $l.Arguments="-NoProfile -ExecutionPolicy Bypass -File `"$dir\defender-dev.ps1`" -Mode $($links[$n][0])"
  $l.IconLocation="$env:SystemRoot\System32\imageres.dll,$($links[$n][1])"; $l.WorkingDirectory=$dir; $l.Save()
}
Write-Host "설치했습니다. 바탕화면의 '디펜더 개발모드 켜기'를 누르면 시작됩니다." -ForegroundColor Green
Write-Host "홈 폴더 밖의 개발 폴더는 여기에 적으세요: $dir\extra.txt"
