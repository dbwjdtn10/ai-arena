# ⚔️ AI Arena (AI 투기장) — 프로젝트 기획서

> 자연어 전략 지시 → AI가 실시간 대전하는 미니 게임
> Godot 4 (클라이언트) + FastAPI (AI 서버) + WebSocket · 바이브코딩 프로젝트

---

## 프로젝트 개요

| 항목 | 내용 |
|------|------|
| 장르 | 실시간 AI 대전 / 전략 시뮬레이션 |
| 컨셉 | 유저가 자연어로 전략을 지시하면, AI가 캐릭터를 조종해서 1:1 대전 |
| 엔진 | Godot 4.3+ (클라이언트) + FastAPI (AI 서버) |
| 플랫폼 | PC (Web 빌드로 itch.io 배포) |
| 예상 기간 | 2~3주 |
| 포트폴리오 대상 | AI + 게임 융합, 실시간 AI 서빙, 네트워크 통신 |

---

## 핵심 컨셉

```
유저 입력 (자연어):
"원거리에서 마법으로 견제하다가, 상대 MP가 낮아지면 돌진해서 근접 연타"

    ↓ LLM이 전략을 행동 트리(JSON)로 변환

AI 행동 트리:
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

    ↓ Godot가 행동 트리를 실시간으로 실행

게임 화면:
두 캐릭터가 2D 아레나에서 실시간 전투 (유저는 관전 + 전략 수정)
```

---

## 왜 이 프로젝트인가: 포트폴리오 공백 채우기

| 공백 | 이 프로젝트로 채우는 방법 |
|------|------------------------|
| 실시간 AI 서빙 | LLM → 행동 트리 변환을 WebSocket으로 실시간 전달 |
| 네트워크 통신 | Godot ↔ FastAPI WebSocket 양방향 통신 |
| AI + 게임 직접 통합 | AI가 실제 게임플레이를 수행 (관람 가능) |
| 작은 규모 완성 빌드 | 2~3주 안에 Web 빌드 배포 가능 |

---

## 시스템 아키텍처

```
┌──────────────────────────────────────────┐
│  Godot 4 Client (2D Arena)               │
│                                          │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐  │
│  │ Fighter │  │ Fighter │  │ Battle  │  │
│  │ P1 (AI) │  │ P2 (AI) │  │ Manager │  │
│  └────┬────┘  └────┬────┘  └────┬────┘  │
│       │            │            │        │
│  ┌────▼────────────▼────────────▼─────┐  │
│  │  Behavior Tree Executor            │  │
│  │  JSON 행동 트리 → 매 프레임 평가   │  │
│  └────────────────┬───────────────────┘  │
│                   │                      │
│  ┌────────────────▼───────────────────┐  │
│  │  WebSocket Client                  │  │
│  │  전략 변경/전투 상태 실시간 교환   │  │
│  └────────────────┬───────────────────┘  │
└───────────────────┼──────────────────────┘
                    │ WebSocket
                    ▼
┌──────────────────────────────────────────┐
│  FastAPI AI Server                       │
│                                          │
│  ┌──────────────────────────────────┐    │
│  │  Strategy Compiler               │    │
│  │  자연어 → 행동 트리 JSON 변환    │    │
│  │  LLM: GPT-4o-mini / Claude Haiku │    │
│  └──────────────────────────────────┘    │
│                                          │
│  ┌──────────────────────────────────┐    │
│  │  Battle Analyzer                 │    │
│  │  전투 상태 분석 + 실시간 코멘터리│    │
│  │  "P1이 MP 고갈! 위험한 상황!"   │    │
│  └──────────────────────────────────┘    │
│                                          │
│  ┌──────────────────────────────────┐    │
│  │  Matchmaker (확장)               │    │
│  │  전략 간 상성 분석, 랭킹         │    │
│  └──────────────────────────────────┘    │
└──────────────────────────────────────────┘
```

---

## Phase 1: 아레나 기반 + 행동 트리 시스템 (1주)

### 목표
2D 아레나에서 두 캐릭터가 JSON 행동 트리에 따라 자동 전투하는 기반 구축

### 구현 항목

**아레나 (Godot)**
- 2D 탑다운 아레나 (800x600 유닛)
- 벽 충돌, 장애물 2~3개
- 미니멀 아트: 사각형 캐릭터 + 색상 구분 (CSG 또는 스프라이트)

**캐릭터 스탯 시스템**
```json
{
  "hp": 100,
  "mp": 80,
  "attack": 15,
  "defense": 8,
  "speed": 200,
  "skills": [
    {
      "name": "fireball",
      "type": "ranged",
      "damage": 25,
      "mp_cost": 15,
      "cooldown": 3.0,
      "range": 300
    },
    {
      "name": "slash",
      "type": "melee",
      "damage": 20,
      "mp_cost": 5,
      "cooldown": 1.0,
      "range": 50
    },
    {
      "name": "dodge",
      "type": "movement",
      "mp_cost": 10,
      "cooldown": 2.0,
      "invincible_frames": 0.5
    },
    {
      "name": "stun_strike",
      "type": "melee",
      "damage": 10,
      "mp_cost": 20,
      "cooldown": 8.0,
      "stun_duration": 1.5,
      "range": 50
    }
  ]
}
```

