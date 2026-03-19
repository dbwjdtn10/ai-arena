from __future__ import annotations
from pydantic import BaseModel, Field


class PlayerState(BaseModel):
    hp: float
    mp: float
    position: list[float] = Field(min_length=2, max_length=2)
    status: str = "idle"
    current_action: str | None = None


class BattleState(BaseModel):
    tick: int
    time_elapsed: float = 0.0
    p1: PlayerState
    p2: PlayerState


class BattleResult(BaseModel):
    winner: str | None = None
    reason: str = ""
    duration: float = 0.0
    p1_damage_dealt: float = 0.0
    p2_damage_dealt: float = 0.0


# WebSocket 메시지 타입
class WSMessage(BaseModel):
    type: str
    data: dict | None = None


class CommentaryMessage(BaseModel):
    type: str = "commentary"
    text: str
    highlight: str | None = None
