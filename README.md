# AI Arena

> 자연어로 전략을 입력하면 AI가 대신 싸워주는 2D 대전 게임

**Godot 4 · FastAPI · WebSocket · Claude API**

---

## 플레이

**[itch.io에서 바로 플레이 →](https://jungsoostudio.itch.io/ai-arena)**

---

## 소개

```
"원거리에서 마법으로 견제하다가 상대 MP가 낮아지면 돌진해"
```

이 문장 하나가 AI의 실시간 전투 전략이 됩니다.

유저는 자연어로 전략을 입력하고, 두 AI가 그 전략대로 2D 아레나에서 싸웁니다.
전략의 우열이 승패를 결정합니다.

---

## 핵심 기능

| 기능 | 설명 |
|------|------|
| **자연어 → 행동 트리** | LLM이 자연어 전략을 JSON 행동 트리로 컴파일 |
| **실시간 AI 대전** | 두 AI가 행동 트리를 매 프레임 평가하며 자율 전투 |
| **5종 프리셋 파이터** | 전사 / 암살자 / 마법사 / 탱커 / 서포터 |
| **토너먼트 모드** | 전략 간 상성 차트, 리그 대전 |
| **전적 & 통계** | 승률 기록, 전투 후 리플레이 분석 |

---

## 아키텍처

```
유저 자연어 입력
       ↓
FastAPI 서버 (Claude Haiku)
  자연어 → 행동 트리 JSON 변환
       ↓ WebSocket
Godot 클라이언트
  행동 트리 실행 엔진 → 실시간 전투
```

- Godot ↔ FastAPI 간 WebSocket 양방향 통신으로 전략을 실시간 전달
- 서버 없이도 로컬 프리셋 전략으로 플레이 가능 (오프라인 대응)

---

## 행동 트리 예시

자연어 입력이 아래와 같은 JSON으로 변환됩니다.

```json
{
  "strategy": "kite_then_rush",
  "phases": [
    {
      "condition": "enemy_mp > 30%",
      "actions": ["maintain_distance", "cast_fireball", "dodge_if_approached"]
    },
    {
      "condition": "enemy_mp <= 30%",
      "actions": ["rush_melee", "combo_attack", "use_stun_if_available"]
    }
  ]
}
```

---

## 기술 스택

| 영역 | 기술 |
|------|------|
| 클라이언트 | Godot 4.6 (GDScript) |
| 서버 | FastAPI + WebSocket (Python) |
| AI | Claude Haiku — 전략 컴파일 |
| 배포 | itch.io (Godot Web 빌드) |

---

## 개발 포인트

- **행동 트리 실행 엔진 직접 구현** — 조건(거리, HP/MP, 쿨다운) 평가 + 액션 매핑
- **LLM 출력 구조화** — Pydantic 스키마로 JSON 유효성 검증, 파싱 실패 시 폴백 처리
- **Web 빌드 최적화** — SharedArrayBuffer 설정, 한글 폰트 임베딩

---

## 로컬 실행

### 서버

```bash
cd server
pip install -r requirements.txt
cp .env.example .env  # ANTHROPIC_API_KEY 입력
uvicorn main:app --reload
```

### 클라이언트

Godot 4.6으로 `client/project.godot` 열어서 실행.

서버 없이 실행하면 프리셋 전략(로컬 모드)으로 자동 동작합니다.

---

## 프로젝트 구조

```
ai-arena/
├── client/          # Godot 4 프로젝트
│   ├── scripts/
│   │   ├── ai/      # 행동 트리 실행 엔진, 전략 파서
│   │   ├── fighter/ # 파이터 스탯, 전투 로직
│   │   └── ui/      # HUD, 메뉴, 토너먼트 UI
│   ├── scenes/      # 아레나, 파이터, UI 씬
│   └── data/        # 프리셋 전략 JSON
└── server/          # FastAPI 서버
    ├── main.py      # WebSocket 엔드포인트
    └── data/        # 서버측 프리셋
```
