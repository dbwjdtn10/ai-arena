import json
from pathlib import Path

from fastapi import APIRouter, HTTPException

from schemas.behavior_tree import StrategyRequest, StrategyResponse
from services.strategy_compiler import compile_strategy, get_preset_strategy

router = APIRouter(prefix="/api/strategy", tags=["strategy"])

# 프리셋 데이터 미리 로드 (시작 시 1회)
_presets_cache: dict | None = None


def _load_presets() -> dict:
    global _presets_cache
    if _presets_cache is None:
        data = json.loads(
            (Path(__file__).parent.parent / "data" / "presets.json").read_text(encoding="utf-8")
        )
        _presets_cache = data["presets"]
    return _presets_cache


@router.post("/compile", response_model=StrategyResponse)
async def compile_strategy_endpoint(request: StrategyRequest):
    """자연어 전략을 행동 트리 JSON으로 컴파일합니다."""
    try:
        return await compile_strategy(request)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"전략 컴파일 실패: {e}")


@router.get("/presets", response_model=dict[str, dict])
def list_presets():
    """사용 가능한 프리셋 전략 목록을 반환합니다."""
    presets = _load_presets()
    return {
        name: {"name": p["name"], "description": p["description"]}
        for name, p in presets.items()
    }


@router.get("/presets/{preset_name}", response_model=StrategyResponse)
def get_preset(preset_name: str, player: str = "p1"):
    """프리셋 전략의 행동 트리를 반환합니다."""
    try:
        return get_preset_strategy(preset_name, player)
    except ValueError as e:
        raise HTTPException(status_code=404, detail=str(e))
