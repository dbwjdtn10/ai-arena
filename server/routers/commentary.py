from fastapi import APIRouter, HTTPException

from schemas.battle_state import BattleState, CommentaryMessage
from services.battle_analyzer import generate_ai_commentary

router = APIRouter(prefix="/api/commentary", tags=["commentary"])


@router.post("/generate", response_model=CommentaryMessage)
async def generate_commentary(state: BattleState):
    """전투 상태에 대한 AI 코멘터리를 생성합니다."""
    try:
        return await generate_ai_commentary(state)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"코멘터리 생성 실패: {e}")
