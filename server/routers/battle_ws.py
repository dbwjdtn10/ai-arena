import json

from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from schemas.battle_state import BattleState
from services.battle_analyzer import analyze_battle_state
from services.strategy_compiler import compile_strategy, get_preset_strategy
from schemas.behavior_tree import StrategyRequest

router = APIRouter()

# 활성 배틀 세션 관리
active_battles: dict[str, dict] = {}


@router.websocket("/ws/battle/{battle_id}")
async def battle_websocket(websocket: WebSocket, battle_id: str):
    """실시간 전투 WebSocket 핸들러."""
    await websocket.accept()

    active_battles[battle_id] = {
        "strategies": {},
        "state": None,
    }

    try:
        while True:
            raw = await websocket.receive_text()
            message = json.loads(raw)
            msg_type = message.get("type")

            if msg_type == "set_strategy":
                await _handle_set_strategy(websocket, battle_id, message)

            elif msg_type == "set_preset":
                await _handle_set_preset(websocket, battle_id, message)

            elif msg_type == "battle_state":
                await _handle_battle_state(websocket, battle_id, message)

            elif msg_type == "battle_end":
                await websocket.send_json({
                    "type": "battle_ended",
                    "data": message.get("data", {}),
                })

            else:
                await websocket.send_json({
                    "type": "error",
                    "message": f"Unknown message type: {msg_type}",
                })

    except WebSocketDisconnect:
        active_battles.pop(battle_id, None)
    except Exception as e:
        await websocket.send_json({"type": "error", "message": str(e)})
        active_battles.pop(battle_id, None)


async def _handle_set_strategy(websocket: WebSocket, battle_id: str, message: dict):
    """자연어 전략 컴파일 처리."""
    player = message.get("player", "p1")
    strategy_text = message.get("strategy_text", "")

    print(f"[strategy] {player} 전략 컴파일 요청: {strategy_text}")

    try:
        request = StrategyRequest(player=player, strategy_text=strategy_text)
        response = await compile_strategy(request)

        active_battles[battle_id]["strategies"][player] = response

        print(f"[strategy] {player} 컴파일 성공: {response.strategy_summary}")

        await websocket.send_json({
            "type": "strategy_compiled",
            "player": player,
            "behavior_tree": response.behavior_tree.model_dump(),
            "strategy_summary": response.strategy_summary,
        })
    except Exception as e:
        print(f"[strategy] {player} 컴파일 실패: {e}")
        import traceback
        traceback.print_exc()
        await websocket.send_json({
            "type": "strategy_error",
            "player": player,
            "error": str(e),
        })


async def _handle_set_preset(websocket: WebSocket, battle_id: str, message: dict):
    """프리셋 전략 적용 처리."""
    player = message.get("player", "p1")
    preset_name = message.get("preset", "berserker")

    try:
        response = get_preset_strategy(preset_name, player)
        active_battles[battle_id]["strategies"][player] = response

        await websocket.send_json({
            "type": "strategy_compiled",
            "player": player,
            "behavior_tree": response.behavior_tree.model_dump(),
            "strategy_summary": response.strategy_summary,
        })
    except Exception as e:
        await websocket.send_json({
            "type": "strategy_error",
            "player": player,
            "error": str(e),
        })


async def _handle_battle_state(websocket: WebSocket, battle_id: str, message: dict):
    """전투 상태 업데이트 처리 + 코멘터리 생성."""
    try:
        state = BattleState(**message)
        active_battles[battle_id]["state"] = state

        commentary = analyze_battle_state(state, battle_id)
        if commentary:
            await websocket.send_json(commentary.model_dump())
    except Exception as e:
        print(f"[battle_state] Error processing state for {battle_id}: {e}")
