# 디펜더 개발모드: 개발 폴더를 Defender 검사에서 빼고(on) 되돌린다(off). 실시간 보호 자체는 끄지 않는다.
# 이 스크립트가 넣은 것만 added.txt에 적고, off는 그것만 뺀다. 원래 있던 제외 항목은 건드리지 않는다.
# Windows 기본 PowerShell 5.1에서 돈다. 한글 때문에 UTF-8 BOM으로 저장해야 한다.
param(
  [ValidateSet('on','off','status','list')][string]$Mode='status',
  [string]$UserHome=$env:USERPROFILE,   # 관리자 계정이 따로 있는 PC에서도 원래 사용자의 폴더를 쓰려고 넘긴다
  [switch]$NoPause,
  [string]$Log
)
$ErrorActionPreference='Stop'
$state=Join-Path $PSScriptRoot 'added.txt'
$extra=Join-Path $PSScriptRoot 'extra.txt'

function Read-Lines($file){ if(Test-Path -LiteralPath $file){ Get-Content -LiteralPath $file -Encoding UTF8 | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') } } }
function Test-Dev($p){ foreach($m in '.git','package.json','pyproject.toml','Cargo.toml','go.mod'){ if(Test-Path -LiteralPath (Join-Path $p $m)){ return $true } }; return $false }

function Get-Wanted {
  $local=Join-Path $UserHome 'AppData\Local'
  # Claude 작업·기록, node 캐시, 개발 도구
  $want=@("$local\Temp\claude","$local\Temp\node-compile-cache","$UserHome\.claude\projects","$UserHome\.claude\session-env","$env:ProgramFiles\nodejs","$env:ProgramFiles\Git")
  # 홈 바로 아래 폴더 중 그 안이나 한 단계 아래에 프로젝트 표시가 있는 것
  $skip='AppData','Desktop','Documents','Downloads','Pictures','Music','Videos','Favorites','Links','Contacts','Searches','Saved Games','node_modules','npm-cache'
  foreach($d in Get-ChildItem -LiteralPath $UserHome -Directory){
    if($d.LinkType -or $skip -contains $d.Name -or $d.Name -like 'OneDrive*' -or $d.Name -like '.*'){ continue }
    $hit=Test-Dev $d.FullName
    if(-not $hit){ foreach($c in Get-ChildItem -LiteralPath $d.FullName -Directory -ErrorAction SilentlyContinue){ if(Test-Dev $c.FullName){ $hit=$true; break } } }
    if($hit){ $want+=$d.FullName }
  }
  foreach($p in Read-Lines $extra){
    $p=$p.TrimEnd('\')
    if($p -notmatch '^[A-Za-z]:\\[^\\*?]' -or $p -match '[*?]'){ Write-Host "extra.txt에서 건너뜀(드라이브 전체·와일드카드·상대 경로는 안 됨): $p" -ForegroundColor Yellow; continue }
    $want+=$p
  }
  $want | Where-Object { Test-Path -LiteralPath $_ } | Sort-Object -Unique
}

if($Mode -eq 'list'){ Get-Wanted; exit 0 }   # 무엇을 뺄지 미리 보기. 관리자 권한이 필요 없다

$me=[Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if(-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){
  $a="-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Mode $Mode -UserHome `"$UserHome`""
  if($NoPause){ $a+=' -NoPause' }; if($Log){ $a+=" -Log `"$Log`"" }
  $style='Normal'; if($NoPause){ $style='Hidden' }
  $p=Start-Process powershell.exe -Verb RunAs -WindowStyle $style -ArgumentList $a -PassThru -Wait
  exit $p.ExitCode
}

$code=0
if($Log){ Start-Transcript -Path $Log -Force | Out-Null }
try {
  $st=Get-MpComputerStatus
  if("$($st.AMRunningMode)" -notmatch 'Normal'){ throw "이 PC의 백신은 Defender가 아닌 것 같습니다 (상태: $($st.AMRunningMode)). 쓰는 백신에서 직접 제외하세요." }
  $mine=@(Read-Lines $state)
  $now=@((Get-MpPreference).ExclusionPath | Where-Object { $_ })

  if($Mode -eq 'on'){
    $new=@(Get-Wanted | Where-Object { $now -notcontains $_ })
    if($new.Count){
      # 먼저 적고 나서 넣는다: 중간에 실패해도 off로 되돌릴 수 있게
      @($mine+$new | Sort-Object -Unique) | Set-Content -LiteralPath $state -Encoding UTF8
      Add-MpPreference -ExclusionPath $new
      $after=@((Get-MpPreference).ExclusionPath); $miss=@($new | Where-Object { $after -notcontains $_ })
      if($miss.Count){ throw "$($miss.Count)개가 적용되지 않았습니다. 회사 정책으로 관리되는 PC라면 관리자에게 요청하세요." }
    }
    Write-Host "켜짐: 개발 폴더를 검사에서 뺐습니다 (새로 $($new.Count)개)" -ForegroundColor Green
  }
  elseif($Mode -eq 'off'){
    $del=@($mine | Where-Object { $now -contains $_ })
    if($del.Count){
      Remove-MpPreference -ExclusionPath $del
      $after=@((Get-MpPreference).ExclusionPath); $left=@($del | Where-Object { $after -contains $_ })
      if($left.Count){ throw "$($left.Count)개를 되돌리지 못했습니다." }
    }
    if(Test-Path -LiteralPath $state){ Remove-Item -LiteralPath $state }
    Write-Host "꺼짐: 다시 전부 검사합니다 ($($del.Count)개 되돌림)" -ForegroundColor Yellow
  }
  Write-Host "`n지금 검사에서 빠진 폴더:"
  (Get-MpPreference).ExclusionPath | ForEach-Object { Write-Host "  $_" }
  Write-Host "`n실시간 보호: $($st.RealTimeProtectionEnabled)"
} catch { $code=1; Write-Host "실패: $_" -ForegroundColor Red }
finally { if($Log){ Stop-Transcript | Out-Null } }
if(-not $NoPause){ Read-Host "`nEnter를 누르면 닫힙니다" | Out-Null }
exit $code