**행동 트리 실행 엔진**
- `scripts/ai/behavior_executor.gd`
- JSON 행동 트리를 매 프레임 평가
- 조건 평가: 거리, HP/MP, 쿨다운, 상대 상태
- 액션 매핑: "cast_fireball" → 실제 스킬 실행

```
행동 트리 구조:

root (Selector)
├── phase_1 (Sequence)  [condition: enemy_mp > 30%]
│   ├── maintain_distance (거리 250~350 유지)
│   ├── cast_fireball (쿨다운 OK + MP 충분 시)
│   └── dodge_if_approached (거리 < 100 시 회피)
│
└── phase_2 (Sequence)  [condition: enemy_mp <= 30%]
    ├── rush_melee (상대에게 접근)
    ├── combo_attack (slash 연타)
    └── use_stun_if_available (쿨다운 OK 시 스턴)
```

**기본 액션 라이브러리 (12종)**
| 액션 | 설명 | 파라미터 |
|------|------|----------|
| move_to_enemy | 상대에게 접근 | - |
| maintain_distance | 특정 거리 유지 | min, max |
| flee | 도망 | - |
| cast_fireball | 파이어볼 시전 | - |
| slash | 근접 공격 | - |
| stun_strike | 스턴 공격 | - |
| dodge | 회피 | direction |
| wait | 대기 | duration |
| circle_enemy | 상대 주위 선회 | direction |
| use_potion | 포션 사용 | type |
| block | 방어 자세 | duration |
| retreat_and_heal | 후퇴 + 회복 | - |

### 마일스톤
> 하드코딩된 JSON 행동 트리로 두 AI 캐릭터가 자동 전투

---

## Phase 2: LLM 전략 컴파일러 + WebSocket 연동 (1주)

### 목표
자연어 전략 입력 → LLM이 행동 트리 JSON 생성 → WebSocket으로 Godot에 실시간 전달

### 구현 항목

**전략 컴파일러 (AI 서버)**
- `POST /api/strategy/compile` — 자연어 → 행동 트리
- `WebSocket /ws/battle/{battle_id}` — 실시간 양방향 통신

```python
# 전략 컴파일 프롬프트 (시스템)
"""
당신은 게임 AI 전략 설계자입니다.
유저의 자연어 전략을 행동 트리 JSON으로 변환하세요.

사용 가능한 액션: {action_library}
사용 가능한 조건: {condition_library}

반드시 다음 JSON 스키마를 따르세요:
{json_schema}

규칙:
1. 최소 2개 이상의 phase가 필요합니다
2. 각 phase에는 명확한 condition이 있어야 합니다
3. condition은 게임 상태 변수만 참조할 수 있습니다
4. 무한 루프가 되지 않도록 phase 간 전환 조건을 설계하세요
"""
```

**조건 라이브러리**
```json
{
  "conditions": {
    "distance_to_enemy": {"type": "float", "description": "상대와의 거리"},
    "my_hp": {"type": "percent", "description": "내 HP 비율"},
    "my_mp": {"type": "percent", "description": "내 MP 비율"},
    "enemy_hp": {"type": "percent", "description": "상대 HP 비율"},
    "enemy_mp": {"type": "percent", "description": "상대 MP 비율"},
    "enemy_is_stunned": {"type": "bool", "description": "상대 스턴 상태"},
    "enemy_is_casting": {"type": "bool", "description": "상대 스킬 시전 중"},
    "skill_cooldown_ready": {"type": "bool", "params": ["skill_name"]},
    "battle_time_elapsed": {"type": "float", "description": "경과 시간(초)"}
  }
}
```

**WebSocket 통신 프로토콜**

```json
// Client → Server: 전략 등록
{
  "type": "set_strategy",
  "player": "p1",
  "strategy_text": "원거리에서 마법으로 견제하다가, 상대 MP가 낮아지면 돌진"
}

// Server → Client: 컴파일된 행동 트리
{
  "type": "strategy_compiled",
  "player": "p1",
  "behavior_tree": { ... },
  "strategy_summary": "카이팅 → 러시 2페이즈 전략"
}

// Client → Server: 전투 상태 업데이트 (매 초)
{
  "type": "battle_state",
  "tick": 120,
  "p1": {"hp": 85, "mp": 40, "position": [200, 300], "status": "casting"},
  "p2": {"hp": 60, "mp": 65, "position": [500, 250], "status": "idle"}
}

// Server → Client: 실시간 AI 코멘터리
{
  "type": "commentary",
  "text": "P1의 MP가 바닥나고 있습니다! 근접전환 타이밍을 놓치면 위험합니다!",
  "highlight": "p1_mp_critical"
}
```

**Godot UI**
- 전략 입력 패널 (TextEdit, 각 플레이어 1개씩)
- "전투 시작" 버튼
- 실시간 HP/MP 바
- AI 코멘터리 자막 (하단)
- 전투 속도 조절 (0.5x, 1x, 2x)
- 리플레이 기능

### 전략 입력 예시들

