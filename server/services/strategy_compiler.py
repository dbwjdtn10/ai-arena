import json
from pathlib import Path

from schemas.behavior_tree import (
    Action,
    BehaviorTree,
    Condition,
    Phase,
    StrategyRequest,
    StrategyResponse,
)

DATA_DIR = Path(__file__).parent.parent / "data"


def _load_json(filename: str) -> dict:
    return json.loads((DATA_DIR / filename).read_text(encoding="utf-8"))


# ---------------------------------------------------------------------------
# 키워드 기반 로컬 전략 파서 (LLM 불필요)
# ---------------------------------------------------------------------------

_KEYWORD_GROUPS = {
    "kite": ["거리", "견제", "카이팅", "도망", "원거리", "멀리", "뒤로", "빠지", "물러"],
    "aggressive": ["돌진", "달라붙", "러시", "근접", "붙어", "어그로", "공격", "때려", "연타", "죽여", "킬", "죽"],
    "cc": ["cc", "CC", "스턴", "기절", "묶", "제압"],
    "magic": ["마법", "파이어볼", "불", "스킬", "캐스팅"],
    "defensive": ["방어", "탱", "버티", "막기", "블록", "수비"],
    "heal": ["힐", "회복", "치유", "포션", "살아"],
    "dodge": ["회피", "피해", "피하", "구르", "닷지"],
}


def _detect_keywords(text: str) -> dict[str, bool]:
    """텍스트에서 전략 키워드 그룹 감지."""
    return {
        group: any(kw in text for kw in keywords)
        for group, keywords in _KEYWORD_GROUPS.items()
    }


