# 디펜더 개발모드

개발할 때 Windows Defender가 CPU를 많이 쓰면, 개발 폴더만 검사에서 빼고 끝나면 되돌리는 스크립트입니다. 실시간 보호는 끄지 않습니다.

Claude Code 같은 에이전트가 타입 검사, 테스트, 빌드를 동시에 돌리면 파일이 쏟아지고, 디펜더가 그 파일을 열 때마다 검사해서 느려집니다.

## 설치

PowerShell을 열고 실행합니다. 비공개 레포라 [GitHub CLI](https://cli.github.com) 로그인(`gh auth login`)이 먼저 필요합니다.

```powershell
gh repo clone KORThomasJeong/defender-dev-mode "$HOME\defender-dev-mode"
powershell -ExecutionPolicy Bypass -File "$HOME\defender-dev-mode\install.ps1"
```

바탕화면에 바로가기가 두 개 생깁니다. 관리자 권한을 묻는 창이 뜨면 "예"를 누릅니다.

| 바로가기 | 하는 일 |
|---|---|
| 디펜더 개발모드 켜기 | 개발 폴더를 검사에서 뺍니다. 새 프로젝트를 만들면 한 번 더 누릅니다. |
| 디펜더 개발모드 끄기 | 이 스크립트가 뺀 것만 되돌립니다. 원래 있던 제외 항목은 그대로 둡니다. |

켜 둔 상태는 PC를 다시 켜도 유지됩니다.

## 검사에서 빠지는 폴더

- 홈 폴더 바로 아래에서 `.git`, `package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod` 중 하나가 있는 폴더 (한 단계 아래까지 찾습니다)
- Claude Code 스크래치패드와 대화 기록: `%LOCALAPPDATA%\Temp\claude`, `~\.claude\projects`, `~\.claude\session-env`
- node 캐시와 도구: `%LOCALAPPDATA%\Temp\node-compile-cache`, `C:\Program Files\nodejs`, `C:\Program Files\Git`
- `~\Scripts\defender-dev\extra.txt`에 적은 폴더 (예: `D:\dev`)

켜기 전에 목록만 보려면:

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\Scripts\defender-dev\defender-dev.ps1" -Mode list
```

## 업데이트와 제거

```powershell
# 업데이트
git -C "$HOME\defender-dev-mode" pull
powershell -ExecutionPolicy Bypass -File "$HOME\defender-dev-mode\install.ps1"

# 제거 (제외도 함께 되돌립니다)
powershell -ExecutionPolicy Bypass -File "$HOME\defender-dev-mode\install.ps1" -Uninstall
```

## 주의

- 켜 둔 동안 위 폴더의 파일은 검사되지 않습니다. 출처가 불확실한 파일은 다운로드 폴더에 두세요.
- 다른 백신을 쓰는 PC에서는 동작하지 않고 안내만 나옵니다.
- 회사가 관리하는 PC에서는 정책 때문에 적용되지 않을 수 있습니다. 회사 보안 규정을 먼저 확인하세요.
