from __future__ import annotations
from pydantic import BaseModel, Field


class Condition(BaseModel):
    variable: str = Field(description="조건 변수 (예: enemy_hp, my_mp, distance_to_enemy)")
    operator: str = Field(description="비교 연산자: >, <, >=, <=, ==, !=")
    value: float | bool | str = Field(description="비교 값")
    params: dict[str, str] | None = Field(default=None, description="추가 파라미터")


class Action(BaseModel):
    name: str = Field(description="액션 이름 (예: cast_fireball, slash)")
    params: dict[str, float | str] | None = Field(default=None, description="액션 파라미터")
    priority: int = Field(default=0, description="우선순위 (높을수록 먼저 실행)")


class Phase(BaseModel):
    name: str = Field(description="페이즈 이름")
    conditions: list[Condition] = Field(description="이 페이즈 활성화 조건들 (AND)")
    actions: list[Action] = Field(description="실행할 액션 목록 (우선순위 순)")


class BehaviorTree(BaseModel):
    strategy_name: str = Field(description="전략 요약 이름")
    description: str = Field(description="전략 설명")
    phases: list[Phase] = Field(description="페이즈 목록 (우선순위 순으로 평가)")
    fallback_actions: list[Action] = Field(
        default_factory=lambda: [Action(name="move_to_enemy")],
        description="모든 페이즈 조건 불충족 시 기본 행동",
    )


class StrategyRequest(BaseModel):
    player: str = Field(description="플레이어 ID (p1 또는 p2)")
    strategy_text: str = Field(description="자연어 전략 텍스트")


class StrategyResponse(BaseModel):
    player: str
    behavior_tree: BehaviorTree
    strategy_summary: str