def compile_strategy_local(request: StrategyRequest) -> StrategyResponse:
    """키워드 기반으로 자연어 전략을 행동 트리로 변환합니다."""
    text = request.strategy_text
    kw = _detect_keywords(text)

    phases: list[Phase] = []
    description = ""

    # --- 공통: 위험 HP 시 후퇴 (카이팅/방어/회복 전략일 때) ---
    if kw["kite"] or kw["defensive"] or kw["heal"]:
        phases.append(Phase(
            name="critical_hp_retreat",
            conditions=[Condition(variable="my_hp", operator="<=", value=25)],
            actions=[
                Action(name="retreat_and_heal", priority=3),
                Action(name="dodge", priority=2),
            ],
        ))

    # --- 전략 분기 ---
    if kw["kite"]:
        # 카이팅/견제 전략
        phases.append(Phase(
            name="dodge_when_close",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<", value=100),
            ],
            actions=[
                Action(name="dodge", priority=3),
                Action(name="flee", priority=2),
            ],
        ))
        phases.append(Phase(
            name="kite_and_poke",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<", value=250),
            ],
            actions=[
                Action(name="flee", priority=3),
                Action(name="cast_fireball", priority=2),
            ],
        ))
        phases.append(Phase(
            name="maintain_range",
            conditions=[
                Condition(variable="distance_to_enemy", operator=">=", value=250),
            ],
            actions=[
                Action(name="maintain_distance", priority=3, params={"min": 200, "max": 350}),
                Action(name="cast_fireball", priority=2),
            ],
        ))
        description = "거리 유지하며 원거리 견제"

    elif kw["cc"] and kw["aggressive"]:
        # CC + 근접 콤보
        phases.append(Phase(
            name="stun_opener",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
                Condition(variable="skill_cooldown_ready", operator="==", value=True, params={"skill_name": "stun_strike"}),
            ],
            actions=[
                Action(name="stun_strike", priority=3),
            ],
        ))
        phases.append(Phase(
            name="combo_on_stunned",
            conditions=[
                Condition(variable="enemy_is_stunned", operator="==", value=True),
            ],
            actions=[
                Action(name="slash", priority=3),
                Action(name="cast_fireball", priority=2),
            ],
        ))
        phases.append(Phase(
            name="melee_attack",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
            ],
            actions=[
                Action(name="slash", priority=3),
                Action(name="stun_strike", priority=2),
            ],
        ))
        phases.append(Phase(
            name="approach",
            conditions=[
                Condition(variable="distance_to_enemy", operator=">", value=60),
            ],
            actions=[
                Action(name="move_to_enemy", priority=3),
                Action(name="cast_fireball", priority=1),
            ],
        ))
        description = "CC로 묶고 근접 콤보"

    elif kw["cc"]:
        # CC 중심
        phases.append(Phase(
            name="stun_when_ready",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
                Condition(variable="skill_cooldown_ready", operator="==", value=True, params={"skill_name": "stun_strike"}),
            ],
            actions=[
                Action(name="stun_strike", priority=3),
                Action(name="slash", priority=2),
            ],
        ))
        phases.append(Phase(
            name="wait_cooldown",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
            ],
            actions=[
                Action(name="slash", priority=3),
                Action(name="circle_enemy", priority=2),
            ],
        ))
        phases.append(Phase(
            name="approach",
            conditions=[
                Condition(variable="distance_to_enemy", operator=">", value=60),
            ],
            actions=[
                Action(name="move_to_enemy", priority=3),
            ],
        ))
        description = "CC기 활용 전략적 전투"

    elif kw["aggressive"]:
        # 풀 어그로
        phases.append(Phase(
            name="all_in_melee",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
            ],
            actions=[
                Action(name="slash", priority=3),
                Action(name="stun_strike", priority=2),
                Action(name="cast_fireball", priority=1),
            ],
        ))
        phases.append(Phase(
            name="rush_in",
            conditions=[
                Condition(variable="distance_to_enemy", operator=">", value=60),
            ],
            actions=[
                Action(name="move_to_enemy", priority=3),
                Action(name="cast_fireball", priority=2),
            ],
        ))
        description = "풀 어그로 돌진 전투"

    elif kw["defensive"]:
        # 방어/탱커
        phases.append(Phase(
            name="heal_low_hp",
            conditions=[
                Condition(variable="my_hp", operator="<=", value=40),
            ],
            actions=[
                Action(name="retreat_and_heal", priority=3),
                Action(name="block", priority=2),
            ],
        ))
        phases.append(Phase(
            name="counter_attack",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
                Condition(variable="enemy_is_stunned", operator="==", value=True),
            ],
            actions=[
                Action(name="slash", priority=3),
            ],
        ))
        phases.append(Phase(
            name="defend_and_poke",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
            ],
            actions=[
                Action(name="block", priority=3),
                Action(name="stun_strike", priority=2),
            ],
        ))
        phases.append(Phase(
            name="approach_cautious",
            conditions=[
                Condition(variable="distance_to_enemy", operator=">", value=60),
            ],
            actions=[
                Action(name="move_to_enemy", priority=3),
                Action(name="block", priority=1),
            ],
        ))
        description = "방어 중심 탱커 전투"

    else:
        # 기본 밸런스 전략
        phases.append(Phase(
            name="finish_low_enemy",
            conditions=[
                Condition(variable="enemy_hp", operator="<=", value=25),
            ],
            actions=[
                Action(name="move_to_enemy", priority=3),
                Action(name="slash", priority=2),
                Action(name="cast_fireball", priority=1),
            ],
        ))
        phases.append(Phase(
            name="melee_range",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<=", value=60),
            ],
            actions=[
                Action(name="slash", priority=3),
                Action(name="stun_strike", priority=2),
            ],
        ))
        phases.append(Phase(
            name="mid_range",
            conditions=[
                Condition(variable="distance_to_enemy", operator=">", value=60),
            ],
            actions=[
                Action(name="move_to_enemy", priority=3),
                Action(name="cast_fireball", priority=2),
            ],
        ))
        description = "밸런스 전투"

    # --- 회피 키워드 보강: 첫 번째 phase로 삽입 ---
    if kw["dodge"] and not kw["kite"]:
        phases.insert(0, Phase(
            name="dodge_incoming",
            conditions=[
                Condition(variable="distance_to_enemy", operator="<", value=80),
                Condition(variable="skill_cooldown_ready", operator="==", value=True, params={"skill_name": "dodge"}),
            ],
            actions=[
                Action(name="dodge", priority=3),
            ],
        ))
        description += " + 회피"

    # fallback
    fallback_name = "maintain_distance" if kw["kite"] else "move_to_enemy"
    fallback_actions = [Action(name=fallback_name)]

    strategy_name = "custom_" + request.player
    tree = BehaviorTree(
        strategy_name=strategy_name,
        description=description,
        phases=phases,
        fallback_actions=fallback_actions,
    )

    return StrategyResponse(
        player=request.player,
        behavior_tree=tree,
        strategy_summary=description,
    )


# ---------------------------------------------------------------------------
# 메인 컴파일 함수
# ---------------------------------------------------------------------------

async def compile_strategy(request: StrategyRequest) -> StrategyResponse:
    """자연어 전략을 행동 트리로 컴파일합니다 (키워드 기반)."""
    return compile_strategy_local(request)


def get_preset_strategy(preset_name: str, player: str) -> StrategyResponse:
    """프리셋 전략을 반환합니다."""
    presets = _load_json("presets.json")["presets"]
    if preset_name not in presets:
        raise ValueError(f"Unknown preset: {preset_name}. Available: {list(presets.keys())}")

    preset = presets[preset_name]
    behavior_tree = BehaviorTree(**preset["behavior_tree"])

    return StrategyResponse(
        player=player,
        behavior_tree=behavior_tree,
        strategy_summary=preset["description"],
    )