| 자연어 전략 | AI가 생성하는 핵심 행동 |
|-------------|----------------------|
| "풀 어그로 근접 러시" | rush → slash 연타 → stun → slash |
| "안전하게 원거리 카이팅" | maintain_distance(250,350) → fireball → dodge |
| "상대 HP 50% 이하면 올인" | phase1: circle + wait, phase2: rush + combo |
| "마나 아끼면서 물리 위주" | slash 위주, fireball은 enemy_hp < 20% 마무리용 |
| "거북이 전략, 버티기" | block + retreat_and_heal + 반격은 stun 후에만 |

### 마일스톤
> 자연어로 "공격적으로 싸워" 입력 → AI가 행동 트리 생성 → 실시간 대전 관전

---

## Phase 3: 매치 시스템 + 폴리싱 (0.5~1주)

### 구현 항목

**프리셋 전략 5종 (빠른 시작용)**
- 버서커: 무조건 돌진, 스킬 쿨 돌면 바로 사용
- 마법사: 원거리 견제, 마나 관리 우선
- 전략가: 상대 패턴 분석 후 카운터 (2라운드 이후 적응)
- 탱커: 방어 위주, 반격 타이밍에만 공격
- 도박사: 랜덤 요소 높음, 예측 불가

**전적 시스템**
- 전략별 승률 기록 (로컬 JSON)
- 상성 차트 (전략 A vs B 승률)
- "이 전략을 이긴 전략" 추천 기능

**폴리싱**
- 히트 이펙트, 스킬 파티클
- 전투 시작/종료 연출
- BGM + 효과음
- Web 빌드 → itch.io 배포

### 마일스톤
> 브라우저에서 바로 플레이 가능한 AI 대전 게임, itch.io 배포 완료

---

## 프로젝트 구조

```
ai-arena/
├── client/                        ← Godot 4 프로젝트
│   ├── project.godot
│   ├── scenes/
│   │   ├── main.tscn              ← 메인 씬
│   │   ├── arena.tscn             ← 전투 아레나
│   │   ├── fighter.tscn           ← 캐릭터 프리팹
│   │   └── ui/
│   │       ├── strategy_input.tscn ← 전략 입력 UI
│   │       ├── battle_hud.tscn    ← 전투 HUD
│   │       └── result.tscn        ← 결과 화면
│   ├── scripts/
│   │   ├── fighter/
│   │   │   ├── fighter.gd         ← 캐릭터 로직
│   │   │   ├── fighter_stats.gd   ← 스탯 관리
│   │   │   └── skill_system.gd    ← 스킬 실행
│   │   ├── ai/
│   │   │   ├── behavior_executor.gd ← 행동 트리 실행
│   │   │   ├── condition_eval.gd  ← 조건 평가
│   │   │   └── action_library.gd  ← 액션 매핑
│   │   ├── network/
│   │   │   └── ws_client.gd       ← WebSocket 클라이언트
│   │   ├── battle/
│   │   │   └── battle_manager.gd  ← 전투 진행 관리
│   │   └── ui/
│   └── assets/
│
└── server/                        ← FastAPI 서버
    ├── main.py
    ├── routers/
    │   ├── strategy.py            ← 전략 컴파일 API
    │   ├── battle_ws.py           ← WebSocket 핸들러
    │   └── commentary.py          ← AI 코멘터리
    ├── services/
    │   ├── strategy_compiler.py   ← LLM 전략 변환
    │   ├── battle_analyzer.py     ← 전투 분석
    │   └── llm_client.py          ← LLM API 래퍼
    ├── schemas/
    │   ├── behavior_tree.py       ← Pydantic 모델
    │   └── battle_state.py
    ├── data/
    │   ├── actions.json           ← 액션 라이브러리
    │   ├── conditions.json        ← 조건 라이브러리
    │   └── presets.json           ← 프리셋 전략 5종
    ├── Dockerfile
    └── docker-compose.yml
```

---

## 바이브코딩 프롬프트 가이드

### Phase 1 시작
```
"Godot 4로 2D 탑다운 아레나 대전 게임의 기반을 만들어줘.
800x600 아레나에 두 캐릭터(CharacterBody2D)가 있고,
JSON으로 정의된 행동 트리를 매 프레임 평가해서 자동으로 전투해.
캐릭터 스탯은 HP/MP/공격력/방어력/속도, 스킬 4종(fireball, slash, dodge, stun_strike).
행동 트리 구조는 phase별로 condition + actions 배열이야."
```

### Phase 2 AI 서버
```
"FastAPI로 AI 전략 서버를 만들어줘.
POST /api/strategy/compile: 자연어 전략 텍스트를 받아서
GPT-4o-mini로 행동 트리 JSON을 생성 (Pydantic 스키마 검증).
WebSocket /ws/battle/{id}: 실시간 전투 상태 교환 + AI 코멘터리 전송.
전략 컴파일 시 사용 가능한 액션/조건 라이브러리를 프롬프트에 포함시켜."
```

---

*AI Arena · Godot 4 + FastAPI + WebSocket + LLM 전략 컴파일*
*컨셉: "말로 전략 짜면 AI가 싸워준다"*
