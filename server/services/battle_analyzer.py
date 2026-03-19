from schemas.battle_state import BattleState, CommentaryMessage
from services.llm_client import call_llm

# 최근 코멘터리 간격 제어
_last_commentary_tick: dict[str, int] = {}
COMMENTARY_INTERVAL = 30  # 30틱(약 1초)마다 코멘터리


def _check_critical_events(state: BattleState) -> str | None:
    """즉시 코멘터리가 필요한 이벤트를 감지합니다."""
    events = []

    if state.p1.hp <= 20:
        events.append("P1의 HP가 위험 수준입니다! (HP: {:.0f}%)".format(state.p1.hp))
    if state.p2.hp <= 20:
        events.append("P2의 HP가 위험 수준입니다! (HP: {:.0f}%)".format(state.p2.hp))
    if state.p1.mp <= 10:
        events.append("P1의 MP가 바닥났습니다!")
    if state.p2.mp <= 10:
        events.append("P2의 MP가 바닥났습니다!")
    if state.p1.status == "stunned":
        events.append("P1이 스턴 상태에 빠졌습니다!")
    if state.p2.status == "stunned":
        events.append("P2가 스턴 상태에 빠졌습니다!")

    if events:
        return " ".join(events)
    return None


def analyze_battle_state(state: BattleState, battle_id: str) -> CommentaryMessage | None:
    """전투 상태를 분석하고 코멘터리를 생성합니다 (규칙 기반, 빠른 응답)."""
    # 즉시 코멘터리 이벤트 체크
    critical = _check_critical_events(state)
    if critical:
        highlight = None
        if state.p1.hp <= 20:
            highlight = "p1_hp_critical"
        elif state.p2.hp <= 20:
            highlight = "p2_hp_critical"
        elif state.p1.status == "stunned":
            highlight = "p1_stunned"
        elif state.p2.status == "stunned":
            highlight = "p2_stunned"
        return CommentaryMessage(text=critical, highlight=highlight)

    # 일반 코멘터리 (간격 제어)
    last_tick = _last_commentary_tick.get(battle_id, 0)
    if state.tick - last_tick < COMMENTARY_INTERVAL:
        return None

    _last_commentary_tick[battle_id] = state.tick

    # 상황별 코멘터리 생성
    text = _generate_situation_commentary(state)
    if text:
        return CommentaryMessage(text=text)
    return None


def _generate_situation_commentary(state: BattleState) -> str | None:
    """상황에 맞는 코멘터리를 규칙 기반으로 생성합니다."""
    p1, p2 = state.p1, state.p2

    hp_diff = p1.hp - p2.hp
    if abs(hp_diff) > 30:
        leader = "P1" if hp_diff > 0 else "P2"
        return f"{leader}이(가) 체력 우위를 점하고 있습니다! (P1: {p1.hp:.0f}% vs P2: {p2.hp:.0f}%)"

    if p1.hp <= 40 and p2.hp <= 40:
        return "양쪽 모두 체력이 낮습니다! 한 방이면 끝날 수 있는 긴장감 넘치는 상황!"

    if p1.status == "casting" or p2.status == "casting":
        caster = "P1" if p1.status == "casting" else "P2"
        return f"{caster}이(가) 스킬을 시전 중입니다!"

    return None


async def generate_ai_commentary(state: BattleState) -> CommentaryMessage:
    """LLM을 사용한 풍부한 코멘터리 생성 (느리지만 재미있음)."""
    system_prompt = """당신은 AI 격투 게임의 열정적인 해설자입니다.
전투 상태를 보고 짧고 재미있는 해설을 해주세요. 1~2문장으로 간결하게."""

    user_prompt = f"""현재 전투 상태:
P1 - HP: {state.p1.hp:.0f}%, MP: {state.p1.mp:.0f}%, 상태: {state.p1.status}, 위치: {state.p1.position}
P2 - HP: {state.p2.hp:.0f}%, MP: {state.p2.mp:.0f}%, 상태: {state.p2.status}, 위치: {state.p2.position}
경과 시간: {state.time_elapsed:.1f}초"""

    text = await call_llm(system_prompt, user_prompt)
    return CommentaryMessage(text=text)
